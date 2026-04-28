import 'package:flutter/material.dart';

import '../../../app_state.dart';
import '../../scope/app_state_scope.dart';

class PrivacyOnboardingScreen extends StatefulWidget {
  const PrivacyOnboardingScreen({super.key});

  @override
  State<PrivacyOnboardingScreen> createState() => _PrivacyOnboardingScreenState();
}

class _PrivacyOnboardingScreenState extends State<PrivacyOnboardingScreen> {
  bool _showPinSetup = false;

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final isEn = appState.locale.languageCode == 'en';

    if (_showPinSetup) {
      return _PinSetupPage(
        appState: appState,
        isEn: isEn,
        onBack: () => setState(() => _showPinSetup = false),
      );
    }

    return SafeArea(
      child: Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        isEn ? 'Protect your data' : 'Защитите ваши данные',
                        style: Theme.of(context).textTheme.titleLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isEn
                            ? 'You can set a PIN to protect tasks and finance screens if someone gets access to your phone.'
                            : 'Можно установить PIN-код, чтобы защитить задачи и финансы, если кто-то возьмёт телефон.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () => setState(() => _showPinSetup = true),
                        child: Text(isEn ? 'Set PIN' : 'Установить PIN'),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: () async {
                          await appState.dismissPrivacyOnboarding();
                        },
                        child: Text(isEn ? 'Skip for now' : 'Позже'),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isEn
                            ? 'You can always change this later in Settings → Privacy.'
                            : 'Можно изменить позже в Настройки → Конфиденциальность.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PinSetupPage extends StatefulWidget {
  const _PinSetupPage({
    required this.appState,
    required this.isEn,
    required this.onBack,
  });

  final AppState appState;
  final bool isEn;
  final VoidCallback onBack;

  @override
  State<_PinSetupPage> createState() => _PinSetupPageState();
}

class _PinSetupPageState extends State<_PinSetupPage> {
  final _pin1 = TextEditingController();
  final _pin2 = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _pin1.dispose();
    _pin2.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final a = _pin1.text.trim();
    final b = _pin2.text.trim();
    if (a.length < 4 || b.length < 4) {
      setState(() => _error = 'PIN должен быть минимум 4 цифры');
      return;
    }
    if (a != b) {
      setState(() => _error = 'PIN не совпадает');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.appState.setAppPin(a);
      if (!mounted) return;
      await widget.appState.updateLockSettings(
        widget.appState.lockSettings.copyWith(enabled: true),
      );
      widget.appState.unlock();
      await widget.appState.dismissPrivacyOnboarding();
    } catch (e, st) {
      widget.appState.recordError(e, st, context: 'set_pin_onboarding');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Не удалось сохранить PIN на этом устройстве';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEn = widget.isEn;

    return SafeArea(
      child: Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        isEn ? 'Set app PIN' : 'Установка PIN-кода',
                        style: Theme.of(context).textTheme.titleLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isEn
                            ? 'Enter and confirm a PIN. It will be used to unlock the app.'
                            : 'Введите и повторите PIN-код. Он будет использоваться для разблокировки приложения.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _pin1,
                        keyboardType: TextInputType.number,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: isEn ? 'New PIN' : 'Новый PIN',
                          border: const OutlineInputBorder(),
                          errorText: _error,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _pin2,
                        keyboardType: TextInputType.number,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: isEn ? 'Repeat PIN' : 'Повторите PIN',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _busy ? null : _save,
                        child: _busy
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(isEn ? 'Set PIN' : 'Установить PIN'),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: _busy ? null : widget.onBack,
                        child: Text(isEn ? 'Back' : 'Назад'),
                      ),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => widget.appState.dismissPrivacyOnboarding(),
                        child: Text(isEn ? 'Set later' : 'Установить позже'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

