import 'dart:async';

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

/// Web stub — `dart:io` `HttpServer` is unavailable in browsers.
class LocalOpenAiServer {
  LocalOpenAiServer._();
  static final LocalOpenAiServer instance = LocalOpenAiServer._();

  bool get isSupported => false;
  bool get isRunning => false;
  int get port => 8089;
  bool get bindAll => false;
  String get baseUrl => '';
  String? get apiKey => null;
  List<String> get logs => const [];

  LocalOpenAiServerStatus get status => const LocalOpenAiServerStatus(
        ok: false,
        running: false,
        port: 8089,
        bindAll: false,
        baseUrl: '',
        error: 'Локальный HTTP-сервер недоступен в Web-сборке.',
      );

  Future<LocalOpenAiServerStatus> start({
    int port = 8089,
    bool bindAll = false,
    String? apiKey,
    void Function(String line)? onLog,
  }) async =>
      status;

  Future<LocalOpenAiServerStatus> stop() async => const LocalOpenAiServerStatus(
        ok: true,
        running: false,
        port: 8089,
        bindAll: false,
        baseUrl: '',
      );

  String ensureApiKey([String? provided]) => provided?.trim() ?? '';
  void updateApiKey(String? apiKey) {}
}
