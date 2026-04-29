import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'dart:convert';
import 'dart:io';

import 'models/archived_task_item.dart';
import 'models/task_item.dart';
import 'models/calendar_event.dart';
import 'models/finance_drafts.dart';
import 'models/habit_item.dart';
import 'models/notification_alert_style.dart';
import 'models/salary_split.dart';
import 'services/user_storage.dart';
import 'services/notifications_service.dart';
import 'services/app_lock_service.dart';
import 'services/analytics_service.dart';
import 'services/log_service.dart';
import 'services/bug_report_service.dart';
import 'services/android_secure_screen.dart';
import 'ui/screens/tasks/task_list_screen.dart';
import 'l10n/app_strings.dart';

class FirstStepDefinition {
  const FirstStepDefinition({
    required this.id,
    required this.titleKey,
    required this.route,
  });

  final String id;
  final String titleKey;
  final String route;
}

class AppState extends ChangeNotifier {
  AppState(
    this._storage, {
    NotificationsService? notifications,
    AnalyticsService? analytics,
    LogService? logs,
    BugReportService? bugReports,
  }) : _notifications = notifications,
       _appLock = AppLockService(_storage),
       _analytics = analytics ?? AnalyticsService(),
       _logs = logs ?? LogService(_storage),
       _bugReports = bugReports ?? BugReportService(_storage) {
    _notificationAlertStyle = NotificationAlertStyle.fromStorage(
      _storage.loadNotificationAlertStyleIndex(),
    );
    _themeMode = _storage.loadTheme();
    _locale = _storage.loadLanguageCode() == 'en'
        ? const Locale('en', 'US')
        : const Locale('ru', 'RU');
    _consentCrashReports = _storage.loadConsentCrashReportsEnabled();
    _consentAnalytics = _storage.loadConsentAnalyticsEnabled();
  }

  final UserStorage _storage;
  NotificationsService? _notifications;
  final AppLockService _appLock;
  final AnalyticsService _analytics;
  final LogService _logs;
  final BugReportService _bugReports;

  ThemeMode _themeMode = ThemeMode.light;
  bool _ready = false;
  Locale _locale = const Locale('ru', 'RU');

  List<TaskItem> _dailyTasks = const [];
  List<TaskItem> _longTasks = const [];
  List<String> _dailyTaskTemplates = const [];
  List<ArchivedTaskItem> _archivedTasks = const [];
  List<CalendarEvent> _calendarEvents = const [];
  List<HabitItem> _habits = const [];
  Set<String> _completedFirstStepIds = const {};
  String? _activeFirstStepId;
  FirstStepDefinition? _recentlyCompletedFirstStep;
  bool _firstStepsOfferHandled = false;
  bool _firstStepsCompletionNotified = false;
  bool _habitHomeHintShown = false;
  bool _pendingHabitHomeHint = false;
  NotificationAlertStyle _notificationAlertStyle =
      NotificationAlertStyle.vibrationOnly;
  SalarySplitDraft _salarySplitDraft = const SalarySplitDraft(
    salary: 0,
    percents: {},
    customAmounts: {},
    mode: SalarySplitMode.percent,
    manualAmounts: {},
  );
  List<SalarySplitSaved> _savedSalarySplits = const [];
  DepositCalculatorDraft _depositCalculatorDraft = DepositCalculatorDraft.empty;
  SavingsPlanDraft _savingsPlanDraft = SavingsPlanDraft.empty;

  AppLockSettings _lockSettings = const AppLockSettings(
    enabled: false,
    autoLockSeconds: 60,
    preventScreenshots: false,
    biometricEnabled: false,
  );

  bool _locked = false;
  bool _deviceAuthInProgress = false;
  /// Подавляет фоновую «досылку блокировки» пока экран блокировки ждёт задержку перед биометрией.
  bool _awaitingLockScreenBiometric = false;
  /// Инкрементируется при [unlock] и при новой немедленной блокировке из фона; отменяет устаревшие [Future.then].
  int _bgLockEpoch = 0;
  DateTime? _lastBackgroundAt;
  bool _showPrivacyOnboarding = false;
  bool _showFinancePrivacyIntro = false;
  bool _consentCrashReports = false;
  bool _consentAnalytics = false;
  bool _taskArchiveCleanupEnabled = false;
  int _taskArchiveCleanupDays = 10;
  String _analyticsDay = '';
  Map<String, int> _analyticsCounters = const {};
  bool _pendingCrashApologySnack = false;

  ThemeMode get themeMode => _themeMode;
  bool get ready => _ready;
  Locale get locale => _locale;
  AppLockSettings get lockSettings => _lockSettings;
  bool get locked => _locked;

  /// Вызывается с экрана блокировки: пока `true`, [onAppBackgrounded] не трогает блокировку
  /// (системный диалог биометрии даёт inactive до старта [authenticateWithDevice]).
  void setAwaitingLockScreenBiometric(bool v) {
    if (_awaitingLockScreenBiometric == v) return;
    _awaitingLockScreenBiometric = v;
  }

  bool get showPrivacyOnboarding => _showPrivacyOnboarding;
  bool get showFinancePrivacyIntro => _showFinancePrivacyIntro;
  bool get consentCrashReportsEnabled => _consentCrashReports;
  bool get consentAnalyticsEnabled => _consentAnalytics;
  List<LogEntry> get recentLogs => _logs.snapshot();
  List<ArchivedTaskItem> get archivedTasks => _archivedTasks;
  bool get taskArchiveCleanupEnabled => _taskArchiveCleanupEnabled;
  int get taskArchiveCleanupDays => _taskArchiveCleanupDays;
  NotificationAlertStyle get notificationAlertStyle => _notificationAlertStyle;

  Future<void> setNotificationAlertStyle(NotificationAlertStyle v) async {
    if (_notificationAlertStyle == v) return;
    _notificationAlertStyle = v;
    await _storage.saveNotificationAlertStyleIndex(v.storageValue);
    await _rescheduleAllCalendarNotifications();
    notifyListeners();
  }

  Future<void> _rescheduleAllCalendarNotifications() async {
    if (_notifications == null) return;
    final isEn = _locale.languageCode == 'en';
    for (final e in _calendarEvents) {
      await _notifications!.scheduleOrUpdateForCalendarEvent(
        e,
        isEn: isEn,
        alertStyle: _notificationAlertStyle,
      );
    }
  }

  Future<bool?> notificationsEnabled() {
    final notifications = _notifications;
    if (notifications == null) return Future.value(null);
    return notifications.notificationsEnabled();
  }

  Future<void> showTestNotification() async {
    await _notifications?.showTestNotification(
      isEn: _locale.languageCode == 'en',
      alertStyle: _notificationAlertStyle,
    );
    await markFirstStepComplete(firstStepNotifications);
  }

  List<TaskItem> tasks(TaskKind kind) {
    switch (kind) {
      case TaskKind.daily:
        return _dailyTasks;
      case TaskKind.long:
        return _longTasks;
    }
  }

  void setNotificationsService(NotificationsService? notifications) {
    _notifications = notifications;
  }

  bool get crashApologySnackPending => _pendingCrashApologySnack;

  void clearCrashApologySnackPending() {
    if (!_pendingCrashApologySnack) return;
    _pendingCrashApologySnack = false;
  }

  Future<void> ensureDailyTasksFresh() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final last = _storage.loadDailyTasksDate();
    final lastDay = last == null
        ? null
        : DateTime(last.year, last.month, last.day);
    if (lastDay == null || lastDay.isBefore(today)) {
      // New day: переносим незавершённые задачи на сегодня, выполненные архивируем.
      final archivedAtMs = today.millisecondsSinceEpoch;
      final repeatTemplates = {
        ..._dailyTaskTemplates,
        ..._dailyTasks
            .where((t) => t.repeatDaily && t.id.isNotEmpty)
            .map((t) => t.text.trim()),
      }.where((t) => t.isNotEmpty).toList(growable: false);
      final completed = _dailyTasks
          .where((t) => t.done && t.id.isNotEmpty)
          .map(
            (t) => ArchivedTaskItem.fromTask(
              task: t,
              kind: TaskKind.daily,
              archivedAtMs: archivedAtMs,
              reason: 'daily_completed',
            ),
          )
          .toList(growable: false);
      final carried = _dailyTasks
          .where((t) => !t.done && t.id.isNotEmpty)
          .toList(growable: true);
      for (final template in repeatTemplates) {
        final alreadyVisible = carried.any(
          (t) =>
              t.repeatDaily &&
              t.text.trim().toLowerCase() == template.trim().toLowerCase(),
        );
        if (alreadyVisible) continue;
        carried.insert(
          0,
          TaskItem(
            id: '$archivedAtMs-${template.hashCode}-repeat',
            text: template,
            done: false,
            createdAtMs: archivedAtMs,
            repeatDaily: true,
          ),
        );
      }
      _dailyTasks = carried.toList(growable: false);
      _dailyTaskTemplates = repeatTemplates;
      await _storage.saveDailyTaskTemplates(_dailyTaskTemplates);
      if (completed.isNotEmpty) {
        _archivedTasks = _mergeArchived(completed, _archivedTasks);
        await _storage.saveArchivedTasks(_archivedTasks);
      }
      await _storage.saveTasks(TaskKind.daily, _dailyTasks);
      await _storage.saveDailyTasksDate(today);
      await _cleanupArchiveIfNeeded(now: today);
      notifyListeners();
    }
  }

  SalarySplitDraft get salarySplitDraft => _salarySplitDraft;
  List<SalarySplitSaved> get savedSalarySplits => _savedSalarySplits;
  DepositCalculatorDraft get depositCalculatorDraft => _depositCalculatorDraft;
  SavingsPlanDraft get savingsPlanDraft => _savingsPlanDraft;
  List<CalendarEvent> get calendarEvents => _calendarEvents;
  List<HabitItem> get habits => _habits;
  List<HabitItem> get activeHabits => _habits
      .where((h) => !h.hiddenOnHome && h.daysCount(DateTime.now()) > 0)
      .toList(growable: false);
  List<HabitItem> get hiddenHomeHabits => _habits
      .where((h) => h.hiddenOnHome && h.daysCount(DateTime.now()) > 0)
      .toList(growable: false);
  bool get shouldShowHabitHomeHint => _pendingHabitHomeHint;

  static const firstStepDailyTask = 'daily_task';
  static const firstStepCalendarEvent = 'calendar_event';
  static const firstStepHabit = 'habit';
  static const firstStepFinance = 'finance';
  static const firstStepNotifications = 'notifications';
  static const firstStepPrivacy = 'privacy';

  static const firstStepDefinitions = <FirstStepDefinition>[
    FirstStepDefinition(
      id: firstStepDailyTask,
      titleKey: 'Создайте первую ежедневную задачу',
      route: '/tasks?kind=daily',
    ),
    FirstStepDefinition(
      id: firstStepCalendarEvent,
      titleKey: 'Добавьте событие в календарь',
      route: '/calendar',
    ),
    FirstStepDefinition(
      id: firstStepHabit,
      titleKey: 'Создайте привычку в календаре',
      route: '/calendar',
    ),
    FirstStepDefinition(
      id: firstStepFinance,
      titleKey: 'Настройте раздел финансов',
      route: '/finance',
    ),
    FirstStepDefinition(
      id: firstStepNotifications,
      titleKey: 'Проверьте уведомления',
      route: '/settings/notifications',
    ),
    FirstStepDefinition(
      id: firstStepPrivacy,
      titleKey: 'Включите PIN или биометрию',
      route: '/settings/privacy',
    ),
  ];

  Set<String> get completedFirstStepIds =>
      Set.unmodifiable(_completedFirstStepIds);

  List<FirstStepDefinition> get pendingFirstSteps => firstStepDefinitions
      .where((step) => !_completedFirstStepIds.contains(step.id))
      .toList(growable: false);

  bool get firstStepsCompleted => pendingFirstSteps.isEmpty;
  FirstStepDefinition? get recentlyCompletedFirstStep =>
      _recentlyCompletedFirstStep;

  bool get shouldOfferFirstSteps =>
      !_showPrivacyOnboarding &&
      !_firstStepsOfferHandled &&
      !firstStepsCompleted;

  Future<void> init() async {
    await _logs.ensureLoaded();
    _themeMode = _storage.loadTheme();
    _locale = _storage.loadLanguageCode() == 'en'
        ? const Locale('en', 'US')
        : const Locale('ru', 'RU');
    _consentCrashReports = _storage.loadConsentCrashReportsEnabled();
    _consentAnalytics = _storage.loadConsentAnalyticsEnabled();
    _firstStepsOfferHandled = _storage.loadFirstStepsOfferHandled();
    _completedFirstStepIds = _storage.loadCompletedFirstSteps();
    _firstStepsCompletionNotified = _storage.loadFirstStepsCompletionNotified();
    _habitHomeHintShown = _storage.loadHabitHomeHintShown();
    _analytics.setEnabled(_consentAnalytics);
    await _initAnalyticsCountersAndMaybeSendDaily();
    _lockSettings = _appLock.loadSettings();
    final rawAutoLock = _storage.loadPrivacyAutoLockSeconds();
    if (rawAutoLock != _lockSettings.autoLockSeconds) {
      await _appLock.saveSettings(_lockSettings);
    }
    // Lock requires PIN. If no PIN is set, keep app unlocked even if enabled.
    _locked = _lockSettings.enabled && await appLockHasPin();
    _dailyTasks = await _storage.loadTasks(TaskKind.daily);
    _dailyTaskTemplates = await _storage.loadDailyTaskTemplates();
    _longTasks = await _storage.loadTasks(TaskKind.long);
    _archivedTasks = await _storage.loadArchivedTasks();
    _taskArchiveCleanupEnabled = _storage.loadTaskArchiveCleanupEnabled();
    _taskArchiveCleanupDays = _storage.loadTaskArchiveCleanupDays();
    await _cleanupArchiveIfNeeded();
    _calendarEvents = await _storage.loadCalendarEvents();
    _habits = await _storage.loadHabits();
    await ensureDailyTasksFresh();
    await _maybeShowDailySummaryOnFirstOpen();
    // Flush queued support/bug reports while online.
    await flushSupportMessagesQueue();
    // Await bug reports so follow-up apology matches order.
    await flushBugReportsQueue();
    _salarySplitDraft = await _storage.loadSalarySplitDraft();
    _savedSalarySplits = await _storage.loadSavedSalarySplits();
    _depositCalculatorDraft = await _storage.loadDepositCalculatorDraft();
    _savingsPlanDraft = await _storage.loadSavingsPlanDraft();
    // Show onboarding only on mobile platforms.
    _showPrivacyOnboarding =
        (Platform.isAndroid || Platform.isIOS) &&
        !_storage.loadPrivacyOnboardingShown();
    _showFinancePrivacyIntro = !_storage.loadFinancePrivacyIntroShown();
    _ready = true;
    await _maybeDeliverCrashApologyAfterColdStart();
    await _rescheduleAllCalendarNotifications();
    // Best-effort anonymous app-open signal.
    // ignore: discarded_futures
    logAnalyticsEvent('app_open');
    notifyListeners();
  }

  static String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _initAnalyticsCountersAndMaybeSendDaily() async {
    final now = DateTime.now();
    final today = _ymd(now);
    final storedDay = _storage.loadAnalyticsCountersDate();
    final storedJson = _storage.loadAnalyticsCountersJson();

    Map<String, int> stored = {};
    if (storedJson != null && storedJson.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(storedJson);
        if (decoded is Map) {
          for (final e in decoded.entries) {
            final k = e.key.toString();
            final v = e.value;
            final n = v is num ? v.toInt() : int.tryParse(v?.toString() ?? '');
            if (n != null && n >= 0) stored[k] = n;
          }
        }
      } catch (_) {
        stored = {};
      }
    }

    // If we have counters for a previous day, send a daily summary once on first open.
    if (storedDay != null && storedDay.isNotEmpty && storedDay != today) {
      if (_consentAnalytics) {
        // ignore: discarded_futures
        _analytics.logEvent(
          'daily_summary',
          params: {'day': storedDay, 'counts': stored},
        );
      }
      stored = {};
    }

    _analyticsDay = today;
    _analyticsCounters = Map.unmodifiable(stored);
    await _storage.saveAnalyticsCountersDate(today);
    await _storage.saveAnalyticsCountersJson(jsonEncode(stored));
  }

  Future<void> setConsentCrashReportsEnabled(bool v) async {
    _consentCrashReports = v;
    await _storage.saveConsentCrashReportsEnabled(v);
    notifyListeners();
  }

  Future<void> setConsentAnalyticsEnabled(bool v) async {
    _consentAnalytics = v;
    _analytics.setEnabled(v);
    await _storage.saveConsentAnalyticsEnabled(v);
    notifyListeners();
  }

  Future<void> logAnalyticsEvent(
    String name, {
    Map<String, Object?> params = const {},
  }) async {
    // Ensure day rollover is handled even if init() was long ago.
    final today = _ymd(DateTime.now());
    if (_analyticsDay.isEmpty) {
      _analyticsDay = today;
    }
    if (_analyticsDay != today) {
      final prevDay = _analyticsDay;
      final prev = _analyticsCounters;
      if (_consentAnalytics) {
        // ignore: discarded_futures
        _analytics.logEvent(
          'daily_summary',
          params: {'day': prevDay, 'counts': prev},
        );
      }
      _analyticsDay = today;
      _analyticsCounters = const {};
      await _storage.saveAnalyticsCountersDate(today);
      await _storage.saveAnalyticsCountersJson(jsonEncode({}));
    }

    final next = <String, int>{..._analyticsCounters};
    next[name] = (next[name] ?? 0) + 1;
    _analyticsCounters = Map.unmodifiable(next);
    // Best-effort persist (SharedPreferences).
    // ignore: discarded_futures
    await _storage.saveAnalyticsCountersJson(jsonEncode(next));

    await _analytics.logEvent(name, params: params);
  }

  void recordError(Object error, StackTrace stack, {String? context}) {
    final ctx = (context == null || context.trim().isEmpty)
        ? ''
        : ' [$context]';
    _logs.error('$error$ctx', stack: stack.toString());
    if (!_storage.loadConsentCrashReportsEnabled()) return;
    // ignore: discarded_futures
    _enqueueAutoCrashReport(error, stack, context);
  }

  static const _autoCrashThrottleMs = 120000;

  Future<void> _enqueueAutoCrashReport(
    Object error,
    StackTrace stack,
    String? context,
  ) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final last = _storage.loadAutoCrashReportLastEnqueueMs();
    if (last > 0 && now - last < _autoCrashThrottleMs) return;
    await _storage.saveAutoCrashReportLastEnqueueMs(now);
    final ctxLine = (context == null || context.trim().isEmpty)
        ? 'none'
        : context.trim();
    final userBlock =
        'AUTO_CRASH_REPORT_v1\n'
        'context: $ctxLine\n'
        '$error\n\n'
        'Stack trace:\n'
        '$stack';
    final text = buildBugReport(userMessage: userBlock);
    await _bugReports.enqueue(text);
    await _storage.saveCrashApologyPending(true);
  }

  Future<void> _maybeDeliverCrashApologyAfterColdStart() async {
    if (!_storage.loadCrashApologyPending()) return;
    await _storage.saveCrashApologyPending(false);
    if (!_consentCrashReports) return;
    final isEn = _locale.languageCode == 'en';
    final t = AppStrings(isEn);
    try {
      if (_notifications != null) {
        await _notifications!.showCrashRecoveryApology(
          title: t('Произошла ошибка'),
          body: t(
            'Мы получили технический отчёт о недавнем сбое. Если не было сети, отчёт будет отправлен при следующем подключении. Приносим извинения за неудобства — мы учтём сбой и продолжим улучшать todoLife.',
          ),
          alertStyle: _notificationAlertStyle,
        );
      } else {
        _pendingCrashApologySnack = true;
      }
    } catch (_) {
      _pendingCrashApologySnack = true;
    }
  }

  void recordInfo(String message) {
    _logs.info(message);
  }

  /// Sends bug report to configured endpoint.
  /// If sending fails, saves it to an offline queue.
  Future<bool> sendBugReport(String reportText) async {
    final result = await sendBugReportDetailed(reportText);
    return result.sent;
  }

  Future<BugReportSendResult> sendBugReportDetailed(String reportText) async {
    final result = await _bugReports.sendNowDetailed(reportText);
    if (result.sent) return result;
    if (result.shouldQueue) {
      await _bugReports.enqueue(reportText);
    }
    return result;
  }

  Future<BugReportSendResult> sendSupportMessageDetailed(
    SupportMessage support,
  ) async {
    final result = await _bugReports.sendSupportNowDetailed(support);
    if (result.sent) return result;
    if (result.shouldQueue) {
      await _bugReports.enqueueSupportMessage(support);
    }
    return result;
  }

  /// Attempts to send all queued bug reports.
  Future<int> flushBugReportsQueue() => _bugReports.flush();

  Future<int> flushSupportMessagesQueue() => _bugReports.flushSupport();

  String buildBugReport({String? userMessage}) {
    final buf = StringBuffer();
    buf.writeln('todoLife bug report');
    buf.writeln('ts: ${DateTime.now().toIso8601String()}');
    buf.writeln('platform: ${Platform.operatingSystem}');
    buf.writeln('locale: ${_locale.languageCode}');
    buf.writeln('analytics_enabled: $_consentAnalytics');
    buf.writeln('crash_reports_enabled: $_consentCrashReports');
    buf.writeln('lock_enabled: ${_lockSettings.enabled}');
    buf.writeln('autolock_seconds: ${_lockSettings.autoLockSeconds}');
    buf.writeln('prevent_screenshots: ${_lockSettings.preventScreenshots}');
    buf.writeln('biometric_enabled: ${_lockSettings.biometricEnabled}');
    if (userMessage != null && userMessage.trim().isNotEmpty) {
      buf.writeln('');
      buf.writeln('user_message:');
      buf.writeln(userMessage.trim());
    }
    buf.writeln('');
    buf.writeln('recent_logs:');
    for (final e in _logs.snapshot()) {
      buf.writeln('[${e.tsIso}] ${e.level.name}: ${e.message}');
      if (e.stack != null && e.stack!.trim().isNotEmpty) {
        buf.writeln(e.stack);
      }
    }
    return buf.toString();
  }

  Future<void> dismissPrivacyOnboarding() async {
    _showPrivacyOnboarding = false;
    await _storage.savePrivacyOnboardingShown(true);
    notifyListeners();
  }

  Future<void> dismissFinancePrivacyIntro() async {
    _showFinancePrivacyIntro = false;
    await _storage.saveFinancePrivacyIntroShown(true);
    await markFirstStepComplete(firstStepFinance);
    notifyListeners();
  }

  Future<void> acceptFirstStepsOffer() async {
    _firstStepsOfferHandled = true;
    await _storage.saveFirstStepsOfferHandled(true);
    notifyListeners();
  }

  Future<void> dismissFirstStepsOffer() async {
    _firstStepsOfferHandled = true;
    await _storage.saveFirstStepsOfferHandled(true);
    notifyListeners();
  }

  void startFirstStepTraining(String id) {
    if (!pendingFirstSteps.any((step) => step.id == id)) return;
    _activeFirstStepId = id;
  }

  void clearRecentlyCompletedFirstStep() {
    if (_recentlyCompletedFirstStep == null) return;
    _recentlyCompletedFirstStep = null;
    notifyListeners();
  }

  Future<void> dismissHabitHomeHint() async {
    _pendingHabitHomeHint = false;
    _habitHomeHintShown = true;
    await _storage.saveHabitHomeHintShown(true);
    notifyListeners();
  }

  Future<void> resetFirstStepsTraining() async {
    _firstStepsOfferHandled = false;
    _completedFirstStepIds = <String>{};
    _activeFirstStepId = null;
    _recentlyCompletedFirstStep = null;
    _firstStepsCompletionNotified = false;
    await _storage.saveFirstStepsOfferHandled(false);
    await _storage.saveCompletedFirstSteps(_completedFirstStepIds);
    await _storage.saveFirstStepsCompletionNotified(false);
    notifyListeners();
  }

  Future<void> markFirstStepComplete(String id) async {
    FirstStepDefinition? definition;
    for (final step in firstStepDefinitions) {
      if (step.id == id) {
        definition = step;
        break;
      }
    }
    if (definition == null) return;
    if (_completedFirstStepIds.contains(id)) return;
    _completedFirstStepIds = {..._completedFirstStepIds, id};
    if (_activeFirstStepId == id) {
      _recentlyCompletedFirstStep = definition;
      _activeFirstStepId = null;
    }
    await _storage.saveCompletedFirstSteps(_completedFirstStepIds);
    await _maybeNotifyFirstStepsCompleted();
    notifyListeners();
  }

  Future<void> _maybeNotifyFirstStepsCompleted() async {
    if (_firstStepsCompletionNotified || !firstStepsCompleted) return;
    _firstStepsCompletionNotified = true;
    await _storage.saveFirstStepsCompletionNotified(true);
    await _notifications?.showFirstStepsCompleted(
      isEn: _locale.languageCode == 'en',
      alertStyle: _notificationAlertStyle,
    );
  }

  Future<void> setLanguageCode(String code) async {
    await _storage.saveLanguageCode(code);
    _locale = code == 'en'
        ? const Locale('en', 'US')
        : const Locale('ru', 'RU');
    notifyListeners();
  }

  Future<void> setTaskArchiveCleanupEnabled(bool v) async {
    _taskArchiveCleanupEnabled = v;
    await _storage.saveTaskArchiveCleanupEnabled(v);
    if (v) {
      await _cleanupArchiveIfNeeded();
    }
    notifyListeners();
  }

  Future<void> setTaskArchiveCleanupDays(int days) async {
    final normalized = days == 20 || days == 30 ? days : 10;
    _taskArchiveCleanupDays = normalized;
    await _storage.saveTaskArchiveCleanupDays(normalized);
    if (_taskArchiveCleanupEnabled) {
      await _cleanupArchiveIfNeeded();
    }
    notifyListeners();
  }

  Future<void> updateLockSettings(AppLockSettings s) async {
    final wasEnabled = _lockSettings.enabled;
    _lockSettings = s;
    await _appLock.saveSettings(s);
    // If disabled, also unlock.
    if (!s.enabled) {
      _bgLockEpoch++;
      _locked = false;
      _lastBackgroundAt = null;
    } else if (!wasEnabled && s.enabled) {
      // Newly enabled: lock only if PIN exists.
      _locked = await appLockHasPin();
      _lastBackgroundAt = null;
    }
    if (s.enabled || s.biometricEnabled) {
      await markFirstStepComplete(firstStepPrivacy);
    }
    notifyListeners();
  }

  Future<bool> appLockHasPin() => _appLock.hasPin();
  Future<void> setAppPin(String pin) async {
    await _appLock.setPin(pin);
    await markFirstStepComplete(firstStepPrivacy);
  }

  Future<void> clearAppPin() => _appLock.clearPin();
  Future<bool> verifyAppPin(String pin) => _appLock.verifyPin(pin);
  Future<bool> authenticateWithDevice({bool biometricOnly = false}) async {
    // FLAG_SECURE (screenshot block) breaks BiometricPrompt on some Android devices.
    final releaseSecureForAuth = !kIsWeb &&
        Platform.isAndroid &&
        _lockSettings.preventScreenshots;
    if (releaseSecureForAuth) {
      await AndroidSecureScreen.setSecure(false);
    }
    _deviceAuthInProgress = true;
    try {
      return await _appLock.tryAuthenticateWithDevice(
        biometricOnly: biometricOnly,
        onError: (e, st) => recordError(e, st, context: 'device_auth'),
      );
    } finally {
      _deviceAuthInProgress = false;
      if (releaseSecureForAuth) {
        await AndroidSecureScreen.setSecure(true);
      }
    }
  }

  Future<bool> deviceAuthAvailable() => _appLock.deviceAuthAvailable();

  void onAppBackgrounded() {
    if (_deviceAuthInProgress || _awaitingLockScreenBiometric) return;
    if (!_lockSettings.enabled) return;
    _lastBackgroundAt = DateTime.now();
    if (_lockSettings.autoLockSeconds == 0) {
      // Only lock if PIN exists.
      // If user enabled lock without setting PIN, do not brick the app.
      // (They can set PIN later in settings.)
      final epoch = ++_bgLockEpoch;
      // ignore: discarded_futures
      appLockHasPin().then((hasPin) {
        if (epoch != _bgLockEpoch) return;
        if (!_lockSettings.enabled) return;
        if (!hasPin) return;
        _locked = true;
        notifyListeners();
      });
    }
  }

  void onAppResumed() {
    if (_deviceAuthInProgress || _awaitingLockScreenBiometric) return;
    if (!_lockSettings.enabled) return;
    final bg = _lastBackgroundAt;
    // Cold-start locking is handled in init() and when enabling the feature.
    // If we don't have a background timestamp, do not force-lock here
    // (prevents immediately re-locking right after successful unlock).
    if (bg == null) return;
    final elapsed = DateTime.now().difference(bg).inSeconds;
    if (elapsed >= _lockSettings.autoLockSeconds) {
      _locked = true;
      notifyListeners();
    }
  }

  void unlock() {
    _bgLockEpoch++;
    _locked = false;
    _lastBackgroundAt = null;
    notifyListeners();
  }

  Future<void> _maybeShowDailySummaryOnFirstOpen() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final lastShown = _storage.loadDailySummaryShownDate();
    final lastShownDay = lastShown == null
        ? null
        : DateTime(lastShown.year, lastShown.month, lastShown.day);

    if (lastShownDay != null && !lastShownDay.isBefore(today)) return;

    // Mark as shown for today (even if there are no tasks), so it happens once per day.
    await _storage.saveDailySummaryShownDate(today);
    await _notifications?.showDailyTasksSummary(
      day: today,
      tasks: _dailyTasks,
      isEn: _locale.languageCode == 'en',
      alertStyle: _notificationAlertStyle,
    );
  }

  Future<void> setTheme(ThemeMode mode) async {
    _themeMode = mode;
    await _storage.saveTheme(mode);
    notifyListeners();
  }

  Future<void> toggleTaskDone(TaskKind kind, String id, bool done) async {
    final existing = tasks(kind).where((t) => t.id == id).toList();
    if (kind == TaskKind.daily && existing.isNotEmpty && existing.first.done) {
      return;
    }
    final updated = tasks(kind)
        .map((t) => t.id == id ? t.copyWith(done: done) : t)
        .toList(growable: false);
    await _setTasks(kind, updated);
  }

  Future<void> archiveTask(
    TaskKind kind,
    String id, {
    String reason = 'manual',
  }) async {
    final list = tasks(kind);
    final task = list.where((t) => t.id == id).toList();
    if (task.isEmpty) return;
    final archived = ArchivedTaskItem.fromTask(
      task: task.first,
      kind: kind,
      archivedAtMs: DateTime.now().millisecondsSinceEpoch,
      reason: reason,
    );
    _archivedTasks = _mergeArchived([archived], _archivedTasks);
    await _storage.saveArchivedTasks(_archivedTasks);
    if (kind == TaskKind.long) {
      await _deleteCalendarEventsForTask(id);
    }
    await _setTasks(
      kind,
      list.where((t) => t.id != id).toList(growable: false),
    );
    await _cleanupArchiveIfNeeded();
  }

  Future<void> skipDailyTaskToday(String id) async {
    await archiveTask(TaskKind.daily, id, reason: 'daily_skipped');
  }

  Future<void> deleteArchivedTask(String id) async {
    _archivedTasks = _archivedTasks
        .where((t) => t.id != id)
        .toList(growable: false);
    await _storage.saveArchivedTasks(_archivedTasks);
    notifyListeners();
  }

  Future<List<ArchivedTaskItem>> archiveOverdueLongTasks() async {
    final today = DateTime.now();
    final todayDay = DateTime(today.year, today.month, today.day);
    final overdue = <TaskItem>[];
    for (final task in _longTasks) {
      final key = task.deadlineDateKey;
      if (key == null || key.trim().isEmpty) continue;
      final deadline = DateTime.tryParse(key);
      if (deadline == null) continue;
      final deadlineDay = DateTime(deadline.year, deadline.month, deadline.day);
      if (todayDay.isAfter(deadlineDay)) {
        overdue.add(task);
      }
    }
    if (overdue.isEmpty) return const [];

    final archivedAtMs = DateTime.now().millisecondsSinceEpoch;
    final archived = overdue
        .map(
          (task) => ArchivedTaskItem.fromTask(
            task: task,
            kind: TaskKind.long,
            archivedAtMs: archivedAtMs,
            reason: 'long_overdue',
          ),
        )
        .toList(growable: false);
    final overdueIds = overdue.map((t) => t.id).toSet();
    for (final id in overdueIds) {
      await _deleteCalendarEventsForTask(id);
    }
    _longTasks = _longTasks
        .where((task) => !overdueIds.contains(task.id))
        .toList(growable: false);
    _archivedTasks = _mergeArchived(archived, _archivedTasks);
    await _storage.saveTasks(TaskKind.long, _longTasks);
    await _storage.saveArchivedTasks(_archivedTasks);
    await _cleanupArchiveIfNeeded();
    notifyListeners();
    return archived;
  }

  Future<void> deleteTask(TaskKind kind, String id) async {
    if (kind == TaskKind.long) {
      await _deleteCalendarEventsForTask(id);
    }
    final updated = tasks(
      kind,
    ).where((t) => t.id != id).toList(growable: false);
    await _setTasks(kind, updated);
  }

  Future<void> clearTasks(TaskKind kind) async {
    final ids = tasks(kind).map((t) => t.id).toList(growable: false);
    for (final id in ids) {
      await archiveTask(kind, id, reason: 'manual_clear');
    }
  }

  Future<void> upsertTask(
    TaskKind kind, {
    String? id,
    required String text,
    String? deadlineDateKey,
    bool repeatDaily = false,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final normalized = text.trim();
    if (normalized.isEmpty) return;

    final list = tasks(kind);
    final existingIndex = id == null ? -1 : list.indexWhere((t) => t.id == id);
    final updated = [...list];

    TaskItem? nextTask;
    if (existingIndex >= 0) {
      nextTask = updated[existingIndex].copyWith(
        text: normalized,
        deadlineDateKey: deadlineDateKey,
        repeatDaily: kind == TaskKind.daily ? repeatDaily : false,
      );
      updated[existingIndex] = nextTask;
    } else {
      final newId = '$now-${normalized.hashCode}';
      nextTask = TaskItem(
        id: newId,
        text: normalized,
        done: false,
        createdAtMs: now,
        deadlineDateKey: deadlineDateKey,
        repeatDaily: kind == TaskKind.daily ? repeatDaily : false,
      );
      updated.insert(0, nextTask);
    }

    await _setTasks(kind, updated);
    if (kind == TaskKind.daily) {
      final now = DateTime.now();
      await _storage.saveDailyTasksDate(DateTime(now.year, now.month, now.day));
      await markFirstStepComplete(firstStepDailyTask);
      await _syncDailyTaskTemplate(
        oldText: existingIndex >= 0 ? list[existingIndex].text : null,
        newText: normalized,
        repeatDaily: repeatDaily,
      );
    }

    if (kind == TaskKind.long) {
      await _syncLongTaskToCalendar(nextTask);
    }
  }

  Future<void> _syncDailyTaskTemplate({
    required String? oldText,
    required String newText,
    required bool repeatDaily,
  }) async {
    final templates = _dailyTaskTemplates.toSet();
    final old = oldText?.trim();
    if (old != null && old.isNotEmpty && old != newText) {
      templates.remove(old);
    }
    if (repeatDaily) {
      templates.add(newText);
    } else {
      templates.remove(newText);
    }
    _dailyTaskTemplates = templates.toList(growable: false);
    await _storage.saveDailyTaskTemplates(_dailyTaskTemplates);
  }

  Future<void> _syncLongTaskToCalendar(TaskItem task) async {
    // If no deadline, remove bound events.
    if (task.deadlineDateKey == null || task.deadlineDateKey!.trim().isEmpty) {
      await _deleteCalendarEventsForTask(task.id);
      return;
    }

    final eventId = 'task:${task.id}';
    final now = DateTime.now().millisecondsSinceEpoch;
    final event = CalendarEvent(
      id: eventId,
      title: task.text,
      dateKey: task.deadlineDateKey!,
      note: _locale.languageCode == 'en'
          ? 'Long-term task deadline'
          : 'Дедлайн долгосрочной задачи',
      sourceType: 'task',
      sourceId: task.id,
      createdAtMs: now,
    );
    await upsertCalendarEvent(event);
  }

  Future<void> _deleteCalendarEventsForTask(String taskId) async {
    final eventId = 'task:$taskId';
    await deleteCalendarEvent(eventId);
  }

  TaskItem? findTask(TaskKind kind, String id) {
    for (final t in tasks(kind)) {
      if (t.id == id) return t;
    }
    return null;
  }

  Future<void> _setTasks(TaskKind kind, List<TaskItem> v) async {
    switch (kind) {
      case TaskKind.daily:
        _dailyTasks = v;
      case TaskKind.long:
        _longTasks = v;
    }
    await _storage.saveTasks(kind, v);
    if (kind == TaskKind.daily) {
      final now = DateTime.now();
      await _storage.saveDailyTasksDate(DateTime(now.year, now.month, now.day));
    }
    notifyListeners();
  }

  Future<void> updateSalarySplitDraft(SalarySplitDraft draft) async {
    _salarySplitDraft = draft;
    await _storage.saveSalarySplitDraft(draft);
    notifyListeners();
  }

  Future<void> saveCurrentSalarySplit() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final record = SalarySplitSaved(savedAtMs: now, draft: _salarySplitDraft);
    _savedSalarySplits = [record, ..._savedSalarySplits];
    await _storage.saveSavedSalarySplits(_savedSalarySplits);
    notifyListeners();
  }

  Future<void> setSalary(double salary) async {
    _salarySplitDraft = SalarySplitDraft(
      salary: salary,
      percents: _salarySplitDraft.percents,
      customAmounts: _salarySplitDraft.customAmounts,
      mode: _salarySplitDraft.mode,
      manualAmounts: _salarySplitDraft.manualAmounts,
    );
    await _storage.saveSalarySplitDraft(_salarySplitDraft);
    notifyListeners();
  }

  Future<void> resetSalarySplitAllocations() async {
    _salarySplitDraft = SalarySplitDraft(
      salary: _salarySplitDraft.salary,
      percents: const {},
      customAmounts: const {},
      mode: SalarySplitMode.percent,
      manualAmounts: const {},
    );
    await _storage.saveSalarySplitDraft(_salarySplitDraft);
    notifyListeners();
  }

  Future<void> setSalarySplitMode(SalarySplitMode mode) async {
    if (_salarySplitDraft.mode == mode) return;
    _salarySplitDraft = SalarySplitDraft(
      salary: _salarySplitDraft.salary,
      percents: _salarySplitDraft.percents,
      customAmounts: _salarySplitDraft.customAmounts,
      mode: mode,
      manualAmounts: _salarySplitDraft.manualAmounts,
    );
    await _storage.saveSalarySplitDraft(_salarySplitDraft);
    notifyListeners();
  }

  Future<void> setSalaryPercent(String category, int percent) async {
    final next = Map<String, int>.from(_salarySplitDraft.percents);
    if (percent <= 0) {
      next.remove(category);
    } else {
      next[category] = percent;
    }
    _salarySplitDraft = SalarySplitDraft(
      salary: _salarySplitDraft.salary,
      percents: next,
      customAmounts: _salarySplitDraft.customAmounts,
      mode: _salarySplitDraft.mode,
      manualAmounts: _salarySplitDraft.manualAmounts,
    );
    await _storage.saveSalarySplitDraft(_salarySplitDraft);
    notifyListeners();
  }

  Future<void> setSalaryAmount(String category, double amount) async {
    final next = Map<String, double>.from(_salarySplitDraft.manualAmounts);
    if (amount <= 0) {
      next.remove(category);
    } else {
      next[category] = amount;
    }
    _salarySplitDraft = SalarySplitDraft(
      salary: _salarySplitDraft.salary,
      percents: _salarySplitDraft.percents,
      customAmounts: _salarySplitDraft.customAmounts,
      mode: _salarySplitDraft.mode,
      manualAmounts: next,
    );
    await _storage.saveSalarySplitDraft(_salarySplitDraft);
    notifyListeners();
  }

  Future<void> addCustomSalaryCategory(String name, double amount) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final next = Map<String, double>.from(_salarySplitDraft.customAmounts);
    next[trimmed] = amount;
    _salarySplitDraft = SalarySplitDraft(
      salary: _salarySplitDraft.salary,
      percents: _salarySplitDraft.percents,
      customAmounts: next,
      mode: _salarySplitDraft.mode,
      manualAmounts: _salarySplitDraft.manualAmounts,
    );
    await _storage.saveSalarySplitDraft(_salarySplitDraft);
    notifyListeners();
  }

  Future<void> deleteCustomSalaryCategory(String name) async {
    final next = Map<String, double>.from(_salarySplitDraft.customAmounts);
    next.remove(name);
    _salarySplitDraft = SalarySplitDraft(
      salary: _salarySplitDraft.salary,
      percents: _salarySplitDraft.percents,
      customAmounts: next,
      mode: _salarySplitDraft.mode,
      manualAmounts: _salarySplitDraft.manualAmounts,
    );
    await _storage.saveSalarySplitDraft(_salarySplitDraft);
    notifyListeners();
  }

  Future<void> deleteSavedSalarySplit(int savedAtMs) async {
    _savedSalarySplits = _savedSalarySplits
        .where((e) => e.savedAtMs != savedAtMs)
        .toList(growable: false);
    await _storage.saveSavedSalarySplits(_savedSalarySplits);
    notifyListeners();
  }

  Future<void> updateDepositCalculatorDraft(
    DepositCalculatorDraft draft,
  ) async {
    _depositCalculatorDraft = draft;
    await _storage.saveDepositCalculatorDraft(draft);
    notifyListeners();
  }

  Future<void> updateSavingsPlanDraft(SavingsPlanDraft draft) async {
    _savingsPlanDraft = draft;
    await _storage.saveSavingsPlanDraft(draft);
    notifyListeners();
  }

  String exportUserDataJson() {
    // NOTE: should not be sent anywhere automatically. It's for user-controlled export.
    final map = <String, Object?>{
      'version': 1,
      'exportedAtMs': DateTime.now().millisecondsSinceEpoch,
      'dailyTasks': _dailyTasks.map((t) => t.toJson()).toList(),
      'dailyTaskTemplates': _dailyTaskTemplates,
      'longTasks': _longTasks.map((t) => t.toJson()).toList(),
      'archivedTasks': _archivedTasks.map((t) => t.toJson()).toList(),
      'taskArchiveCleanupEnabled': _taskArchiveCleanupEnabled,
      'taskArchiveCleanupDays': _taskArchiveCleanupDays,
      'calendarEvents': _calendarEvents.map((e) => e.toJson()).toList(),
      'habits': _habits.map((h) => h.toJson()).toList(),
      'salarySplitDraft': _salarySplitDraft.toJson(),
      'savedSalarySplits': _savedSalarySplits.map((s) => s.toJson()).toList(),
      'depositCalculatorDraft': _depositCalculatorDraft.toJson(),
      'savingsPlanDraft': _savingsPlanDraft.toJson(),
    };
    return const JsonEncoder.withIndent('  ').convert(map);
  }

  Future<void> wipeAllUserData() async {
    await _storage.wipeAllUserData();
    _dailyTasks = const [];
    _dailyTaskTemplates = const [];
    _longTasks = const [];
    _archivedTasks = const [];
    _calendarEvents = const [];
    _habits = const [];
    _salarySplitDraft = const SalarySplitDraft(
      salary: 0,
      percents: {},
      customAmounts: {},
      mode: SalarySplitMode.percent,
      manualAmounts: {},
    );
    _savedSalarySplits = const [];
    _depositCalculatorDraft = DepositCalculatorDraft.empty;
    _savingsPlanDraft = SavingsPlanDraft.empty;
    _ready = true;
    notifyListeners();
  }

  List<CalendarEvent> eventsForDateKey(String dateKey) {
    return _calendarEvents
        .where((e) => e.dateKey == dateKey)
        .toList(growable: false);
  }

  bool hasEventsForDateKey(String dateKey) {
    for (final e in _calendarEvents) {
      if (e.dateKey == dateKey) return true;
    }
    return false;
  }

  Future<void> upsertCalendarEvent(CalendarEvent event) async {
    final idx = _calendarEvents.indexWhere((e) => e.id == event.id);
    final next = [..._calendarEvents];
    if (idx >= 0) {
      next[idx] = event;
    } else {
      next.insert(0, event);
    }
    _calendarEvents = next;
    await _storage.saveCalendarEvents(_calendarEvents);
    // Android notification: only if startTime exists.
    await _notifications?.scheduleOrUpdateForCalendarEvent(
      event,
      isEn: _locale.languageCode == 'en',
      alertStyle: _notificationAlertStyle,
    );
    if (event.sourceType != 'task') {
      await markFirstStepComplete(firstStepCalendarEvent);
    }
    notifyListeners();
  }

  Future<void> deleteCalendarEvent(String id) async {
    final next = _calendarEvents
        .where((e) => e.id != id)
        .toList(growable: false);
    _calendarEvents = next;
    await _storage.saveCalendarEvents(_calendarEvents);
    await _notifications?.cancelForEventId(id);
    notifyListeners();
  }

  Future<void> upsertHabit(HabitItem habit) async {
    final idx = _habits.indexWhere((h) => h.id == habit.id);
    final next = [..._habits];
    final isNew = idx < 0;
    final shouldShowHomeHint = isNew && _habits.isEmpty && !_habitHomeHintShown;
    if (isNew) {
      next.insert(0, habit);
    } else {
      next[idx] = habit;
    }
    _habits = next;
    await _storage.saveHabits(_habits);
    if (isNew) {
      if (shouldShowHomeHint) {
        _pendingHabitHomeHint = true;
      }
      await _notifications?.showHabitCreatedEncouragement(
        habit,
        isEn: _locale.languageCode == 'en',
        alertStyle: _notificationAlertStyle,
      );
      await markFirstStepComplete(firstStepHabit);
    }
    notifyListeners();
  }

  Future<void> deleteHabit(String id) async {
    _habits = _habits.where((h) => h.id != id).toList(growable: false);
    await _storage.saveHabits(_habits);
    notifyListeners();
  }

  Future<void> setHabitHiddenOnHome(String id, bool hidden) async {
    _habits = _habits
        .map((h) => h.id == id ? h.copyWith(hiddenOnHome: hidden) : h)
        .toList(growable: false);
    await _storage.saveHabits(_habits);
    notifyListeners();
  }

  Future<void> showHiddenHabitsOnHome() async {
    _habits = _habits
        .map((h) => h.hiddenOnHome ? h.copyWith(hiddenOnHome: false) : h)
        .toList(growable: false);
    await _storage.saveHabits(_habits);
    notifyListeners();
  }

  Future<void> clearHabits() async {
    _habits = const [];
    await _storage.saveHabits(_habits);
    notifyListeners();
  }

  List<ArchivedTaskItem> _mergeArchived(
    List<ArchivedTaskItem> incoming,
    List<ArchivedTaskItem> existing,
  ) {
    final incomingKeys = incoming
        .map((t) => '${t.kind.routeSegment}:${t.id}')
        .toSet();
    final retained = existing
        .where((t) => !incomingKeys.contains('${t.kind.routeSegment}:${t.id}'))
        .toList(growable: false);
    return [...incoming, ...retained];
  }

  Future<void> _cleanupArchiveIfNeeded({DateTime? now}) async {
    if (!_taskArchiveCleanupEnabled) return;
    final current = now ?? DateTime.now();
    final cutoff = DateTime(
      current.year,
      current.month,
      current.day,
    ).subtract(Duration(days: _taskArchiveCleanupDays));
    final cutoffMs = cutoff.millisecondsSinceEpoch;
    final next = _archivedTasks
        .where((t) => t.archivedAtMs >= cutoffMs)
        .toList(growable: false);
    if (next.length == _archivedTasks.length) return;
    _archivedTasks = next;
    await _storage.saveArchivedTasks(_archivedTasks);
  }
}
