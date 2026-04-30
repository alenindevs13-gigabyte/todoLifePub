import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/calendar_event.dart';
import '../models/habit_item.dart';
import '../models/notification_alert_style.dart';
import '../models/task_item.dart';

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse response) {
  NotificationsService.handleNotificationResponse(response);
}

class NotificationsService {
  NotificationsService(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;
  final Random _random = Random();
  int _notificationNonce = 0;
  static const _eventAcceptActionId = 'event_accept';
  static const _eventSnoozeActionId = 'event_snooze_5';
  static const _eventReminderPayloadType = 'calendar_event_reminder_v1';
  static final _eventVibrationPattern = Int64List.fromList([
    0,
    700,
    250,
    700,
    250,
    700,
  ]);

  /// Used when [strongVibrationPattern] is omitted. Android often does not
  /// vibrate on "sound + default channel vibration"; an explicit pattern fixes
  /// [NotificationAlertStyle.vibrationAndSound] and keeps [vibrationOnly] consistent.
  static final _defaultVibrationPattern = Int64List.fromList([
    0,
    500,
    200,
    500,
  ]);

  static AndroidNotificationDetails _androidDetails({
    required NotificationAlertStyle alertStyle,
    required String channelBaseId,
    required String channelName,
    required String channelDescription,
    Int64List? strongVibrationPattern,
    List<AndroidNotificationAction>? actions,
    AndroidNotificationCategory? category,
  }) {
    final playSound = alertStyle != NotificationAlertStyle.vibrationOnly;
    final enableVibration = alertStyle != NotificationAlertStyle.soundOnly;

    final Importance importance;
    final Priority priority;
    final Int64List? vibrationPattern;

    switch (alertStyle) {
      case NotificationAlertStyle.vibrationOnly:
      case NotificationAlertStyle.vibrationAndSound:
        importance = Importance.max;
        priority = Priority.high;
        vibrationPattern = enableVibration
            ? (strongVibrationPattern ?? _defaultVibrationPattern)
            : null;
      case NotificationAlertStyle.soundOnly:
        importance = Importance.max;
        priority = Priority.high;
        vibrationPattern = null;
      case NotificationAlertStyle.systemDefault:
        importance = Importance.defaultImportance;
        priority = Priority.defaultPriority;
        vibrationPattern = null;
    }

    final channelId = '${channelBaseId}_${alertStyle.name}';

    return AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      importance: importance,
      priority: priority,
      playSound: playSound,
      enableVibration: enableVibration,
      vibrationPattern: vibrationPattern,
      channelShowBadge: false,
      actions: actions,
      category: alertStyle == NotificationAlertStyle.systemDefault
          ? null
          : category,
    );
  }

  static const _habitEncouragements = <String>[
    'Маленький шаг каждый день.',
    'Отличное начало. Главное - регулярность.',
    'Сегодня ты уже сделал выбор в пользу себя.',
    'Пусть эта привычка станет тихой силой.',
    'Один день за раз - так строится результат.',
    'Начало положено. Завтра будет проще повторить.',
    'Стабильность начинается с первого шага.',
    'Ты задал направление. Держим темп.',
    'Каждая привычка - инвестиция в будущего себя.',
    'Пусть прогресс будет спокойным и ежедневным.',
  ];
  static const _habitEncouragementsEn = <String>[
    'One small step every day.',
    'Great start. Consistency matters most.',
    'Today you already chose yourself.',
    'Let this habit become a quiet strength.',
    'One day at a time is how results are built.',
    'The start is set. Tomorrow will be easier to repeat.',
    'Stability begins with the first step.',
    'You set the direction. Keep the pace.',
    'Every habit is an investment in your future self.',
    'Let progress be calm and daily.',
  ];

  static Future<NotificationsService> createAndInit() async {
    final plugin = FlutterLocalNotificationsPlugin();
    final svc = NotificationsService(plugin);
    await svc.init();
    return svc;
  }

  Future<void> init() async {
    // Timezone init for scheduled notifications.
    tz.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // Fall back to UTC; better than crashing.
      tz.setLocalLocation(tz.UTC);
    }

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: handleNotificationResponse,
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    // Android 13+ runtime permission.
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.requestNotificationsPermission();
  }

  Future<void> showDailyTasksSummary({
    required DateTime day,
    required List<TaskItem> tasks,
    required bool isEn,
    required NotificationAlertStyle alertStyle,
  }) async {
    if (kIsWeb) return;
    if (tasks.isEmpty) return;

    final dateKey =
        '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
    final id = _stableId('daily_summary:$dateKey');

    final lines = tasks
        .where((t) => t.text.trim().isNotEmpty)
        .take(7)
        .map((t) => '• ${t.text.trim()}')
        .toList(growable: false);
    final extra = tasks.length - lines.length;
    final body = [
      ...lines,
      if (extra > 0) (isEn ? '…and $extra more' : '…и ещё $extra'),
    ].join('\n');

    final androidDetails = _androidDetails(
      alertStyle: alertStyle,
      channelBaseId: 'daily_tasks_summary',
      channelName: 'Daily tasks summary',
      channelDescription: 'Daily summary shown on first app open per day',
      actions: [
        AndroidNotificationAction(
          'next',
          isEn ? 'Next' : 'Далее',
          showsUserInterface: false,
          cancelNotification: true,
        ),
      ],
    );

    final details = NotificationDetails(android: androidDetails);
    await _plugin.show(
      id: id,
      title: isEn ? 'Tasks for today' : 'Задачи на сегодня',
      body: body,
      notificationDetails: details,
      payload: dateKey,
    );
  }

  Future<void> showHabitCreatedEncouragement(
    HabitItem habit, {
    required bool isEn,
    required NotificationAlertStyle alertStyle,
  }) async {
    if (kIsWeb) return;
    if (habit.title.trim().isEmpty) return;

    final androidDetails = _androidDetails(
      alertStyle: alertStyle,
      channelBaseId: 'habit_created_alerts_no_badge_v3',
      channelName: 'Habit encouragement',
      channelDescription: 'Encouragement shown after creating a new habit',
    );

    final details = NotificationDetails(android: androidDetails);
    final phrases = isEn ? _habitEncouragementsEn : _habitEncouragements;
    final encouragement = phrases[_random.nextInt(phrases.length)];
    await _plugin.show(
      id: _nextNotificationId(),
      title: isEn ? 'Great start' : 'Отличное начало',
      body: isEn
          ? 'Habit "${habit.title}" created. $encouragement'
          : 'Привычка "${habit.title}" создана. $encouragement',
      notificationDetails: details,
      payload: habit.id,
    );
  }

  Future<bool?> notificationsEnabled() async {
    if (kIsWeb) return null;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return android?.areNotificationsEnabled();
  }

  Future<void> showTestNotification({
    required bool isEn,
    required NotificationAlertStyle alertStyle,
  }) async {
    if (kIsWeb) return;
    final androidDetails = _androidDetails(
      alertStyle: alertStyle,
      channelBaseId: 'notification_diagnostics',
      channelName: 'Notification diagnostics',
      channelDescription: 'Test notification for notification diagnostics',
    );
    await _plugin.show(
      id: _nextNotificationId(),
      title: isEn ? 'todoLife works' : 'todoLife работает',
      body: '',
      notificationDetails: NotificationDetails(android: androidDetails),
      payload: 'notification_diagnostics',
    );
  }

  Future<void> showFirstStepsCompleted({
    required bool isEn,
    required NotificationAlertStyle alertStyle,
  }) async {
    if (kIsWeb) return;
    final androidDetails = _androidDetails(
      alertStyle: alertStyle,
      channelBaseId: 'first_steps_completed',
      channelName: 'First steps completed',
      channelDescription: 'Shown after completing quick start training',
    );
    await _plugin.show(
      id: _nextNotificationId(),
      title: isEn ? 'Quick start completed' : 'Быстрый старт пройден',
      body: isEn
          ? 'You are familiar with the main todoLife features.'
          : 'Вы ознакомились с основными возможностями todoLife.',
      notificationDetails: NotificationDetails(android: androidDetails),
      payload: 'first_steps_completed',
    );
  }

  /// Shown on next launch after an app error was captured and queued for the bug-report server.
  Future<void> showCrashRecoveryApology({
    required String title,
    required String body,
    required NotificationAlertStyle alertStyle,
  }) async {
    if (kIsWeb) return;
    final androidDetails = _androidDetails(
      alertStyle: alertStyle,
      channelBaseId: 'crash_recovery',
      channelName: 'Recovering from errors',
      channelDescription: 'Informs you after an error report was saved or sent',
    );
    await _plugin.show(
      id: _nextNotificationId(),
      title: title,
      body: body,
      notificationDetails: NotificationDetails(android: androidDetails),
      payload: 'crash_recovery',
    );
  }

  int _nextNotificationId() {
    _notificationNonce = (_notificationNonce + 1) & 0xFFFF;
    final nowPart = DateTime.now().microsecondsSinceEpoch & 0x7FFF0000;
    return (nowPart | _notificationNonce) & 0x7FFFFFFF;
  }

  Future<void> scheduleOrUpdateForCalendarEvent(
    CalendarEvent e, {
    required bool isEn,
    required NotificationAlertStyle alertStyle,
  }) async {
    if (kIsWeb) return;
    final scheduled = _scheduledDateTime(e);
    if (scheduled == null) {
      await cancelForEventId(e.id);
      return;
    }
    if (scheduled.isBefore(DateTime.now())) {
      // Don't fire stale reminders.
      await cancelForEventId(e.id);
      return;
    }

    final notificationBody = _eventReminderBody(e);
    final payload = _eventReminderPayload(
      eventId: e.id,
      title: e.title,
      body: notificationBody,
      isEn: isEn,
      alertStyle: alertStyle,
    );

    final id = _stableId(e.id);

    await _plugin.zonedSchedule(
      id: id,
      scheduledDate: tz.TZDateTime.from(scheduled, tz.local),
      notificationDetails: _eventReminderDetails(
        isEn: isEn,
        alertStyle: alertStyle,
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      title: e.title,
      body: notificationBody,
      payload: payload,
    );
  }

  static Future<void> handleNotificationResponse(
    NotificationResponse response,
  ) async {
    final id = response.id;
    if (response.actionId == 'next' && id != null) {
      await FlutterLocalNotificationsPlugin().cancel(id: id);
      return;
    }
    if (id == null ||
        (response.actionId != _eventAcceptActionId &&
            response.actionId != _eventSnoozeActionId)) {
      return;
    }

    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.cancel(id: id);
    if (response.actionId != _eventSnoozeActionId) return;

    final payload = _decodeEventReminderPayload(response.payload);
    if (payload == null) return;
    await _ensureTimezoneForBackground();
    final isEn = payload['isEn'] == true;
    final alertStyle = NotificationAlertStyle.fromStorage(
      payload['alertStyle'] is int ? payload['alertStyle'] as int : null,
    );
    await plugin.zonedSchedule(
      id: id,
      scheduledDate: tz.TZDateTime.now(
        tz.local,
      ).add(const Duration(minutes: 5)),
      notificationDetails: _eventReminderDetails(
        isEn: isEn,
        alertStyle: alertStyle,
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      title: payload['title']?.toString() ?? (isEn ? 'Event' : 'Событие'),
      body: payload['body']?.toString() ?? '',
      payload: response.payload,
    );
  }

  Future<void> cancelForEventId(String eventId) async {
    if (kIsWeb) return;
    await _plugin.cancel(id: _stableId(eventId));
  }

  DateTime? _scheduledDateTime(CalendarEvent e) {
    final t = e.startTime;
    if (t == null || t.trim().isEmpty) return null;
    final reminder = e.reminderMinutes;
    if (reminder == null) return null; // "Без напоминания"
    final parts = t.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    final dParts = e.dateKey.split('-');
    if (dParts.length != 3) return null;
    final y = int.tryParse(dParts[0]);
    final mo = int.tryParse(dParts[1]);
    final da = int.tryParse(dParts[2]);
    if (y == null || mo == null || da == null) return null;
    final start = DateTime(y, mo, da, h, m);
    return start.subtract(Duration(minutes: reminder));
  }

  static NotificationDetails _eventReminderDetails({
    required bool isEn,
    required NotificationAlertStyle alertStyle,
  }) {
    final androidDetails = _androidDetails(
      alertStyle: alertStyle,
      channelBaseId: 'calendar_event_reminders_v3',
      channelName: 'Calendar event reminders',
      channelDescription:
          'Scheduled reminders for calendar events (behavior follows your alert style setting)',
      strongVibrationPattern: _eventVibrationPattern,
      category: AndroidNotificationCategory.alarm,
      actions: [
        AndroidNotificationAction(
          _eventAcceptActionId,
          isEn ? 'Accept' : 'Принять',
          showsUserInterface: false,
          cancelNotification: true,
          semanticAction: SemanticAction.markAsRead,
        ),
        AndroidNotificationAction(
          _eventSnoozeActionId,
          isEn ? 'Remind in 5 min' : 'Напомнить через 5 минут',
          showsUserInterface: false,
          cancelNotification: true,
          semanticAction: SemanticAction.none,
        ),
      ],
    );
    return NotificationDetails(android: androidDetails);
  }

  static Future<void> _ensureTimezoneForBackground() async {
    try {
      tz.initializeTimeZones();
      tz.setLocalLocation(tz.local);
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }
  }

  static String _eventReminderPayload({
    required String eventId,
    required String title,
    required String body,
    required bool isEn,
    required NotificationAlertStyle alertStyle,
  }) {
    return jsonEncode({
      'type': _eventReminderPayloadType,
      'eventId': eventId,
      'title': title,
      'body': body,
      'isEn': isEn,
      'alertStyle': alertStyle.storageValue,
    });
  }

  static Map<String, Object?>? _decodeEventReminderPayload(String? payload) {
    if (payload == null || payload.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map) return null;
      if (decoded['type'] != _eventReminderPayloadType) return null;
      return decoded.map((key, value) => MapEntry(key.toString(), value));
    } catch (_) {
      return null;
    }
  }

  static String _eventReminderBody(CalendarEvent e) {
    final time = e.startTime == null || e.startTime!.trim().isEmpty
        ? ''
        : ' ${e.startTime}';
    return '${e.dateKey}$time';
  }

  int _stableId(String s) {
    // FNV-1a 32-bit
    var hash = 0x811C9DC5;
    for (final cu in s.codeUnits) {
      hash ^= cu;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash & 0x7FFFFFFF;
  }
}
