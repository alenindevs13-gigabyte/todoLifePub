import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:local_auth/local_auth.dart';

import 'user_storage.dart';

class AppLockSettings {
  const AppLockSettings({
    required this.enabled,
    required this.autoLockSeconds,
    required this.preventScreenshots,
    required this.biometricEnabled,
  });

  final bool enabled;

  /// 0 = lock immediately on background.
  final int autoLockSeconds;
  final bool preventScreenshots;
  final bool biometricEnabled;

  AppLockSettings copyWith({
    bool? enabled,
    int? autoLockSeconds,
    bool? preventScreenshots,
    bool? biometricEnabled,
  }) {
    return AppLockSettings(
      enabled: enabled ?? this.enabled,
      autoLockSeconds: autoLockSeconds ?? this.autoLockSeconds,
      preventScreenshots: preventScreenshots ?? this.preventScreenshots,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
    );
  }
}

class AppLockService {
  AppLockService(this._storage, {LocalAuthentication? auth})
    : _auth = auth ?? LocalAuthentication();

  final UserStorage _storage;
  final LocalAuthentication _auth;

  AppLockSettings loadSettings() {
    final rawSeconds = _storage.loadPrivacyAutoLockSeconds();
    final autoLock = _normalizeAutoLockSeconds(rawSeconds);
    return AppLockSettings(
      enabled: _storage.loadPrivacyLockEnabled(),
      autoLockSeconds: autoLock,
      preventScreenshots: _storage.loadPrivacyPreventScreenshots(),
      biometricEnabled: _storage.loadPrivacyBiometricEnabled(),
    );
  }

  Future<void> saveSettings(AppLockSettings s) async {
    final autoLock = _normalizeAutoLockSeconds(s.autoLockSeconds);
    await _storage.savePrivacyLockEnabled(s.enabled);
    await _storage.savePrivacyAutoLockSeconds(autoLock);
    await _storage.savePrivacyPreventScreenshots(s.preventScreenshots);
    await _storage.savePrivacyBiometricEnabled(s.biometricEnabled);
  }

  /// Только целые минуты (и 0 = сразу). Старые значения с 30 с округляются к ближайшей минуте.
  static int _normalizeAutoLockSeconds(int seconds) {
    if (seconds <= 0) return 0;
    final minutes = ((seconds + 30) ~/ 60).clamp(1, 5);
    return minutes * 60;
  }

  Future<bool> deviceAuthAvailable() async {
    try {
      final supported = await _auth.isDeviceSupported();
      final canBiometric = await _auth.canCheckBiometrics;
      final enrolled = await _auth.getAvailableBiometrics();
      return supported || canBiometric || enrolled.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticateWithDevice({
    String reason = 'Разблокировать приложение',
    bool biometricOnly = false,
  }) async {
    return _auth.authenticate(
      localizedReason: reason,
      biometricOnly: biometricOnly,
      sensitiveTransaction: false,
      // Sticky retry after pause/resume can fire a second BiometricPrompt and
      // swallow the first success on some Android builds; lock screen uses
      // explicit user action instead.
      persistAcrossBackgrounding: false,
    );
  }

  Future<bool> tryAuthenticateWithDevice({
    String reason = 'Разблокировать приложение',
    bool biometricOnly = false,
    void Function(Object error, StackTrace stack)? onError,
  }) async {
    try {
      await _auth.stopAuthentication();
    } catch (_) {}
    const maxAttempts = 3;
    const betweenAttempts = Duration(milliseconds: 450);
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      try {
        if (attempt > 0) {
          await Future<void>.delayed(betweenAttempts);
        }
        return await _auth.authenticate(
          localizedReason: reason,
          biometricOnly: biometricOnly,
          sensitiveTransaction: false,
          persistAcrossBackgrounding: false,
        );
      } on LocalAuthException catch (e, st) {
        onError?.call(e, st);
        final retry =
            attempt < maxAttempts - 1 &&
            (e.code == LocalAuthExceptionCode.authInProgress ||
                e.code == LocalAuthExceptionCode.uiUnavailable);
        if (retry) {
          await _auth.stopAuthentication();
          continue;
        }
        return false;
      } catch (e, st) {
        onError?.call(e, st);
        return false;
      }
    }
    return false;
  }

  static String hashPin(String pin) {
    final bytes = utf8.encode(pin);
    return sha256.convert(bytes).toString();
  }

  Future<bool> hasPin() async {
    final h = await _storage.loadPrivacyPinHash();
    return h != null && h.trim().isNotEmpty;
  }

  Future<void> setPin(String pin) async {
    await _storage.savePrivacyPinHash(hashPin(pin));
  }

  Future<void> clearPin() async {
    await _storage.clearPrivacyPin();
  }

  Future<bool> verifyPin(String pin) async {
    final stored = await _storage.loadPrivacyPinHash();
    if (stored == null || stored.trim().isEmpty) return false;
    return stored == hashPin(pin);
  }
}
