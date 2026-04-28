import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;

import 'user_storage.dart';

/// Bug report sender with simple offline queue.
///
/// Configure endpoint/key via:
/// - --dart-define=BUGREPORT_ENDPOINT=https://.../bugreport
/// - --dart-define=BUGREPORT_API_KEY=...
class BugReportService {
  BugReportService(this._storage);

  final UserStorage _storage;

  static const String endpoint =
      String.fromEnvironment('BUGREPORT_ENDPOINT', defaultValue: '');
  static const String apiKey =
      String.fromEnvironment('BUGREPORT_API_KEY', defaultValue: '');
  static const String appVersion =
      String.fromEnvironment('APP_VERSION', defaultValue: '');

  Future<bool> sendNow(String reportText) async {
    if (endpoint.trim().isEmpty) return false;
    if (kIsWeb) return false;
    final uri = Uri.tryParse(endpoint);
    if (uri == null) return false;

    final payload = <String, Object?>{
      'ts': DateTime.now().toIso8601String(),
      'report': reportText,
      if (appVersion.trim().isNotEmpty) 'appVersion': appVersion,
      'platform': Platform.operatingSystem,
    };

    final client = HttpClient();
    try {
      final req = await client.postUrl(uri);
      req.headers.contentType = ContentType.json;
      if (apiKey.trim().isNotEmpty) {
        req.headers.set('x-bugreport-key', apiKey);
      }
      req.add(utf8.encode(jsonEncode(payload)));
      final res = await req.close();
      final ok = res.statusCode >= 200 && res.statusCode < 300;
      await res.drain<void>();
      return ok;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  Future<void> enqueue(String reportText) async {
    final q = await _loadQueue();
    q.add(reportText);
    await _saveQueue(q);
  }

  Future<int> flush() async {
    final q = await _loadQueue();
    if (q.isEmpty) return 0;

    final remaining = <String>[];
    var sent = 0;
    for (final item in q) {
      final ok = await sendNow(item);
      if (ok) {
        sent += 1;
      } else {
        remaining.add(item);
      }
    }
    await _saveQueue(remaining);
    return sent;
  }

  Future<List<String>> _loadQueue() async {
    final raw = _storage.loadBugReportQueueJson();
    if (raw == null || raw.trim().isEmpty) return <String>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <String>[];
      return decoded.map((e) => e?.toString() ?? '').where((s) => s.trim().isNotEmpty).toList();
    } catch (_) {
      return <String>[];
    }
  }

  Future<void> _saveQueue(List<String> items) async {
    try {
      await _storage.saveBugReportQueueJson(jsonEncode(items));
    } catch (_) {
      // Best-effort.
    }
  }
}

