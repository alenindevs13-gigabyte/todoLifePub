import 'package:flutter/material.dart';

import '../../../app_state.dart';
import '../../../l10n/app_strings.dart';
import '../../scope/app_state_scope.dart';

class AppLockScreen extends StatefulWidget {
  const AppLockScreen({super.key});

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  final _pin = TextEditingController();
  final _pinFocus = FocusNode();
  bool _busy = false;
  String? _error;
  bool? _hasPin;
  bool? _deviceAuthAvailable;
  bool? _initBiometricSetting;
  bool _initInFlight = false;
  bool _showPinEntry = false;
  AppState? _cachedAppState;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _cachedAppState ??= AppStateScope.maybeOf(context);
  }

  @override
  void dispose() {
    _cachedAppState?.setAwaitingLockScreenBiometric(false);
    _pinFocus.dispose();
    _pin.dispose();
    super.dispose();
  }

  Future<void> _init(AppState appState) async {
    final bio = appState.lockSettings.biometricEnabled;
    if (_initBiometricSetting != bio) {
      _initBiometricSetting = bio;
      _deviceAuthAvailable = null;
    }
    if (_hasPin != null && _deviceAuthAvailable != null) return;
    if (_initInFlight) return;
    _initInFlight = true;
    try {
      final hasPin = await appState.appLockHasPin();
      final dev = appState.lockSettings.biometricEnabled
          ? await appState.deviceAuthAvailable()
          : false;
      if (!mounted) return;
      setState(() {
        _hasPin = hasPin;
        _deviceAuthAvailable = dev;
      });
    } finally {
      _initInFlight = false;
    }
  }

  void _openPinEntry() {
    setState(() {
      _showPinEntry = true;
      _error = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        FocusScope.of(context).requestFocus(_pinFocus);
      }
    });
  }

  void _closePinEntry() {
    FocusScope.of(context).unfocus();
    setState(() {
      _showPinEntry = false;
      _pin.clear();
      _error = null;
    });
  }

  Future<void> _unlockWithPin(AppState appState) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await appState.verifyAppPin(_pin.text.trim());
    if (!mounted) return;
    if (ok) {
      appState.unlock();
    } else {
      setState(() => _error = context.tr('Неверный PIN'));
    }
    setState(() => _busy = false);
  }

  Future<void> _unlockWithDevice(AppState appState) async {
    appState.setAwaitingLockScreenBiometric(true);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final ok = await appState.authenticateWithDevice();
      if (!mounted) return;
      if (ok) {
        appState.unlock();
      } else {
        setState(() => _error = context.tr('Не удалось подтвердить'));
      }
    } finally {
      appState.setAwaitingLockScreenBiometric(false);
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    _init(appState);

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final initializing = _hasPin == null || _deviceAuthAvailable == null;
    final hasPin = _hasPin ?? false;
    final dev = _deviceAuthAvailable ?? false;

    final subtitleText = initializing
        ? null
        : !hasPin
            ? null
            : _showPinEntry
                ? context.tr('Введите PIN-код')
                : context.tr('Сначала выберите способ разблокировки.');

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              colorScheme.surface,
              Color.alphaBlend(
                colorScheme.primary.withValues(alpha: theme.brightness == Brightness.dark ? 0.12 : 0.08),
                colorScheme.surface,
              ),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.55),
                        boxShadow: [
                          BoxShadow(
                            color: colorScheme.shadow.withValues(alpha: 0.06),
                            blurRadius: 20,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.lock_rounded,
                        size: 64,
                        color: colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      context.tr('Приложение заблокировано'),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (subtitleText != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        subtitleText,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: 28),
                    if (initializing)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: CircularProgressIndicator(),
                      ),
                    if (!initializing && !hasPin)
                      Column(
                        children: [
                          Text(
                            context.tr(
                              'PIN-код не установлен.\nВы можете установить его позже в настройках.',
                            ),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyLarge,
                          ),
                          const SizedBox(height: 24),
                          FilledButton(
                            onPressed: _busy
                                ? null
                                : () async {
                                    await appState.updateLockSettings(
                                      appState.lockSettings.copyWith(
                                        enabled: false,
                                      ),
                                    );
                                    appState.unlock();
                                  },
                            child: Text(context.tr('Позже')),
                          ),
                        ],
                      ),
                    if (!initializing && hasPin && !_showPinEntry) ...[
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _busy ? null : () => _openPinEntry(),
                          child: Text(context.tr('Разблокировать')),
                        ),
                      ),
                      if (dev) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: _busy
                                ? null
                                : () => _unlockWithDevice(appState),
                            child: Text(
                              context.tr(
                                'Использовать биометрию/пароль устройства',
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ],
                    ],
                    if (!initializing && hasPin && _showPinEntry) ...[
                      TextField(
                        controller: _pin,
                        focusNode: _pinFocus,
                        obscureText: true,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) {
                          if (!_busy) _unlockWithPin(appState);
                        },
                        decoration: InputDecoration(
                          labelText: 'PIN',
                          filled: true,
                          fillColor: colorScheme.surfaceContainerHighest
                              .withValues(alpha: 0.35),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          errorText: _error,
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _busy
                              ? null
                              : () => _unlockWithPin(appState),
                          child: Text(context.tr('Разблокировать')),
                        ),
                      ),
                      if (dev) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: _busy
                                ? null
                                : () => _unlockWithDevice(appState),
                            child: Text(
                              context.tr(
                                'Использовать биометрию/пароль устройства',
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ],
                      TextButton(
                        onPressed: _busy ? null : _closePinEntry,
                        child: Text(context.tr('Назад')),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
