import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dart:convert';

import '../models/archived_task_item.dart';
import '../models/task_item.dart';
import '../models/calendar_event.dart';
import '../models/finance_drafts.dart';
import '../models/habit_item.dart';
import '../models/salary_split.dart';
import '../ui/screens/tasks/task_list_screen.dart';
import 'secure_kv_storage.dart';

class UserStorage {
  UserStorage._(this._p, this._secure);

  final SharedPreferences _p;
  final SecureKvStorage? _secure;

  static const _kTheme = 'app_theme_mode';
  static const _kLanguage = 'app_language_v1'; // 'ru' | 'en'
  static const _kPrivacyOnboardingShown = 'privacy_onboarding_shown_v1';
  static const _kFinancePrivacyIntroShown = 'finance_privacy_intro_shown_v1';
  static const _kFirstStepsOfferHandled = 'first_steps_offer_handled_v1';
  static const _kFirstStepsCompletedJson = 'first_steps_completed_json_v1';
  static const _kFirstStepsCompletionNotified =
      'first_steps_completion_notified_v1';
  static const _kHabitHomeHintShown = 'habit_home_hint_shown_v1';
  static const _kNotificationAlertStyle = 'notification_alert_style_v1';
  static const _kTasksDaily = 'tasks_daily_v1';
  static const _kTasksLong = 'tasks_long_v1';
  static const _kTasksArchive = 'tasks_archive_v1';
  static const _kDailyTaskTemplates = 'daily_task_templates_v1';
  static const _kTasksDailyDate = 'tasks_daily_date_v1';
  static const _kTaskArchiveCleanupEnabled = 'task_archive_cleanup_enabled_v1';
  static const _kTaskArchiveCleanupDays = 'task_archive_cleanup_days_v1';
  static const _kDailySummaryShownDate = 'daily_summary_shown_date_v1';
  static const _kSalarySplitLastV3 = 'salary_split_last_v3';
  static const _kSalarySplitSavedV3 = 'salary_split_saved_v3';
  static const _kSalarySplitLast = 'salary_split_last_v4';
  static const _kSalarySplitSaved = 'salary_split_saved_v4';
  static const _kDepositCalculatorDraft = 'deposit_calculator_draft_v1';
  static const _kSavingsPlanDraft = 'savings_plan_draft_v1';
  static const _kCalendarEvents = 'calendar_events_v1';
  static const _kHabits = 'habits_v1';

  // Privacy / app lock settings (not sensitive)
  static const _kPrivacyLockEnabled = 'privacy_lock_enabled_v1';
  static const _kPrivacyAutoLockSeconds = 'privacy_autolock_seconds_v1';
  static const _kPrivacyPreventScreenshots = 'privacy_prevent_screenshots_v1';
  static const _kPrivacyBiometricEnabled = 'privacy_biometric_enabled_v1';
  static const _kConsentCrashReportsEnabled =
      'consent_crash_reports_enabled_v1';
  static const _kConsentAnalyticsEnabled = 'consent_analytics_enabled_v1';
  static const _kAnalyticsCountersDate = 'analytics_counters_date_v1';
  static const _kAnalyticsCountersJson = 'analytics_counters_json_v1';
  static const _kBugLogJson = 'bug_log_json_v1';
  static const _kBugReportQueueJson = 'bug_report_queue_json_v1';
  static const _kSupportMessageQueueJson = 'support_message_queue_json_v1';
  static const _kCrashApologyPending = 'crash_apology_pending_v1';
  static const _kAutoCrashReportLastMs = 'auto_crash_report_last_ms_v1';

  // Sensitive: PIN hash and user content with tasks, calendar, habits, finance.
  static const _kPrivacyPinHash = 'privacy_pin_hash_v1';

  static Future<UserStorage> open() async {
    final p = await SharedPreferences.getInstance();
    final secure = SecureKvStorage.createIfSupported();
    final s = UserStorage._(p, secure);
    await s._maybeMigrateToSecureStorage();
    return s;
  }

  ThemeMode loadTheme() {
    final t = _p.getString(_kTheme);
    switch (t) {
      case 'dark':
        return ThemeMode.dark;
      case 'light':
        return ThemeMode.light;
      default:
        return ThemeMode.light;
    }
  }

  Future<void> saveTheme(ThemeMode m) async {
    final v = m == ThemeMode.dark ? 'dark' : 'light';
    await _p.setString(_kTheme, v);
  }

  String loadLanguageCode() {
    final v = _p.getString(_kLanguage);
    if (v == 'en') return 'en';
    return 'ru';
  }

  Future<void> saveLanguageCode(String code) async {
    final v = code == 'en' ? 'en' : 'ru';
    await _p.setString(_kLanguage, v);
  }

  bool loadPrivacyOnboardingShown() =>
      _p.getBool(_kPrivacyOnboardingShown) ?? false;
  Future<void> savePrivacyOnboardingShown(bool v) =>
      _p.setBool(_kPrivacyOnboardingShown, v);

  bool loadFinancePrivacyIntroShown() =>
      _p.getBool(_kFinancePrivacyIntroShown) ?? false;
  Future<void> saveFinancePrivacyIntroShown(bool v) =>
      _p.setBool(_kFinancePrivacyIntroShown, v);

  bool loadFirstStepsOfferHandled() =>
      _p.getBool(_kFirstStepsOfferHandled) ?? false;
  Future<void> saveFirstStepsOfferHandled(bool v) =>
      _p.setBool(_kFirstStepsOfferHandled, v);

  Set<String> loadCompletedFirstSteps() {
    final raw = _p.getString(_kFirstStepsCompletedJson);
    if (raw == null || raw.trim().isEmpty) return <String>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <String>{};
      return decoded
          .whereType<String>()
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toSet();
    } catch (_) {
      return <String>{};
    }
  }

  Future<void> saveCompletedFirstSteps(Set<String> ids) =>
      _p.setString(_kFirstStepsCompletedJson, jsonEncode(ids.toList()));

  bool loadFirstStepsCompletionNotified() =>
      _p.getBool(_kFirstStepsCompletionNotified) ?? false;
  Future<void> saveFirstStepsCompletionNotified(bool v) =>
      _p.setBool(_kFirstStepsCompletionNotified, v);

  bool loadHabitHomeHintShown() => _p.getBool(_kHabitHomeHintShown) ?? false;
  Future<void> saveHabitHomeHintShown(bool v) =>
      _p.setBool(_kHabitHomeHintShown, v);

  /// Индекс стиля оповещений 0..3 (только вибрация, вибрация+звук, только звук, как в системе).
  /// По умолчанию 0 — прежнее поведение напоминаний без звука.
  int loadNotificationAlertStyleIndex() {
    final v = _p.getInt(_kNotificationAlertStyle);
    if (v == null) return 0;
    return v.clamp(0, 3);
  }

  Future<void> saveNotificationAlertStyleIndex(int v) =>
      _p.setInt(_kNotificationAlertStyle, v.clamp(0, 3));

  Future<List<TaskItem>> loadTasks(TaskKind kind) async {
    final key = _tasksKey(kind);
    final raw = await _readSensitive(key);
    if (raw == null || raw.trim().isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map>()
        .map(
          (m) => TaskItem.fromJson(m.map((k, v) => MapEntry(k.toString(), v))),
        )
        .where((t) => t.id.isNotEmpty)
        .toList(growable: false);
  }

  Future<void> saveTasks(TaskKind kind, List<TaskItem> tasks) async {
    final raw = jsonEncode(tasks.map((t) => t.toJson()).toList());
    await _writeSensitive(_tasksKey(kind), raw);
  }

  Future<List<String>> loadDailyTaskTemplates() async {
    final raw = await _readSensitive(_kDailyTaskTemplates);
    if (raw == null || raw.trim().isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<String>()
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList(growable: false);
  }

  Future<void> saveDailyTaskTemplates(List<String> templates) async {
    final normalized = templates
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList(growable: false);
    await _writeSensitive(_kDailyTaskTemplates, jsonEncode(normalized));
  }

  Future<List<ArchivedTaskItem>> loadArchivedTasks() async {
    final raw = await _readSensitive(_kTasksArchive);
    if (raw == null || raw.trim().isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map>()
        .map(
          (m) => ArchivedTaskItem.fromJson(
            m.map((k, v) => MapEntry(k.toString(), v)),
          ),
        )
        .where((t) => t.id.isNotEmpty && t.text.trim().isNotEmpty)
        .toList(growable: false);
  }

  Future<void> saveArchivedTasks(List<ArchivedTaskItem> tasks) async {
    final raw = jsonEncode(tasks.map((t) => t.toJson()).toList());
    await _writeSensitive(_kTasksArchive, raw);
  }

  DateTime? loadDailyTasksDate() {
    final raw = _p.getString(_kTasksDailyDate);
    if (raw == null || raw.trim().isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  bool loadTaskArchiveCleanupEnabled() =>
      _p.getBool(_kTaskArchiveCleanupEnabled) ?? false;
  Future<void> saveTaskArchiveCleanupEnabled(bool v) =>
      _p.setBool(_kTaskArchiveCleanupEnabled, v);

  int loadTaskArchiveCleanupDays() {
    final v = _p.getInt(_kTaskArchiveCleanupDays) ?? 10;
    if (v == 20 || v == 30) return v;
    return 10;
  }

  Future<void> saveTaskArchiveCleanupDays(int v) {
    final normalized = v == 20 || v == 30 ? v : 10;
    return _p.setInt(_kTaskArchiveCleanupDays, normalized);
  }

  Future<void> saveDailyTasksDate(DateTime d) async {
    // Store as YYYY-MM-DD (local).
    final v =
        '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    await _p.setString(_kTasksDailyDate, v);
  }

  DateTime? loadDailySummaryShownDate() {
    final raw = _p.getString(_kDailySummaryShownDate);
    if (raw == null || raw.trim().isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  Future<void> saveDailySummaryShownDate(DateTime d) async {
    // Store as YYYY-MM-DD (local).
    final v =
        '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    await _p.setString(_kDailySummaryShownDate, v);
  }

  bool loadPrivacyLockEnabled() => _p.getBool(_kPrivacyLockEnabled) ?? false;
  Future<void> savePrivacyLockEnabled(bool v) =>
      _p.setBool(_kPrivacyLockEnabled, v);

  int loadPrivacyAutoLockSeconds() => _p.getInt(_kPrivacyAutoLockSeconds) ?? 60;
  Future<void> savePrivacyAutoLockSeconds(int v) =>
      _p.setInt(_kPrivacyAutoLockSeconds, v);

  bool loadPrivacyPreventScreenshots() =>
      _p.getBool(_kPrivacyPreventScreenshots) ?? false;
  Future<void> savePrivacyPreventScreenshots(bool v) =>
      _p.setBool(_kPrivacyPreventScreenshots, v);

  bool loadPrivacyBiometricEnabled() =>
      _p.getBool(_kPrivacyBiometricEnabled) ?? false;
  Future<void> savePrivacyBiometricEnabled(bool v) =>
      _p.setBool(_kPrivacyBiometricEnabled, v);

  bool loadConsentCrashReportsEnabled() =>
      _p.getBool(_kConsentCrashReportsEnabled) ?? false;
  Future<void> saveConsentCrashReportsEnabled(bool v) =>
      _p.setBool(_kConsentCrashReportsEnabled, v);

  bool loadConsentAnalyticsEnabled() =>
      _p.getBool(_kConsentAnalyticsEnabled) ?? false;
  Future<void> saveConsentAnalyticsEnabled(bool v) =>
      _p.setBool(_kConsentAnalyticsEnabled, v);

  String? loadAnalyticsCountersDate() => _p.getString(_kAnalyticsCountersDate);
  Future<void> saveAnalyticsCountersDate(String ymd) =>
      _p.setString(_kAnalyticsCountersDate, ymd);

  String? loadAnalyticsCountersJson() => _p.getString(_kAnalyticsCountersJson);
  Future<void> saveAnalyticsCountersJson(String raw) =>
      _p.setString(_kAnalyticsCountersJson, raw);

  String? loadBugLogJson() => _p.getString(_kBugLogJson);
  Future<void> saveBugLogJson(String raw) => _p.setString(_kBugLogJson, raw);
  String? loadBugReportQueueJson() => _p.getString(_kBugReportQueueJson);
  Future<void> saveBugReportQueueJson(String raw) =>
      _p.setString(_kBugReportQueueJson, raw);
  String? loadSupportMessageQueueJson() =>
      _p.getString(_kSupportMessageQueueJson);
  Future<void> saveSupportMessageQueueJson(String raw) =>
      _p.setString(_kSupportMessageQueueJson, raw);

  bool loadCrashApologyPending() => _p.getBool(_kCrashApologyPending) ?? false;
  Future<void> saveCrashApologyPending(bool v) =>
      _p.setBool(_kCrashApologyPending, v);

  int loadAutoCrashReportLastEnqueueMs() =>
      _p.getInt(_kAutoCrashReportLastMs) ?? 0;
  Future<void> saveAutoCrashReportLastEnqueueMs(int ms) =>
      _p.setInt(_kAutoCrashReportLastMs, ms);

  Future<String?> loadPrivacyPinHash() => _readSensitive(_kPrivacyPinHash);
  Future<void> savePrivacyPinHash(String hash) =>
      _writeSensitive(_kPrivacyPinHash, hash);
  Future<void> clearPrivacyPin() async {
    final secure = _secure;
    if (secure != null) {
      try {
        await secure.delete(_kPrivacyPinHash);
        return;
      } catch (_) {
        // Fall back to prefs cleanup if secure storage fails.
      }
    }
    await _p.remove(_kPrivacyPinHash);
  }

  Future<SalarySplitDraft> loadSalarySplitDraft() async {
    // Prefer newest schema, but fall back to v3.
    final raw =
        await _readSensitive(_kSalarySplitLast) ??
        await _readSensitive(_kSalarySplitLastV3);
    if (raw == null || raw.trim().isEmpty) {
      return const SalarySplitDraft(
        salary: 0,
        percents: {},
        customAmounts: {},
        mode: SalarySplitMode.percent,
        manualAmounts: {},
      );
    }
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      return const SalarySplitDraft(
        salary: 0,
        percents: {},
        customAmounts: {},
        mode: SalarySplitMode.percent,
        manualAmounts: {},
      );
    }
    return SalarySplitDraft.fromJson(
      decoded.map((k, v) => MapEntry(k.toString(), v)),
    );
  }

  Future<void> saveSalarySplitDraft(SalarySplitDraft draft) async {
    await _writeSensitive(_kSalarySplitLast, jsonEncode(draft.toJson()));
  }

  Future<List<SalarySplitSaved>> loadSavedSalarySplits() async {
    final raw =
        await _readSensitive(_kSalarySplitSaved) ??
        await _readSensitive(_kSalarySplitSavedV3);
    if (raw == null || raw.trim().isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map>()
        .map(
          (m) => SalarySplitSaved.fromJson(
            m.map((k, v) => MapEntry(k.toString(), v)),
          ),
        )
        .where((r) => r.savedAtMs > 0)
        .toList(growable: false);
  }

  Future<void> saveSavedSalarySplits(List<SalarySplitSaved> list) async {
    await _writeSensitive(
      _kSalarySplitSaved,
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
  }

  Future<DepositCalculatorDraft> loadDepositCalculatorDraft() async {
    final raw = await _readSensitive(_kDepositCalculatorDraft);
    if (raw == null || raw.trim().isEmpty) {
      return DepositCalculatorDraft.empty;
    }
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return DepositCalculatorDraft.empty;
    return DepositCalculatorDraft.fromJson(
      decoded.map((k, v) => MapEntry(k.toString(), v)),
    );
  }

  Future<void> saveDepositCalculatorDraft(DepositCalculatorDraft draft) async {
    await _writeSensitive(_kDepositCalculatorDraft, jsonEncode(draft.toJson()));
  }

  Future<SavingsPlanDraft> loadSavingsPlanDraft() async {
    final raw = await _readSensitive(_kSavingsPlanDraft);
    if (raw == null || raw.trim().isEmpty) return SavingsPlanDraft.empty;
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return SavingsPlanDraft.empty;
    return SavingsPlanDraft.fromJson(
      decoded.map((k, v) => MapEntry(k.toString(), v)),
    );
  }

  Future<void> saveSavingsPlanDraft(SavingsPlanDraft draft) async {
    await _writeSensitive(_kSavingsPlanDraft, jsonEncode(draft.toJson()));
  }

  Future<List<CalendarEvent>> loadCalendarEvents() async {
    final raw = await _readSensitive(_kCalendarEvents);
    if (raw == null || raw.trim().isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map>()
        .map(
          (m) => CalendarEvent.fromJson(
            m.map((k, v) => MapEntry(k.toString(), v)),
          ),
        )
        .where((e) => e.id.isNotEmpty && e.dateKey.isNotEmpty)
        .toList(growable: false);
  }

  Future<void> saveCalendarEvents(List<CalendarEvent> events) async {
    await _writeSensitive(
      _kCalendarEvents,
      jsonEncode(events.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<HabitItem>> loadHabits() async {
    final raw = await _readSensitive(_kHabits);
    if (raw == null || raw.trim().isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map>()
        .map(
          (m) => HabitItem.fromJson(m.map((k, v) => MapEntry(k.toString(), v))),
        )
        .where((h) => h.id.isNotEmpty && h.title.trim().isNotEmpty)
        .toList(growable: false);
  }

  Future<void> saveHabits(List<HabitItem> habits) async {
    await _writeSensitive(
      _kHabits,
      jsonEncode(habits.map((h) => h.toJson()).toList()),
    );
  }

  String _tasksKey(TaskKind kind) {
    switch (kind) {
      case TaskKind.daily:
        return _kTasksDaily;
      case TaskKind.long:
        return _kTasksLong;
    }
  }

  Future<String?> _readSensitive(String key) async {
    final secure = _secure;
    if (secure == null) return _p.getString(key);
    try {
      final v = await secure.read(key);
      if (v != null && v.trim().isNotEmpty) return v;
    } catch (_) {
      // Best-effort: fall back to prefs if secure storage is unavailable/broken.
    }
    // Fallback for pre-migration users (and for secure storage failures).
    return _p.getString(key);
  }

  Future<void> _writeSensitive(String key, String value) async {
    final secure = _secure;
    if (secure == null) {
      await _p.setString(key, value);
      return;
    }
    try {
      await secure.write(key, value);
      // Keep a non-sensitive pointer? For now, store nothing in prefs.
      await _p.remove(key);
    } catch (_) {
      // If secure storage fails on the device (e.g. keystore issues),
      // fall back to SharedPreferences to keep the app functional.
      await _p.setString(key, value);
    }
  }

  Future<void> _maybeMigrateToSecureStorage() async {
    final secure = _secure;
    if (secure == null) return;
    const keys = <String>[
      _kTasksDaily,
      _kTasksLong,
      _kTasksArchive,
      _kDailyTaskTemplates,
      _kSalarySplitLast,
      _kSalarySplitLastV3,
      _kSalarySplitSaved,
      _kSalarySplitSavedV3,
      _kDepositCalculatorDraft,
      _kSavingsPlanDraft,
      _kCalendarEvents,
      _kHabits,
    ];
    for (final key in keys) {
      // If secure already has value, prefer it and clean prefs.
      final existing = await secure.read(key);
      if (existing != null && existing.trim().isNotEmpty) {
        await _p.remove(key);
        continue;
      }
      final raw = _p.getString(key);
      if (raw == null || raw.trim().isEmpty) continue;
      await secure.write(key, raw);
      await _p.remove(key);
    }
  }

  Future<void> wipeAllUserData() async {
    // Keep theme? Spec says full reset should wipe everything.
    await _p.clear();
    await _secure?.deleteAll();
  }
}
