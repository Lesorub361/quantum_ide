import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:quantum_ide/core/models/chat_models.dart';
import 'package:quantum_ide/core/services/log_service.dart';
import 'package:quantum_ide/features/local_models/data/edge_ai_service.dart';
import 'package:quantum_ide/features/local_models/data/local_model_engine.dart';
import 'package:quantum_ide/features/providers/domain/ai_provider.dart';

/// Status snapshot for the pure-Dart local OpenAI-compatible HTTP server.
class LocalOpenAiServerStatus {
  const LocalOpenAiServerStatus({
    required this.ok,
    required this.running,
    required this.port,
    required this.bindAll,
    required this.baseUrl,
    this.apiKey,
    this.error,
  });

  final bool ok;
  final bool running;
  final int port;
  final bool bindAll;
  final String baseUrl;
  final String? apiKey;
  final String? error;
}

/// Pure-Dart OpenAI-compatible HTTP server exposing whichever local model is
/// currently loaded in RAM — either `.gguf` (`llama.cpp` Vulkan / RPC cluster)
/// or Google Edge AI (`.litertlm` / Gemini Nano).
///
/// Adapted from PrivateLM's `OpenAiServerService` (MIT).
class LocalOpenAiServer {
  LocalOpenAiServer._();
  static final LocalOpenAiServer instance = LocalOpenAiServer._();

  static const int maxBodyBytes = 18 * 1024 * 1024;
  static const int maxDecodedAttachmentBytes = 12 * 1024 * 1024;

  HttpServer? _server;
  bool _busy = false;
  int _port = 8089;
  bool _bindAll = false;
  String? _apiKey;
  String? _lastReachableHost;
  final List<String> _logs = <String>[];
  void Function(String line)? _onLog;

  bool get isSupported => true;
  bool get isRunning => _server != null;
  int get port => _server?.port ?? _port;
  bool get bindAll => _bindAll;
  String? get apiKey => _apiKey;
  List<String> get logs => List.unmodifiable(_logs);

  String get baseUrl {
    if (_server == null) return '';
    final host = _bindAll ? (_lastReachableHost ?? '127.0.0.1') : '127.0.0.1';
    return 'http://$host:$port/v1';
  }

  LocalOpenAiServerStatus get status => LocalOpenAiServerStatus(
        ok: true,
        running: isRunning,
        port: port,
        bindAll: _bindAll,
        baseUrl: baseUrl,
        apiKey: _apiKey,
      );

  /// Generates a cryptographically random API key if [provided] is empty.
  String ensureApiKey([String? provided]) {
    final clean = provided?.trim() ?? '';
    if (clean.isNotEmpty) return clean;
    final existing = _apiKey?.trim() ?? '';
    if (existing.isNotEmpty) return existing;
    final rng = Random.secure();
    final bytes = List<int>.generate(24, (_) => rng.nextInt(256));
    return 'qide-${base64UrlEncode(bytes).replaceAll('=', '')}';
  }

  void updateApiKey(String? apiKey) {
    final clean = apiKey?.trim() ?? '';
    _apiKey = clean.isEmpty ? null : clean;
  }

  void _log(String line) {
    final stamped =
        '[${DateTime.now().toIso8601String().substring(11, 19)}] $line';
    _logs.add(stamped);
    if (_logs.length > 80) {
      _logs.removeRange(0, _logs.length - 80);
    }
    LogService.log('[LocalServer] $line');
    _onLog?.call(stamped);
  }

  /// Starts the server on loopback (`127.0.0.1`) or LAN (`0.0.0.0`).
  ///
  /// When [bindAll] is `true`, an API key is automatically enforced (using
  /// [apiKey] if supplied, or generating a random token).
  Future<LocalOpenAiServerStatus> start({
    int port = 8089,
    bool bindAll = false,
    String? apiKey,
    void Function(String line)? onLog,
  }) async {
    _onLog = onLog;
    if (_server != null) {
      return status;
    }

    final safePort = port.clamp(1024, 65535);
    final effectiveKey =
        bindAll ? ensureApiKey(apiKey) : ((apiKey?.trim().isNotEmpty ?? false) ? apiKey!.trim() : null);

    try {
      final host = bindAll ? await _reachableIpv4Address() : null;
      final server = await HttpServer.bind(
        bindAll ? InternetAddress.anyIPv4 : InternetAddress.loopbackIPv4,
        safePort,
      );
      _server = server;
      _port = server.port;
      _bindAll = bindAll;
      _apiKey = effectiveKey;
      _lastReachableHost = host;
      _log('Listening on $baseUrl${bindAll ? ' (LAN, auth ON)' : ' (local)'}');
      unawaited(_serve(server));
      return status;
    } catch (e) {
      _log('Failed to start server on port $safePort: $e');
      return LocalOpenAiServerStatus(
        ok: false,
        running: false,
        port: safePort,
        bindAll: bindAll,
        baseUrl: '',
        error: 'Не удалось запустить сервер на порту $safePort: $e',
      );
    }
  }

  Future<LocalOpenAiServerStatus> stop() async {
    final server = _server;
    _server = null;
    _busy = false;
    try {
      await server?.close(force: true);
    } catch (_) {}
    _log('Server stopped');
    return LocalOpenAiServerStatus(
      ok: true,
      running: false,
      port: _port,
      bindAll: _bindAll,
      baseUrl: '',
      apiKey: _apiKey,
    );
  }

  Future<void> _serve(HttpServer server) async {
    await for (final request in server) {
      unawaited(_handle(request));
    }
  }

  Future<void> _handle(HttpRequest request) async {
    try {
      _addCorsHeaders(request.response);
      if (request.method == 'OPTIONS') {
        request.response.statusCode = HttpStatus.noContent;
        await request.response.close();
        return;
      }

      final path = request.uri.path;
      if (request.method == 'GET' && path == '/health') {
        final loaded = _activeModelName();
        await _json(request, {
          'status': 'ok',
          'loaded': loaded != null,
          if (loaded != null) 'model': loaded,
          'engine': _activeEngineLabel(),
        });
        return;
      }

      if (path.startsWith('/v1/') && !_isAuthorized(request)) {
        await _json(
          request,
          {'error': {'message': 'Unauthorized', 'type': 'auth_error'}},
          status: HttpStatus.unauthorized,
        );
        return;
      }

      if (request.method == 'POST' &&
          request.headers.contentType?.mimeType != ContentType.json.mimeType) {
        await _json(
          request,
          {
            'error': {
              'message': 'Content-Type must be application/json',
              'type': 'invalid_request_error',
            },
          },
          status: HttpStatus.unsupportedMediaType,
        );
        return;
      }

      if (request.method == 'GET' && path == '/v1/models') {
        await _handleModels(request);
        return;
      }
      if (request.method == 'GET' && path == '/v1/server/capabilities') {
        await _handleCapabilities(request);
        return;
      }
      if (request.method == 'POST' && path == '/v1/chat/completions') {
        await _handleChatCompletions(request);
        return;
      }
      if (request.method == 'POST' && path == '/v1/completions') {
        await _handleCompletions(request);
        return;
      }

      await _json(
        request,
        {'error': {'message': 'Not found', 'type': 'invalid_request_error'}},
        status: HttpStatus.notFound,
      );
    } catch (e) {
      _log('Request error: $e');
      try {
        await _json(
          request,
          {'error': {'message': 'Internal server error', 'type': 'server_error'}},
          status: HttpStatus.internalServerError,
        );
      } catch (_) {
        try {
          await request.response.close();
        } catch (_) {}
      }
    }
  }

  String? _activeModelName() {
    final gguf = LocalLlamaNativeService.instance;
    if (gguf.loadedModelPath != null && gguf.loadedModelPath!.isNotEmpty) {
      return gguf.loadedModelName ?? gguf.loadedModelPath!.split(Platform.pathSeparator).last;
    }
    final edge = EdgeAiService.instance;
    if (edge.loadedModelId != null) {
      return edge.loadedModelName ?? edge.loadedModelId;
    }
    return null;
  }

  String _activeEngineLabel() {
    final gguf = LocalLlamaNativeService.instance;
    if (gguf.loadedModelPath != null && gguf.loadedModelPath!.isNotEmpty) {
      return gguf.activeBackendLabel.isNotEmpty
          ? 'llama.cpp (${gguf.activeBackendLabel})'
          : 'llama.cpp';
    }
    final edge = EdgeAiService.instance;
    if (edge.loadedModelId != null) {
      return edge.loadedEngineLabel ?? 'Google Edge AI';
    }
    return 'none';
  }

  bool _isUsingEdgeAi() {
    final gguf = LocalLlamaNativeService.instance;
    if (gguf.loadedModelPath != null && gguf.loadedModelPath!.isNotEmpty) {
      return false;
    }
    return EdgeAiService.instance.loadedModelInfo != null;
  }

  bool _isAuthorized(HttpRequest request) {
    final key = _apiKey;
    if (key == null || key.isEmpty) return true;
    final header = request.headers.value(HttpHeaders.authorizationHeader) ?? '';
    return _constantTimeEquals(header.trim(), 'Bearer $key');
  }

  static bool _constantTimeEquals(String a, String b) {
    final x = utf8.encode(a);
    final y = utf8.encode(b);
    if (x.length != y.length) return false;
    var diff = 0;
    for (var i = 0; i < x.length; i++) {
      diff |= x[i] ^ y[i];
    }
    return diff == 0;
  }

  Future<void> _handleModels(HttpRequest request) async {
    final name = _activeModelName();
    await _json(request, {
      'object': 'list',
      'data': [
        if (name != null)
          {
            'id': name,
            'object': 'model',
            'created': DateTime.now().millisecondsSinceEpoch ~/ 1000,
            'owned_by': 'quantum-ide-local',
          },
      ],
    });
  }

  Future<void> _handleCapabilities(HttpRequest request) async {
    final gguf = LocalLlamaNativeService.instance;
    final edge = EdgeAiService.instance;
    final vision = _isUsingEdgeAi()
        ? (edge.loadedModelInfo?.isVision ?? false)
        : gguf.ggufVisionLoaded;
    await _json(request, {
      'engine': _activeEngineLabel(),
      'model': _activeModelName(),
      'loaded': _activeModelName() != null,
      'vision': vision,
      'streaming': true,
      'cluster_split': gguf.lastClusterSplit,
    });
  }

  Future<bool> _acquire(HttpRequest request) async {
    if (_activeModelName() == null) {
      await _json(
        request,
        {
          'error': {
            'message':
                'No local model loaded. Load a GGUF or LiteRT-LM model in Quantum IDE first.',
            'type': 'invalid_request_error',
          },
        },
        status: HttpStatus.badRequest,
      );
      return false;
    }
    if (_busy ||
        LocalLlamaNativeService.instance.isGenerating ||
        EdgeAiService.instance.isGenerating) {
      await _json(
        request,
        {
          'error': {
            'message': 'Model is busy generating another response.',
            'type': 'rate_limit_error',
          },
        },
        status: HttpStatus.tooManyRequests,
      );
      return false;
    }
    _busy = true;
    return true;
  }

  Future<void> _handleCompletions(HttpRequest request) async {
    if (!await _acquire(request)) return;
    try {
      final body = await _readJson(request);
      final prompt = body['prompt'];
      if (prompt is! String || prompt.trim().isEmpty) {
        await _json(
          request,
          {
            'error': {
              'message': 'prompt is required',
              'type': 'invalid_request_error',
            },
          },
          status: HttpStatus.badRequest,
        );
        return;
      }

      final stream = body['stream'] == true;
      final maxTokens = _maxTokens(body) ?? 1024;
      final temperature = (body['temperature'] as num?)?.toDouble() ?? 0.7;
      final topP = (body['top_p'] as num?)?.toDouble() ?? 0.9;
      final stop = _stop(body);
      final modelName = _activeModelName() ?? 'local-model';
      final id = 'cmpl-${_id()}';
      final created = DateTime.now().millisecondsSinceEpoch ~/ 1000;

      final tokenStream = _streamFromActiveEngine(
        messages: [
          {'role': 'user', 'content': prompt},
        ],
        promptOverride: _isUsingEdgeAi() ? null : prompt,
        maxTokens: maxTokens,
        temperature: temperature,
        topP: topP,
        stopSequences: stop,
      );

      if (stream) {
        await _prepareSse(request.response);
        await for (final delta in tokenStream) {
          _writeSse(request.response, {
            'id': id,
            'object': 'text_completion',
            'created': created,
            'model': modelName,
            'choices': [
              {'index': 0, 'text': delta, 'finish_reason': null},
            ],
          });
          await request.response.flush();
        }
        _writeSse(request.response, {
          'id': id,
          'object': 'text_completion',
          'created': created,
          'model': modelName,
          'choices': [
            {'index': 0, 'text': '', 'finish_reason': 'stop'},
          ],
        });
        request.response.write('data: [DONE]\n\n');
        await request.response.close();
      } else {
        final buf = StringBuffer();
        await for (final delta in tokenStream) {
          buf.write(delta);
        }
        await _json(request, {
          'id': id,
          'object': 'text_completion',
          'created': created,
          'model': modelName,
          'choices': [
            {'index': 0, 'text': buf.toString(), 'finish_reason': 'stop'},
          ],
        });
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> _handleChatCompletions(HttpRequest request) async {
    if (!await _acquire(request)) return;
    final tempFiles = <File>[];
    try {
      final body = await _readJson(request);
      final parsed = await _parseChatRequest(body, tempFiles);
      if (parsed.error != null) {
        await _json(
          request,
          {
            'error': {
              'message': parsed.error,
              'type': 'invalid_request_error',
            },
          },
          status: HttpStatus.badRequest,
        );
        return;
      }

      final stream = body['stream'] == true;
      final maxTokens = _maxTokens(body) ?? 2048;
      final temperature = (body['temperature'] as num?)?.toDouble() ?? 0.7;
      final topP = (body['top_p'] as num?)?.toDouble() ?? 0.9;
      final stop = _stop(body);
      final modelName = _activeModelName() ?? 'local-model';
      final id = 'chatcmpl-${_id()}';
      final created = DateTime.now().millisecondsSinceEpoch ~/ 1000;

      final tokenStream = _streamFromActiveEngine(
        messages: parsed.messages,
        imagePath: parsed.imagePath,
        maxTokens: maxTokens,
        temperature: temperature,
        topP: topP,
        stopSequences: stop,
      );

      if (stream) {
        await _prepareSse(request.response);
        _writeSse(request.response, {
          'id': id,
          'object': 'chat.completion.chunk',
          'created': created,
          'model': modelName,
          'choices': [
            {
              'index': 0,
              'delta': {'role': 'assistant'},
              'finish_reason': null,
            },
          ],
        });
        await request.response.flush();

        await for (final delta in tokenStream) {
          _writeSse(request.response, {
            'id': id,
            'object': 'chat.completion.chunk',
            'created': created,
            'model': modelName,
            'choices': [
              {
                'index': 0,
                'delta': {'content': delta},
                'finish_reason': null,
              },
            ],
          });
          await request.response.flush();
        }
        _writeSse(request.response, {
          'id': id,
          'object': 'chat.completion.chunk',
          'created': created,
          'model': modelName,
          'choices': [
            {'index': 0, 'delta': <String, dynamic>{}, 'finish_reason': 'stop'},
          ],
        });
        request.response.write('data: [DONE]\n\n');
        await request.response.close();
      } else {
        final buf = StringBuffer();
        await for (final delta in tokenStream) {
          buf.write(delta);
        }
        await _json(request, {
          'id': id,
          'object': 'chat.completion',
          'created': created,
          'model': modelName,
          'choices': [
            {
              'index': 0,
              'message': {'role': 'assistant', 'content': buf.toString()},
              'finish_reason': 'stop',
            },
          ],
        });
      }
    } finally {
      _busy = false;
      await _deleteFiles(tempFiles);
    }
  }

  Stream<String> _streamFromActiveEngine({
    required List<Map<String, String>> messages,
    String? promptOverride,
    String? imagePath,
    required int maxTokens,
    required double temperature,
    required double topP,
    required List<String> stopSequences,
  }) async* {
    if (_isUsingEdgeAi()) {
      final info = EdgeAiService.instance.loadedModelInfo!;
      final chatMessages = <ChatMessage>[
        for (var i = 0; i < messages.length; i++)
          ChatMessage(
            id: 'srv_$i',
            role: switch (messages[i]['role']) {
              'system' => MessageRole.system,
              'assistant' => MessageRole.assistant,
              _ => MessageRole.user,
            },
            content: messages[i]['content'] ?? '',
            imageDataUrls: (i == messages.length - 1 && imagePath != null)
                ? ['data:image/jpeg;base64,${base64Encode(await File(imagePath).readAsBytes())}']
                : const [],
          ),
      ];
      final req = ChatRequest(
        model: info.name,
        messages: chatMessages,
        params: GenerationParams(
          temperature: temperature,
          topP: topP,
          maxTokens: maxTokens,
        ),
      );
      await for (final ev in EdgeAiService.instance.streamChat(info, req)) {
        if (ev is TextDeltaEvent && ev.text.isNotEmpty) {
          yield ev.text;
        } else if (ev is StreamErrorEvent) {
          throw StateError(ev.message);
        }
      }
      return;
    }

    final native = LocalLlamaNativeService.instance;
    native.setGeneratingState(true);
    try {
      await for (final chunk in native.generateChatStream(
        messages: messages,
        promptOverride: promptOverride,
        imagePath: imagePath,
        maxTokens: maxTokens,
        temperature: temperature,
        topP: topP,
        stopSequences: stopSequences,
      )) {
        if (chunk.delta.isNotEmpty) {
          yield chunk.delta;
        }
      }
    } finally {
      native.setGeneratingState(false);
    }
  }

  Future<_ParsedChat> _parseChatRequest(
    Map<String, dynamic> body,
    List<File> tempFiles,
  ) async {
    final rawMessages = body['messages'];
    if (rawMessages is! List || rawMessages.isEmpty) {
      return const _ParsedChat(error: 'messages must be a non-empty array');
    }

    final out = <Map<String, String>>[];
    String? imagePath;

    for (var i = 0; i < rawMessages.length; i++) {
      final raw = rawMessages[i];
      if (raw is! Map) {
        return _ParsedChat(error: 'message[$i] must be an object');
      }
      final role = '${raw['role'] ?? ''}';
      if (role != 'system' && role != 'user' && role != 'assistant') {
        return _ParsedChat(error: 'message[$i].role "$role" is unsupported');
      }
      final content = raw['content'];
      if (content is String) {
        out.add({'role': role, 'content': content});
      } else if (content is List) {
        final textBuf = StringBuffer();
        for (final part in content) {
          if (part is! Map) continue;
          final type = '${part['type'] ?? ''}';
          if (type == 'text') {
            textBuf.write('${part['text'] ?? ''}');
          } else if (type == 'image_url') {
            final imgObj = part['image_url'];
            final url = imgObj is Map ? '${imgObj['url'] ?? ''}' : '$imgObj';
            if (url.startsWith('data:')) {
              final comma = url.indexOf(',');
              if (comma != -1) {
                try {
                  final bytes = base64Decode(url.substring(comma + 1));
                  if (bytes.length <= maxDecodedAttachmentBytes) {
                    final dir = await getTemporaryDirectory();
                    final file = File(
                      '${dir.path}/qide_srv_img_${DateTime.now().microsecondsSinceEpoch}_${tempFiles.length}.jpg',
                    );
                    await file.writeAsBytes(bytes, flush: true);
                    tempFiles.add(file);
                    imagePath ??= file.path;
                  }
                } catch (_) {}
              }
            }
          }
        }
        out.add({'role': role, 'content': textBuf.toString()});
      } else {
        return const _ParsedChat(
          error: 'message.content must be a string or content array',
        );
      }
    }

    return _ParsedChat(messages: out, imagePath: imagePath);
  }

  List<String> _stop(Map<String, dynamic> body) {
    final raw = body['stop'];
    if (raw is String) return raw.isEmpty ? const [] : [raw];
    if (raw is List) {
      return raw.whereType<String>().where((s) => s.isNotEmpty).take(4).toList();
    }
    return const [];
  }

  int? _maxTokens(Map<String, dynamic> body) {
    final raw = body['max_completion_tokens'] ?? body['max_tokens'];
    return raw is num && raw > 0 ? raw.toInt() : null;
  }

  Future<Map<String, dynamic>> _readJson(HttpRequest request) async {
    final builder = BytesBuilder(copy: false);
    await for (final chunk in request) {
      if (builder.length + chunk.length > maxBodyBytes) {
        throw const HttpException('Request body too large');
      }
      builder.add(chunk);
    }
    final decoded = jsonDecode(utf8.decode(builder.takeBytes()));
    if (decoded is! Map) {
      throw const FormatException('Request body must be a JSON object');
    }
    return Map<String, dynamic>.from(decoded);
  }

  Future<void> _prepareSse(HttpResponse response) async {
    response.statusCode = HttpStatus.ok;
    response.headers.contentType = ContentType('text', 'event-stream', charset: 'utf-8');
    response.headers.set('Cache-Control', 'no-cache');
    response.headers.set('Connection', 'keep-alive');
    response.bufferOutput = false;
  }

  void _writeSse(HttpResponse response, Map<String, dynamic> payload) {
    response.write('data: ${jsonEncode(payload)}\n\n');
  }

  Future<void> _json(
    HttpRequest request,
    Map<String, dynamic> body, {
    int status = HttpStatus.ok,
  }) async {
    request.response.statusCode = status;
    request.response.headers.contentType = ContentType.json;
    request.response.write(jsonEncode(body));
    await request.response.close();
  }

  void _addCorsHeaders(HttpResponse response) {
    response.headers.set('Access-Control-Allow-Origin', '*');
    response.headers.set('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
    response.headers.set(
      'Access-Control-Allow-Headers',
      'Authorization, Content-Type',
    );
  }

  Future<void> _deleteFiles(List<File> files) async {
    for (final file in files) {
      try {
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }
  }

  Future<String?> _reachableIpv4Address() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
      );
      for (final iface in interfaces) {
        if (iface.name.startsWith('wlan') || iface.name == 'en0') {
          for (final addr in iface.addresses) {
            if (!addr.isLoopback) return addr.address;
          }
        }
      }
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          if (!addr.isLoopback) return addr.address;
        }
      }
    } catch (_) {}
    return null;
  }

  String _id() =>
      '${DateTime.now().millisecondsSinceEpoch}${Random().nextInt(9999).toString().padLeft(4, '0')}';
}

class _ParsedChat {
  const _ParsedChat({
    this.messages = const [],
    this.imagePath,
    this.error,
  });

  final List<Map<String, String>> messages;
  final String? imagePath;
  final String? error;
}
