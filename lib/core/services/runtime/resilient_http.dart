import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';

/// HTTP client that still works when Android's resolver cannot look up a host
/// (VPN DNS, Private DNS, or an ISP that returns no address for github.com).
///
/// System DNS is tried first. On failure the host is resolved over HTTPS to
/// well-known resolver IPs (no DNS needed to reach them) and the TLS handshake
/// still uses the original hostname, so the certificate is checked normally.
Dio createResilientDio({BaseOptions? options}) {
  final dio = Dio(
    options ??
        BaseOptions(
          connectTimeout: const Duration(seconds: 20),
          receiveTimeout: const Duration(minutes: 45),
          followRedirects: true,
          maxRedirects: 8,
        ),
  );
  dio.httpClientAdapter = IOHttpClientAdapter(
    createHttpClient: createResilientHttpClient,
  );
  return dio;
}

HttpClient createResilientHttpClient() {
  final client = HttpClient();
  client.connectionTimeout = const Duration(seconds: 40);
  client.connectionFactory = (uri, proxyHost, proxyPort) {
    if (proxyHost != null) {
      return Socket.startConnect(proxyHost, proxyPort ?? uri.port);
    }
    final port = uri.port == 0
        ? (uri.scheme == 'https' ? 443 : 80)
        : uri.port;
    if (uri.scheme == 'https') {
      return Future<ConnectionTask<Socket>>.value(
        ConnectionTask.fromSocket(_openSecure(uri.host, port), () {}),
      );
    }
    return Future<ConnectionTask<Socket>>.value(
      ConnectionTask.fromSocket(_openTcp(uri.host, port), () {}),
    );
  };
  return client;
}

const _dohEndpoints = <({String url, bool allowBadCert})>[
  (url: 'https://1.1.1.1/dns-query', allowBadCert: false),
  (url: 'https://1.0.0.1/dns-query', allowBadCert: false),
  (url: 'https://8.8.8.8/resolve', allowBadCert: true),
  (url: 'https://8.8.4.4/resolve', allowBadCert: true),
  (url: 'https://9.9.9.9/dns-query', allowBadCert: true),
];

final Map<String, List<InternetAddress>> _dohCache = {};

bool _isIp(String host) {
  try {
    InternetAddress(host);
    return true;
  } catch (_) {
    return false;
  }
}

Future<Socket> _openTcp(String host, int port) async {
  if (_isIp(host)) {
    return Socket.connect(host, port, timeout: const Duration(seconds: 20));
  }
  try {
    return await Socket.connect(
      host,
      port,
      timeout: const Duration(seconds: 8),
    );
  } catch (error) {
    if (error is! SocketException && error is! TimeoutException) rethrow;
    debugPrint('ResilientHttp: system DNS failed for $host ($error), trying DoH');
    final ips = await _resolveDoh(host);
    if (ips.isEmpty) {
      throw SocketException(
        "Failed host lookup: '$host' (system DNS and DoH)",
      );
    }
    SocketException? last;
    for (final ip in ips) {
      try {
        return await Socket.connect(
          ip,
          port,
          timeout: const Duration(seconds: 20),
        );
      } on SocketException catch (e) {
        last = e;
      }
    }
    throw last ?? SocketException("Failed host lookup: '$host'");
  }
}

Future<SecureSocket> _openSecure(String host, int port) async {
  final socket = await _openTcp(host, port);
  try {
    return await SecureSocket.secure(socket, host: host);
  } catch (_) {
    socket.destroy();
    rethrow;
  }
}

Future<List<InternetAddress>> _resolveDoh(String host) async {
  final cached = _dohCache[host];
  if (cached != null && cached.isNotEmpty) return cached;

  for (final endpoint in _dohEndpoints) {
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 8);
    if (endpoint.allowBadCert) {
      final ip = Uri.parse(endpoint.url).host;
      client.badCertificateCallback = (cert, certHost, port) => certHost == ip;
    }
    try {
      final uri = Uri.parse('${endpoint.url}?name=$host&type=A');
      final req = await client.getUrl(uri).timeout(const Duration(seconds: 8));
      req.headers.set(HttpHeaders.acceptHeader, 'application/dns-json');
      final res = await req.close().timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) continue;
      final body = await res.transform(utf8.decoder).join();
      final ips = _parseDohIps(body);
      if (ips.isNotEmpty) {
        _dohCache[host] = ips;
        debugPrint('ResilientHttp: DoH $host -> ${ips.map((e) => e.address).join(', ')}');
        return ips;
      }
    } catch (e) {
      debugPrint('ResilientHttp: DoH ${endpoint.url} failed: $e');
    } finally {
      client.close(force: true);
    }
  }
  return const [];
}

List<InternetAddress> _parseDohIps(String body) {
  final decoded = jsonDecode(body);
  if (decoded is! Map) return const [];
  final answers = decoded['Answer'];
  if (answers is! List) return const [];
  final ips = <InternetAddress>[];
  for (final answer in answers) {
    if (answer is! Map) continue;
    final type = answer['type'];
    if (type != 1 && type != 28) continue;
    final data = answer['data']?.toString();
    if (data == null || data.isEmpty) continue;
    try {
      final address = InternetAddress(data);
      if (type == 1) {
        ips.insert(0, address);
      } else {
        ips.add(address);
      }
    } catch (_) {}
  }
  return ips;
}
