import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import '../api_mirror.dart';
import '../config.dart';
import '../models/server.dart';

/// The Worker answered 403: this phone's Device ID is not added yet.
class NotRegisteredException implements Exception {}

class VipResult {
  VipResult.ok(this.expires, this.servers)
      : ok = true,
        message = null,
        invalid = false;
  VipResult.fail(this.message, {this.invalid = false})
      : ok = false,
        expires = null,
        servers = const [];

  final bool ok;

  /// true when the Worker said the key is wrong/expired (not a network error).
  final bool invalid;
  final String? message;
  final DateTime? expires;
  final List<VpnServer> servers;
}

class Api {
  static const _timeout = Duration(seconds: 8);

  /// Filled from servers_v2.json on every refresh.
  static int minBuild = 0;
  static String? updateUrl;
  static String? updateMessage;

  /// Sends the same POST to the Vercel mirror and the Worker at once and
  /// uses whichever answers first (any HTTP status counts as an answer).
  static Future<http.Response> _postAny(
      http.Client client, String path, Map<String, dynamic> body) {
    final bases = <String>{
      if (apiMirrorUrl.isNotEmpty) apiMirrorUrl,
      AppConfig.vipApiUrl,
    }.toList();
    final done = Completer<http.Response>();
    var failed = 0;
    Object? lastError;
    for (final b in bases) {
      client
          .post(Uri.parse('$b$path'),
              headers: {'content-type': 'application/json'},
              body: jsonEncode(body))
          .timeout(_timeout)
          .then((r) {
        if (!done.isCompleted) done.complete(r);
      }).catchError((e) {
        lastError = e;
        failed++;
        if (failed == bases.length && !done.isCompleted) {
          done.completeError(lastError ?? Exception('No answer'));
        }
      });
    }
    return done.future;
  }

  /// Free list: from the VIP Worker (registered device only) first, through
  /// the tunnel if the direct request is blocked, then the old public file.
  static Future<List<VpnServer>> fetchPublicServers(String deviceId,
      {bool connected = false}) async {
    Future<List<VpnServer>> fromWorker(bool viaProxy) async {
      final client = viaProxy
          ? IOClient(HttpClient()
            ..findProxy = ((_) => 'PROXY 127.0.0.1:$localHttpProxyPort')
            ..connectionTimeout = const Duration(seconds: 10))
          : http.Client();
      try {
        final res = await _postAny(client, '/servers', {'device': deviceId});
        if (res.statusCode == 403) throw NotRegisteredException();
        if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
        final list = parseServerList(utf8.decode(res.bodyBytes));
        if (list.isEmpty) throw Exception('empty');
        return list;
      } finally {
        client.close();
      }
    }

    if (connected) {
      try {
        return await fromWorker(true);
      } on NotRegisteredException {
        rethrow;
      } catch (_) {}
    }
    try {
      return await fromWorker(false);
    } on NotRegisteredException {
      rethrow;
    } catch (_) {}
    if (AppConfig.serversJsonUrl.isNotEmpty) {
      final uri = Uri.parse(AppConfig.serversJsonUrl).replace(queryParameters: {
        't': DateTime.now().millisecondsSinceEpoch.toString(),
      });
      final res = await http.get(uri).timeout(_timeout);
      if (res.statusCode == 200) {
        final list = parseServerList(utf8.decode(res.bodyBytes));
        if (list.isNotEmpty) return list;
      }
    }
    throw Exception('No server list');
  }

  static List<VpnServer> parseServerList(String body, {ServerTier? forceTier}) {
    final decoded = jsonDecode(body);
    if (decoded is Map && forceTier == null) {
      minBuild = int.tryParse('${decoded['min_build'] ?? 0}') ?? 0;
      updateUrl = decoded['update_url']?.toString();
      updateMessage = decoded['update_message']?.toString();
    }
    final List list = decoded is Map ? (decoded['servers'] as List? ?? []) : decoded as List;
    final now = DateTime.now();
    return list
        .whereType<Map>()
        .where((e) => !_isExpired(e['expires'], now))
        .map((e) => VpnServer.fromJson(Map<String, dynamic>.from(e), forceTier: forceTier))
        .toList();
  }

  /// A server with an `expires` value (e.g. "2027-01-01T11:49:05") in the
  /// past is hidden automatically. No `expires` = never expires.
  static bool _isExpired(dynamic v, DateTime now) {
    if (v == null) return false;
    final t = DateTime.tryParse(v.toString().trim().replaceFirst(' ', 'T'));
    if (t == null) return false;
    return now.isAfter(t);
  }

  /// Asks the Worker whether [key] is valid. On success returns the expiry
  /// and the VIP server links.
  /// Local HTTP proxy the VPN engine opens while connected (see
  /// AppState._withHttpInbound). Used when the direct request is blocked.
  static const int localHttpProxyPort = 10808;

  /// Plan of this device from the Worker: {active, plan ('Free'/'VIP'), expires}.
  static Future<Map<String, dynamic>?> planStatus(String deviceId) async {
    final client = http.Client();
    try {
      final res = await _postAny(client, '/api/status', {'id': deviceId});
      if (res.statusCode != 200) return null;
      return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      return null;
    } finally {
      client.close();
    }
  }

  static Future<VipResult> checkVip(String key, String deviceId,
      {bool viaProxy = false}) async {
    final client = viaProxy
        ? IOClient(HttpClient()
          ..findProxy = ((_) => 'PROXY 127.0.0.1:$localHttpProxyPort')
          ..connectionTimeout = const Duration(seconds: 10))
        : http.Client();
    try {
      final res = await _postAny(
          client, '/vip', {'key': key.trim(), 'device': deviceId});
      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      } catch (_) {}
      if (res.statusCode == 200 && body['ok'] == true) {
        final exp = DateTime.tryParse(body['expires']?.toString() ?? '');
        final servers = (body['servers'] as List? ?? [])
            .whereType<Map>()
            .map((e) => VpnServer.fromJson(Map<String, dynamic>.from(e),
                forceTier: ServerTier.vip))
            .toList();
        if (exp == null) return VipResult.fail('Bad server reply');
        return VipResult.ok(exp, servers);
      }
      if (res.statusCode == 401 || res.statusCode == 403 || res.statusCode == 404) {
        return VipResult.fail(body['error']?.toString() ?? 'Invalid key',
            invalid: true);
      }
      return VipResult.fail(body['error']?.toString() ?? 'Server error (${res.statusCode})');
    } catch (e) {
      var msg = e.toString();
      if (msg.length > 160) msg = msg.substring(0, 160);
      return VipResult.fail('Network error: $msg');
    } finally {
      client.close();
    }
  }
}
