import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;

import 'user_storage.dart';

enum BugReportSendStatus {
  sent,
  endpointMissing,
  invalidEndpoint,
  unsupportedPlatform,
  unauthorized,
  serverError,
  networkError,
}

class BugReportSendResult {
  const BugReportSendResult(this.status, {this.statusCode});

  final BugReportSendStatus status;
  final int? statusCode;

  bool get sent => status == BugReportSendStatus.sent;
  bool get shouldQueue =>
      status == BugReportSendStatus.networkError ||
      status == BugReportSendStatus.serverError;
}

/// Bug report sender with simple offline queue.
///
/// Configure endpoint/key via:
/// - --dart-define=BUGREPORT_ENDPOINT=https://.../bugreport
/// - --dart-define=BUGREPORT_API_KEY=...
class BugReportService {
  BugReportService(this._storage);

  final UserStorage _storage;

  static const String endpoint = String.fromEnvironment(
    'BUGREPORT_ENDPOINT',
    defaultValue: '',
  );
  static const String apiKey = String.fromEnvironment(
    'BUGREPORT_API_KEY',
    defaultValue: '',
  );
  static const String appVersion = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '',
  );

  Future<BugReportSendResult> sendNowDetailed(String reportText) async {
    if (endpoint.trim().isEmpty) {
      return const BugReportSendResult(BugReportSendStatus.endpointMissing);
    }
    if (kIsWeb) {
      return const BugReportSendResult(BugReportSendStatus.unsupportedPlatform);
    }
    final uri = Uri.tryParse(endpoint);
    if (uri == null) {
      return const BugReportSendResult(BugReportSendStatus.invalidEndpoint);
    }

    final payload = <String, Object?>{
      'ts': DateTime.now().toIso8601String(),
      'report': reportText,
      if (appVersion.trim().isNotEmpty) 'appVersion': appVersion,
      'platform': Platform.operatingSystem,
    };

    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 25);
    try {
      final req = await client.postUrl(uri);
      req.headers.contentType = ContentType.json;
      if (apiKey.trim().isNotEmpty) {
        req.headers.set('x-bugreport-key', apiKey);
      }
      req.add(utf8.encode(jsonEncode(payload)));
      final res = await req.close();
      final statusCode = res.statusCode;
      await res.drain<void>();
      if (statusCode >= 200 && statusCode < 300) {
        return BugReportSendResult(
          BugReportSendStatus.sent,
          statusCode: statusCode,
        );
      }
      if (statusCode == HttpStatus.unauthorized ||
          statusCode == HttpStatus.forbidden) {
        return BugReportSendResult(
          BugReportSendStatus.unauthorized,
          statusCode: statusCode,
        );
      }
      return BugReportSendResult(
        BugReportSendStatus.serverError,
        statusCode: statusCode,
      );
    } catch (_) {
      return const BugReportSendResult(BugReportSendStatus.networkError);
    } finally {
      client.close(force: true);
    }
  }

  Future<bool> sendNow(String reportText) async {
    final result = await sendNowDetailed(reportText);
    return result.sent;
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
    for (var i = 0; i < q.length; i++) {
      final item = q[i];
      final result = await sendNowDetailed(item);
      if (result.sent) {
        sent += 1;
      } else {
        remaining.addAll(q.sublist(i));
        break;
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
      return decoded
          .map((e) => e?.toString() ?? '')
          .where((s) => s.trim().isNotEmpty)
          .toList();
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
