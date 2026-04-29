import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences_windows/shared_preferences_windows.dart';

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'app_state.dart';
import 'l10n/app_strings.dart';
import 'router/app_router.dart';
import 'services/notifications_service.dart';
import 'services/user_storage.dart';
import 'ui/theme/app_theme.dart';
import 'ui/screens/settings/app_lock_screen.dart';
import 'services/android_secure_screen.dart';
import 'ui/scope/app_state_scope.dart';
import 'ui/screens/settings/privacy_onboarding_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Some platforms resolve Russian locale as `ru`, others as `ru_RU`.
  await initializeDateFormatting('ru');
  await initializeDateFormatting('ru_RU');
  Intl.defaultLocale = 'ru_RU';
  if (!kIsWeb && Platform.isWindows) {
    SharedPreferencesWindows.registerWith();
  }
  final storage = await UserStorage.open();
  final appState = AppState(storage);

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    final st = details.stack ?? StackTrace.current;
    appState.recordError(details.exception, st, context: 'FlutterError');
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    appState.recordError(error, stack, context: 'PlatformDispatcher');
    return false; // keep default behavior
  };

  runApp(MyApp(appState: appState));

  NotificationsService? notifications;
  // Notifications are implemented only for Android (per spec).
  if (!kIsWeb && Platform.isAndroid) {
    notifications = await NotificationsService.createAndInit();
  }
  appState.setNotificationsService(notifications);

  await appState.init();

  // Android privacy hardening: prevent screenshots if enabled.
  await AndroidSecureScreen.setSecure(appState.lockSettings.preventScreenshots);
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, required this.appState});

  final AppState appState;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AppRouter _appRouter = AppRouter(widget.appState);
  bool _firstStepsPromptShowing = false;
  bool _firstStepCompletionSnackQueued = false;
  bool _crashApologySnackQueued = false;
  AppLifecycleState? _lifecycle;
  late final _LifecycleObserver _observer = _LifecycleObserver(
    widget.appState,
    onState: (s) {
      if (!mounted) return;
      setState(() => _lifecycle = s);
    },
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(_observer);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(_observer);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        if (!widget.appState.ready) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: widget.appState.themeMode,
            home: const _HeartbeatLoadingScreen(),
          );
        }

        return MaterialApp.router(
          debugShowCheckedModeBanner: false,
          title: 'todoLife',
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: widget.appState.themeMode,
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('ru', 'RU'), Locale('en', 'US')],
          locale: widget.appState.locale,
          routerConfig: _appRouter.router,
          builder: (context, child) {
            final locked =
                widget.appState.lockSettings.enabled && widget.appState.locked;
            // When app is backgrounded/inactive, cover UI to hide it in app switcher.
            final shouldObscure =
                _lifecycle == AppLifecycleState.inactive ||
                _lifecycle == AppLifecycleState.paused;
            final showOnboarding = widget.appState.showPrivacyOnboarding;
            final canShowFirstStepsPrompt =
                widget.appState.shouldOfferFirstSteps &&
                !showOnboarding &&
                !locked &&
                !shouldObscure &&
                !_firstStepsPromptShowing;
            if (canShowFirstStepsPrompt) {
              _firstStepsPromptShowing = true;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                _showFirstStepsOffer();
              });
            }
            final completedFirstStep =
                widget.appState.recentlyCompletedFirstStep;
            if (completedFirstStep != null &&
                !_firstStepCompletionSnackQueued &&
                !showOnboarding &&
                !locked &&
                !shouldObscure) {
              _firstStepCompletionSnackQueued = true;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _showFirstStepCompletedAndReturn(completedFirstStep);
              });
            }
            if (!widget.appState.crashApologySnackPending) {
              _crashApologySnackQueued = false;
            }
            if (widget.appState.crashApologySnackPending &&
                !_crashApologySnackQueued) {
              _crashApologySnackQueued = true;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                widget.appState.clearCrashApologySnackPending();
                _crashApologySnackQueued = false;
                final ctx = _appRouter.rootNavigatorKey.currentContext;
                if (ctx == null) return;
                final messenger = ScaffoldMessenger.maybeOf(ctx);
                messenger?.showSnackBar(
                  SnackBar(
                    content: Text(
                      '${ctx.tr('Произошла ошибка')}\n\n${ctx.tr('Мы получили технический отчёт о недавнем сбое. Если не было сети, отчёт будет отправлен при следующем подключении. Приносим извинения за неудобства — мы учтём сбой и продолжим улучшать todoLife.')}',
                    ),
                  ),
                );
              });
            }
            return Stack(
              children: [
                ?child,
                if (shouldObscure)
                  const Positioned.fill(child: ColoredBox(color: Colors.black)),
                if (showOnboarding)
                  Positioned.fill(
                    child: AppStateScope(
                      notifier: widget.appState,
                      child: Material(
                        color: Theme.of(context).colorScheme.surface,
                        child: PrivacyOnboardingScreen(),
                      ),
                    ),
                  ),
                if (locked)
                  Positioned.fill(
                    child: AppStateScope(
                      notifier: widget.appState,
                      child: const Material(
                        color: Colors.black,
                        child: AppLockScreen(),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showFirstStepsOffer() async {
    final context = _appRouter.rootNavigatorKey.currentContext;
    if (context == null) {
      _firstStepsPromptShowing = false;
      return;
    }
    final laterMessage = context.tr(
      'Быстрый старт можно пройти позже: Настройки → Первые шаги.',
    );
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.tr('Пройти быстрый старт?')),
        content: Text(
          '${context.tr('Короткое обучение поможет пройти основные разделы todoLife.')}\n\n'
          '${context.tr('Можно отказаться и изучать приложение самостоятельно. Вернуться можно позже: Настройки → Первые шаги.')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(context.tr('Не сейчас')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(context.tr('Пройти')),
          ),
        ],
      ),
    );
    _firstStepsPromptShowing = false;
    if (!mounted) return;
    if (accepted == true) {
      await widget.appState.acceptFirstStepsOffer();
      if (!mounted) return;
      _appRouter.router.go('/settings/first-steps');
      return;
    }
    await widget.appState.dismissFirstStepsOffer();
    if (!mounted) return;
    _showFirstStepsLaterSnack(laterMessage);
  }

  void _showFirstStepsLaterSnack(String message) {
    final snackContext = _appRouter.rootNavigatorKey.currentContext;
    if (snackContext == null) return;
    final messenger = ScaffoldMessenger.maybeOf(snackContext);
    messenger
      ?..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _showFirstStepCompletedAndReturn(FirstStepDefinition step) {
    if (!mounted) return;
    widget.appState.clearRecentlyCompletedFirstStep();
    final allStepsCompleted = widget.appState.firstStepsCompleted;
    final context = _appRouter.rootNavigatorKey.currentContext;
    if (context == null) {
      _firstStepCompletionSnackQueued = false;
      return;
    }
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger
      ?..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '${context.tr('Задача выполнена')}: ${context.tr(step.titleKey)}',
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    _appRouter.router.go('/settings/first-steps');
    if (allStepsCompleted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showFirstStepsCompletedDialog();
      });
    }
    _firstStepCompletionSnackQueued = false;
  }

  void _showFirstStepsCompletedDialog() {
    if (!mounted) return;
    final context = _appRouter.rootNavigatorKey.currentContext;
    if (context == null) return;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.verified_outlined),
        title: Text(dialogContext.tr('Быстрый старт пройден')),
        content: Text(dialogContext.tr('Приятного использования приложения.')),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(dialogContext.tr('Отлично')),
          ),
        ],
      ),
    );
  }
}

class _HeartbeatLoadingScreen extends StatefulWidget {
  const _HeartbeatLoadingScreen();

  @override
  State<_HeartbeatLoadingScreen> createState() =>
      _HeartbeatLoadingScreenState();
}

class _HeartbeatLoadingScreenState extends State<_HeartbeatLoadingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _beat(double t) {
    final first = math.exp(-math.pow((t - 0.18) / 0.07, 2).toDouble());
    final second = math.exp(-math.pow((t - 0.36) / 0.09, 2).toDouble()) * 0.75;
    return first + second;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final background = isDark ? Colors.black : theme.colorScheme.surface;
    final ring = isDark ? Colors.white : theme.colorScheme.primary;
    return Scaffold(
      backgroundColor: background,
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final beat = _beat(_controller.value);
            final scale = 1.0 + beat * 0.18;
            return Transform.scale(
              scale: scale,
              child: CustomPaint(
                size: const Size.square(92),
                painter: _HeartbeatRingPainter(
                  progress: _controller.value,
                  beat: beat,
                  color: ring,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _HeartbeatRingPainter extends CustomPainter {
  const _HeartbeatRingPainter({
    required this.progress,
    required this.beat,
    required this.color,
  });

  final double progress;
  final double beat;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - 8;
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4
      ..color = color.withValues(alpha: 0.16 + beat * 0.20);
    final pulse = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 5 + beat * 2
      ..shader = SweepGradient(
        colors: [
          color.withValues(alpha: 0.20),
          color.withValues(alpha: 0.95),
          color.withValues(alpha: 0.20),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawCircle(center, radius, base);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(progress * math.pi * 2);
    canvas.translate(-center.dx, -center.dy);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 1.35,
      false,
      pulse,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HeartbeatRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.beat != beat ||
        oldDelegate.color != color;
  }
}

class _LifecycleObserver extends WidgetsBindingObserver {
  _LifecycleObserver(this.appState, {required this.onState});
  final AppState appState;
  final void Function(AppLifecycleState) onState;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    onState(state);
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
        appState.onAppBackgrounded();
        break;
      case AppLifecycleState.resumed:
        appState.onAppResumed();
        // ignore: discarded_futures
        appState.flushBugReportsQueue();
        break;
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        break;
    }
  }
}
