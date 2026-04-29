import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/calendar_event.dart';
import '../models/habit_item.dart';
import '../models/task_item.dart';

class NotificationsService {
  NotificationsService(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;
  final Random _random = Random();
  int _notificationNonce = 0;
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
      onDidReceiveNotificationResponse: (r) async {
        // Close action for summary notification.
        if (r.actionId == 'next' && r.id != null) {
          await _plugin.cancel(id: r.id!);
        }
      },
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

    final androidDetails = AndroidNotificationDetails(
      'daily_tasks_summary',
      'Daily tasks summary',
      channelDescription: 'Daily summary shown on first app open per day',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      channelShowBadge: false,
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
  }) async {
    if (kIsWeb) return;
    if (habit.title.trim().isEmpty) return;

    final androidDetails = AndroidNotificationDetails(
      'habit_created_alerts_no_badge_v3',
      'Habit encouragement',
      channelDescription: 'Encouragement shown after creating a new habit',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      channelShowBadge: false,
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

  Future<void> showTestNotification({required bool isEn}) async {
    if (kIsWeb) return;
    final androidDetails = AndroidNotificationDetails(
      'notification_diagnostics',
      'Notification diagnostics',
      channelDescription: 'Test notification for notification diagnostics',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      channelShowBadge: false,
    );
    await _plugin.show(
      id: _nextNotificationId(),
      title: isEn ? 'todoLife works' : 'todoLife работает',
      body: '',
      notificationDetails: NotificationDetails(android: androidDetails),
      payload: 'notification_diagnostics',
    );
  }

  Future<void> showFirstStepsCompleted({required bool isEn}) async {
    if (kIsWeb) return;
    final androidDetails = AndroidNotificationDetails(
      'first_steps_completed',
      'First steps completed',
      channelDescription: 'Shown after completing quick start training',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      channelShowBadge: false,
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
  }) async {
    if (kIsWeb) return;
    final androidDetails = AndroidNotificationDetails(
      'crash_recovery',
      'Recovering from errors',
      channelDescription: 'Informs you after an error report was saved or sent',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      channelShowBadge: false,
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

  Future<void> scheduleOrUpdateForCalendarEvent(CalendarEvent e) async {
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

    final androidDetails = AndroidNotificationDetails(
      'calendar_events',
      'Calendar events',
      channelDescription: 'Notifications for scheduled calendar events',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      channelShowBadge: false,
    );

    final details = NotificationDetails(android: androidDetails);
    final id = _stableId(e.id);

    await _plugin.zonedSchedule(
      id: id,
      scheduledDate: tz.TZDateTime.from(scheduled, tz.local),
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      title: e.title,
      body: '${e.dateKey} ${e.startTime}',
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
