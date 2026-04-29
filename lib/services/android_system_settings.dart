import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class AndroidSystemSettings {
  static const _channel = MethodChannel('todolife/system');

  static Future<void> openNotificationSettings() async {
    if (kIsWeb || !Platform.isAndroid) return;
    await _channel.invokeMethod<void>('openNotificationSettings');
  }

  static Future<void> openAppSettings() async {
    if (kIsWeb || !Platform.isAndroid) return;
    await _channel.invokeMethod<void>('openAppSettings');
  }
}
