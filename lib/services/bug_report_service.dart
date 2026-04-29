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

class SupportAttachment {
  const SupportAttachment({
    required this.fileName,
    required this.mimeType,
    required this.kind,
    required this.sizeBytes,
    required this.base64Data,
  });

  final String fileName;
  final String mimeType;
  final String kind;
  final int sizeBytes;
  final String base64Data;

  Map<String, Object?> toJson() => {
    'fileName': fileName,
    'mimeType': mimeType,
    'kind': kind,
    'sizeBytes': sizeBytes,
    'base64Data': base64Data,
  };

  static SupportAttachment? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final fileName = raw['fileName']?.toString().trim() ?? '';
    final mimeType = raw['mimeType']?.toString().trim() ?? '';
    final kind = raw['kind']?.toString().trim() ?? '';
    final base64Data = raw['base64Data']?.toString().trim() ?? '';
    final sizeBytes = raw['sizeBytes'] is num
        ? (raw['sizeBytes'] as num).toInt()
        : int.tryParse(raw['sizeBytes']?.toString() ?? '') ?? 0;
    if (fileName.isEmpty || mimeType.isEmpty || base64Data.isEmpty) {
      return null;
    }
    return SupportAttachment(
      fileName: fileName,
      mimeType: mimeType,
      kind: kind.isEmpty ? 'file' : kind,
      sizeBytes: sizeBytes,
      base64Data: base64Data,
    );
  }
}

class SupportMessage {
  const SupportMessage({
    required this.message,
    required this.locale,
    this.attachment,
  });

  final String message;
  final String locale;
  final SupportAttachment? attachment;

  Map<String, Object?> toJson() => {
    'message': message,
    'locale': locale,
    if (attachment != null) 'attachment': attachment!.toJson(),
  };

  static SupportMessage? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final message = raw['message']?.toString().trim() ?? '';
    if (message.isEmpty) return null;
    final locale = raw['locale']?.toString().trim() ?? 'ru';
    return SupportMessage(
      message: message,
      locale: locale,
      attachment: SupportAttachment.fromJson(raw['attachment']),
    );
  }
}

/// Bug report sender with simple offline queue.
///
/// [BUGREPORT_ENDPOINT] defaults to the deployed Cloudflare worker URL so that
/// release APKs send reports without extra `--dart-define`, unless you override it.
///
/// [BUGREPORT_API_KEY] must match the worker secret when `BUGREPORT_API_KEY` is
/// set in the worker environment; use `--dart-define` or
/// `--dart-define-from-file` (see `bugreport_define.example.json`).
///
/// Configure endpoint/key via:
/// - --dart-define=BUGREPORT_ENDPOINT=https://.../bugreport
/// - --dart-define=BUGREPORT_API_KEY=...
class BugReportService {
  BugReportService(this._storage);

  final UserStorage _storage;

  static const String _defaultEndpoint =
      'https://todolife-bugreports.alenindevs13.workers.dev/bugreport';

  static const String endpoint = String.fromEnvironment(
    'BUGREPORT_ENDPOINT',
    defaultValue: _defaultEndpoint,
  );
  static const String apiKey = String.fromEnvironment(
    'BUGREPORT_API_KEY',
    defaultValue: '',
  );
  static const String supportEndpoint = String.fromEnvironment(
    'SUPPORT_ENDPOINT',
    defaultValue: '',
  );
  static const String supportApiKey = String.fromEnvironment(
    'SUPPORT_API_KEY',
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

  Future<BugReportSendResult> sendSupportNowDetailed(
    SupportMessage support,
  ) async {
    final resolvedEndpoint = _resolvedSupportEndpoint();
    if (resolvedEndpoint.trim().isEmpty) {
      return const BugReportSendResult(BugReportSendStatus.endpointMissing);
    }
    if (kIsWeb) {
      return const BugReportSendResult(BugReportSendStatus.unsupportedPlatform);
    }
    final uri = Uri.tryParse(resolvedEndpoint);
    if (uri == null) {
      return const BugReportSendResult(BugReportSendStatus.invalidEndpoint);
    }

    final payload = <String, Object?>{
      'ts': DateTime.now().toIso8601String(),
      'message': support.message,
      'locale': support.locale,
      if (appVersion.trim().isNotEmpty) 'appVersion': appVersion,
      'platform': Platform.operatingSystem,
      if (support.attachment != null)
        'attachment': support.attachment!.toJson(),
    };

    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 25);
    try {
      final req = await client.postUrl(uri);
      req.headers.contentType = ContentType.json;
      final key = supportApiKey.trim().isNotEmpty ? supportApiKey : apiKey;
      if (key.trim().isNotEmpty) {
        req.headers.set('x-bugreport-key', key);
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

  Future<void> enqueueSupportMessage(SupportMessage support) async {
    final q = await _loadSupportQueue();
    q.add(support);
    await _saveSupportQueue(q);
  }

  Future<int> flushSupport() async {
    final q = await _loadSupportQueue();
    if (q.isEmpty) return 0;

    final remaining = <SupportMessage>[];
    var sent = 0;
    for (var i = 0; i < q.length; i++) {
      final item = q[i];
      final result = await sendSupportNowDetailed(item);
      if (result.sent) {
        sent += 1;
      } else {
        remaining.addAll(q.sublist(i));
        break;
      }
    }
    await _saveSupportQueue(remaining);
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

  Future<List<SupportMessage>> _loadSupportQueue() async {
    final raw = _storage.loadSupportMessageQueueJson();
    if (raw == null || raw.trim().isEmpty) return <SupportMessage>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <SupportMessage>[];
      return decoded
          .map(SupportMessage.fromJson)
          .whereType<SupportMessage>()
          .toList();
    } catch (_) {
      return <SupportMessage>[];
    }
  }

  Future<void> _saveSupportQueue(List<SupportMessage> items) async {
    try {
      await _storage.saveSupportMessageQueueJson(
        jsonEncode(items.map((e) => e.toJson()).toList()),
      );
    } catch (_) {
      // Best-effort.
    }
  }

  String _resolvedSupportEndpoint() {
    if (supportEndpoint.trim().isNotEmpty) return supportEndpoint.trim();
    final uri = Uri.tryParse(endpoint);
    if (uri == null) return '';
    return uri.replace(path: '/support').toString();
  }
}
