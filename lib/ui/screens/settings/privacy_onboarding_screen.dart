import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app_state.dart';
import '../../scope/app_state_scope.dart';

/// Высота кнопки «Назад» в шапке онбординга.
const double _kOnboardingTopChromeHeight = 36;

/// Масштаб переключателя RU/EN относительно «старого» компактного вида.
const double _kLocaleSwitchScale = 1.2;

double get _onboardingTopChromeRowHeight =>
    (_kOnboardingTopChromeHeight * _kLocaleSwitchScale).ceilToDouble();

/// Оборачивает переключатель локали с масштабом [ _kLocaleSwitchScale ].
Widget _scaledLanguageSwitch({
  required AppState appState,
}) {
  return Transform.scale(
    scale: _kLocaleSwitchScale,
    alignment: Alignment.center,
    child: _OnboardingLanguageSwitch(appState: appState),
  );
}

class PrivacyOnboardingScreen extends StatefulWidget {
  const PrivacyOnboardingScreen({super.key});

  @override
  State<PrivacyOnboardingScreen> createState() =>
      _PrivacyOnboardingScreenState();
}

class _PrivacyOnboardingScreenState extends State<PrivacyOnboardingScreen> {
  bool _showPinSetup = false;
  bool _showPinOffer = false;
  int _page = 0;

  static const _ruPages = [
    (
      icon: Icons.home_outlined,
      title: 'Главная',
      text:
          'Здесь видны привычки, цитаты и быстрый календарь. Главная помогает начать день без лишних переходов.',
    ),
    (
      icon: Icons.checklist_outlined,
      title: 'Задачи',
      text:
          'Ежедневные задачи переносятся на следующий день, выполненные попадают в архив, долгосрочные можно вести с дедлайном.',
    ),
    (
      icon: Icons.calendar_month_outlined,
      title: 'Календарь и привычки',
      text:
          'Создавайте события, включайте напоминания и закрепляйте привычки на главном экране.',
    ),
    (
      icon: Icons.account_balance_wallet_outlined,
      title: 'Финансы',
      text:
          'Планируйте средства, рассчитывайте вклад и цель накоплений. Финансовые данные остаются на устройстве и относятся к чувствительным.',
    ),
    (
      icon: Icons.settings_outlined,
      title: 'Настройки',
      text:
          'Настройте тему, язык, уведомления, архив задач и защиту данных. После обучения предложим установить PIN.',
    ),
    (
      icon: Icons.privacy_tip_outlined,
      title: 'Конфиденциальность и отчёты',
      text:
          'Отчёты о сбоях в разделе «Конфиденциальность» управляют автоматической отправкой: если они выключены, на сервер ничего не уходит само и очередь автоотчётов не пополняется. Краткие технические записи об ошибках могут храниться только на устройстве, чтобы при ручной отправке баг-репорта можно было приложить диагностику; наружу данные уходят только по вашему действию.',
    ),
  ];

  static const _enPages = [
    (
      icon: Icons.home_outlined,
      title: 'Home',
      text:
          'See habits, quotes, and the quick calendar. Home helps you start the day without extra navigation.',
    ),
    (
      icon: Icons.checklist_outlined,
      title: 'Tasks',
      text:
          'Daily tasks carry over, completed tasks go to the archive, and long-term tasks can have deadlines.',
    ),
    (
      icon: Icons.calendar_month_outlined,
      title: 'Calendar and habits',
      text:
          'Create events, enable reminders, and pin habit trackers to the home screen.',
    ),
    (
      icon: Icons.account_balance_wallet_outlined,
      title: 'Finance',
      text:
          'Plan funds, calculate deposits, and estimate savings goals. Financial data stays on your device and is treated as sensitive.',
    ),
    (
      icon: Icons.settings_outlined,
      title: 'Settings',
      text:
          'Adjust theme, language, notifications, archive cleanup, and data protection. We will offer a PIN after onboarding.',
    ),
    (
      icon: Icons.privacy_tip_outlined,
      title: 'Privacy and reports',
      text:
          'Crash reports under Privacy control automatic sending: when off, nothing is sent automatically and the auto-report queue is not filled. Brief technical error notes may still be kept on-device so a manual bug report can include diagnostics; data leaves the device only if you choose to send a report yourself.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final isEn = appState.locale.languageCode == 'en';
    final background = Theme.of(context).colorScheme.surface;

    if (_showPinSetup) {
      return _OnboardingSystemChrome(
        background: background,
        child: _PinSetupPage(
          appState: appState,
          isEn: isEn,
          onBack: () => setState(() => _showPinSetup = false),
        ),
      );
    }

    if (!_showPinOffer) {
      final pages = isEn ? _enPages : _ruPages;
      final item = pages[_page];
      final isLast = _page == pages.length - 1;

      return _OnboardingSystemChrome(
        background: background,
        child: Scaffold(
          backgroundColor: background,
          body: SafeArea(
            child: Center(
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
                          SizedBox(
                            height: _onboardingTopChromeRowHeight,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                _FramedBackButton(
                                  dimension: _kOnboardingTopChromeHeight,
                                  enabled: _page > 0,
                                  onPressed: () => setState(() => _page--),
                                ),
                                const Spacer(),
                                _scaledLanguageSwitch(appState: appState),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Center(child: Icon(item.icon, size: 52)),
                          const SizedBox(height: 16),
                          Text(
                            item.title,
                            style: Theme.of(context).textTheme.headlineSmall,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(item.text, textAlign: TextAlign.center),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              for (var i = 0; i < pages.length; i++)
                                Container(
                                  width: i == _page ? 20 : 8,
                                  height: 8,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(99),
                                    color: i == _page
                                        ? Theme.of(context).colorScheme.primary
                                        : Theme.of(
                                            context,
                                          ).colorScheme.outlineVariant,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Align(
                            alignment: Alignment.center,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 280),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  FilledButton(
                                    onPressed: () {
                                      if (isLast) {
                                        setState(() => _showPinOffer = true);
                                      } else {
                                        setState(() => _page++);
                                      }
                                    },
                                    child: Text(
                                      isLast
                                          ? (isEn ? 'Finish' : 'Завершить')
                                          : (isEn ? 'Next' : 'Далее'),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        setState(() => _showPinOffer = true),
                                    child: Text(
                                      isEn ? 'Skip tutorial' : 'Пропустить',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return _OnboardingSystemChrome(
      background: background,
      child: Scaffold(
        backgroundColor: background,
        body: SafeArea(
          child: Center(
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
                        SizedBox(
                          height: _onboardingTopChromeRowHeight,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              _FramedBackButton(
                                dimension: _kOnboardingTopChromeHeight,
                                onPressed: () => setState(() {
                                  _showPinOffer = false;
                                  _page =
                                      (isEn ? _enPages : _ruPages).length - 1;
                                }),
                              ),
                              const Spacer(),
                              _scaledLanguageSwitch(appState: appState),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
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
                        Align(
                          alignment: Alignment.center,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 280),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                FilledButton(
                                  onPressed: () =>
                                      setState(() => _showPinSetup = true),
                                  child: Text(
                                    isEn ? 'Set PIN' : 'Установить PIN',
                                  ),
                                ),
                                TextButton(
                                  onPressed: () async {
                                    await appState.dismissPrivacyOnboarding();
                                  },
                                  child: Text(
                                    isEn ? 'Skip for now' : 'Позже',
                                  ),
                                ),
                              ],
                            ),
                          ),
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
      ),
    );
  }
}

class _OnboardingSystemChrome extends StatelessWidget {
  const _OnboardingSystemChrome({
    required this.background,
    required this.child,
  });

  final Color background;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: background,
        systemNavigationBarColor: background,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: ColoredBox(color: background, child: child),
    );
  }
}

class _FramedBackButton extends StatelessWidget {
  const _FramedBackButton({
    required this.onPressed,
    this.enabled = true,
    this.dimension = _kOnboardingTopChromeHeight,
  });

  final VoidCallback onPressed;
  final bool enabled;
  final double dimension;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = (dimension * 8 / 28).clamp(6.0, 12.0);
    final iconSize = (dimension * 18 / 28).clamp(16.0, 24.0);
    return InkWell(
      borderRadius: BorderRadius.circular(radius),
      onTap: enabled ? onPressed : null,
      child: Opacity(
        opacity: enabled ? 1 : 0,
        child: SizedBox(
          width: dimension,
          height: dimension,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Center(
              child: Icon(
                Icons.arrow_back,
                color: scheme.onSurface,
                size: iconSize,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingLanguageSwitch extends StatelessWidget {
  const _OnboardingLanguageSwitch({required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    final selected = appState.locale.languageCode == 'en' ? 'en' : 'ru';
    return SegmentedButton<String>(
      showSelectedIcon: false,
      style: ButtonStyle(
        minimumSize: WidgetStatePropertyAll(
          Size(0, _kOnboardingTopChromeHeight),
        ),
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      segments: const [
        ButtonSegment(value: 'ru', label: Text('RU')),
        ButtonSegment(value: 'en', label: Text('EN')),
      ],
      selected: {selected},
      onSelectionChanged: (value) {
        appState.setLanguageCode(value.first);
      },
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
      setState(
        () => _error = widget.isEn
            ? 'PIN must be at least 4 digits'
            : 'PIN должен быть минимум 4 цифры',
      );
      return;
    }
    if (a != b) {
      setState(
        () => _error = widget.isEn ? 'PIN does not match' : 'PIN не совпадает',
      );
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
        _error = widget.isEn
            ? 'Could not save PIN on this device'
            : 'Не удалось сохранить PIN на этом устройстве';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEn = widget.isEn;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: _onboardingTopChromeRowHeight,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              _FramedBackButton(
                                dimension: _kOnboardingTopChromeHeight,
                                onPressed: widget.onBack,
                              ),
                              const Spacer(),
                              _scaledLanguageSwitch(appState: widget.appState),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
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
                        Align(
                          alignment: Alignment.center,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 280),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextField(
                                  controller: _pin1,
                                  keyboardType: TextInputType.number,
                                  obscureText: true,
                                  decoration: InputDecoration(
                                    labelText:
                                        isEn ? 'New PIN' : 'Новый PIN',
                                    alignLabelWithHint: true,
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
                                    labelText:
                                        isEn ? 'Repeat PIN' : 'Повторите PIN',
                                    alignLabelWithHint: true,
                                    border: const OutlineInputBorder(),
                                  ),
                                ),
                                const SizedBox(height: 20),
                                FilledButton(
                                  onPressed: _busy ? null : _save,
                                  child: _busy
                                      ? SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Theme.of(context)
                                                        .brightness ==
                                                    Brightness.dark
                                                ? Theme.of(context)
                                                    .colorScheme
                                                    .surface
                                                : Theme.of(context)
                                                    .colorScheme
                                                    .onPrimaryContainer,
                                          ),
                                        )
                                      : Text(
                                          isEn ? 'Set PIN' : 'Установить PIN',
                                        ),
                                ),
                                TextButton(
                                  onPressed: _busy ? null : widget.onBack,
                                  child: Text(
                                    isEn ? 'Back' : 'Назад',
                                  ),
                                ),
                                TextButton(
                                  onPressed: _busy
                                      ? null
                                      : () => widget.appState
                                          .dismissPrivacyOnboarding(),
                                  child: Text(
                                    isEn ? 'Set later' : 'Установить позже',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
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
