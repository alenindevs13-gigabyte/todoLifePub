// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';

import 'package:todolife/app_state.dart';
import 'package:todolife/main.dart';
import 'package:todolife/models/calendar_event.dart';
import 'package:todolife/services/user_storage.dart';
import 'package:todolife/ui/screens/finance/salary_split_screen.dart';
import 'package:todolife/ui/screens/settings/settings_screen.dart';
import 'package:todolife/ui/screens/tasks/task_list_screen.dart';

void main() {
  Future<AppState> pumpApp(WidgetTester tester) async {
    await initializeDateFormatting('ru_RU');
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final storage = await UserStorage.open();
    final appState = AppState(storage);
    await appState.init();
    await tester.pumpWidget(MyApp(appState: appState));
    await tester.pumpAndSettle();
    return appState;
  }

  Future<void> acceptFinanceIntro(WidgetTester tester) async {
    final button = find.text('Понятно, открыть финансы');
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('App renders bottom navigation items', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('Главная'), findsOneWidget);
    expect(find.text('Задачи'), findsOneWidget);
    expect(find.text('Календарь'), findsOneWidget);
    expect(find.text('Финансы'), findsOneWidget);
    expect(find.text('Настройки'), findsOneWidget);
  });

  testWidgets('Navigation to all main sections works', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    // Daily tasks.
    await tester.tap(find.text('Задачи'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Сегодня:'), findsOneWidget);

    // Salary split.
    await tester.tap(find.text('Финансы'));
    await tester.pumpAndSettle();
    await acceptFinanceIntro(tester);
    expect(
      find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == 'Средства',
      ),
      findsOneWidget,
    );

    // Calendar.
    await tester.tap(find.text('Календарь'));
    await tester.pumpAndSettle();
    expect(find.text('Пн'), findsOneWidget);
    expect(find.text('Вс'), findsOneWidget);

    // Settings.
    await tester.tap(find.text('Настройки'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets('Finance: first entry shows protection intro', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('Финансы'));
    await tester.pumpAndSettle();

    expect(find.text('Финансы под вашей защитой'), findsOneWidget);
    expect(
      find.text('Данные финансового раздела хранятся на вашем устройстве.'),
      findsOneWidget,
    );

    await acceptFinanceIntro(tester);

    expect(find.text('Финансы под вашей защитой'), findsNothing);
    expect(
      find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == 'Средства',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Task edit screen opens from daily task list', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    // Daily -> +
    await tester.tap(find.text('Задачи'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Задача на день'));
    await tester.pumpAndSettle();
    expect(find.text('Новая задача'), findsOneWidget);

    // Save to return (edit route is opened via go(), no back stack).
    await tester.enterText(find.byType(TextField).first, 'Тест');
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
  });

  testWidgets(
    'Finance: percent chip fills amount; reset clears allocations; save/delete budget works',
    (WidgetTester tester) async {
      await pumpApp(tester);

      await tester.tap(find.text('Финансы'));
      await tester.pumpAndSettle();
      await acceptFinanceIntro(tester);
      expect(
        find.byWidgetPredicate(
          (w) => w is TextField && w.decoration?.labelText == 'Средства',
        ),
        findsOneWidget,
      );

      // TabBarView adds a horizontal [Scrollable]; the salary list is vertical only.
      final financeScroll = find.descendant(
        of: find.byKey(const PageStorageKey('salary_split_list')),
        matching: find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        ),
      );

      // Enter salary (editor becomes available immediately).
      final salaryField = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == 'Средства',
      );
      await tester.enterText(salaryField, '100000');
      await tester.pumpAndSettle();

      expect(find.text('Суммы по категориям'), findsOneWidget);

      // Tap percent helper on first category to auto-fill.
      await tester.tap(find.text('10%').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('Подстановка: 10%'), findsWidgets);

      // Scroll down to the save button.
      final saveButton = find.descendant(
        of: find.byType(SalarySplitScreen),
        matching: find.text('Сохранить'),
      );
      await tester.scrollUntilVisible(
        saveButton,
        500,
        scrollable: financeScroll,
      );
      await tester.tap(saveButton);
      await tester.pumpAndSettle();
      expect(find.text('Сохраненные бюджеты'), findsOneWidget);

      // Delete saved budget.
      await tester.scrollUntilVisible(
        find.byTooltip('Удалить'),
        200,
        scrollable: financeScroll,
      );
      await tester.tap(find.byTooltip('Удалить').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Удалить'));
      await tester.pumpAndSettle();

      // Reset allocations.
      await tester.scrollUntilVisible(
        find.text('Сбросить значения'),
        -300,
        scrollable: financeScroll,
      );
      await tester.tap(find.text('Сбросить значения'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Сбросить'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Подстановка: —'), findsWidgets);
    },
  );

  testWidgets('Task edit: back button prompts on unsaved changes', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('Задачи'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Задача на день'));
    await tester.pumpAndSettle();
    expect(find.text('Новая задача'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Несохранено');
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    expect(find.text('Изменения не сохранены'), findsOneWidget);
    await tester.tap(find.text('Остаться'));
    await tester.pumpAndSettle();
    expect(find.text('Новая задача'), findsOneWidget);
  });

  testWidgets('Tasks: long-term creation enables segmented toggle', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('Задачи'));
    await tester.pumpAndSettle();

    // Create long task via FAB menu.
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Долгосрочная задача'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Цель');
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    // Segmented appears once long tasks exist.
    expect(find.text('Долгосрочные'), findsOneWidget);
    await tester.tap(find.text('Долгосрочные'));
    await tester.pumpAndSettle();
    expect(find.text('Цель'), findsOneWidget);
  });

  testWidgets('Tasks: completed daily task locks and can be archived', (
    WidgetTester tester,
  ) async {
    final appState = await pumpApp(tester);

    await appState.upsertTask(TaskKind.daily, text: 'Выпить воду');
    final taskId = appState.tasks(TaskKind.daily).first.id;
    await appState.toggleTaskDone(TaskKind.daily, taskId, true);
    await appState.toggleTaskDone(TaskKind.daily, taskId, false);
    expect(appState.tasks(TaskKind.daily).first.done, isTrue);

    await tester.tap(find.text('Задачи'));
    await tester.pumpAndSettle();
    expect(find.text('Выпить воду'), findsOneWidget);
    final checkbox = tester.widget<Checkbox>(find.byType(Checkbox).first);
    expect(checkbox.onChanged, isNull);

    await appState.archiveTask(TaskKind.daily, taskId, reason: 'manual_delete');
    await tester.pumpAndSettle();
    expect(appState.tasks(TaskKind.daily), isEmpty);
    expect(appState.archivedTasks.single.text, 'Выпить воду');
    expect(find.text('Архив'), findsOneWidget);
  });

  testWidgets('Tasks: repeating daily task can be skipped today', (
    WidgetTester tester,
  ) async {
    final appState = await pumpApp(tester);

    await appState.upsertTask(
      TaskKind.daily,
      text: 'Зарядка',
      repeatDaily: true,
    );
    await tester.tap(find.text('Задачи'));
    await tester.pumpAndSettle();

    expect(find.text('Повторяется каждый день'), findsOneWidget);
    await tester.tap(find.byTooltip('Пропустить сегодня'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Пропустить'));
    await tester.pumpAndSettle();

    expect(appState.tasks(TaskKind.daily), isEmpty);
    expect(appState.archivedTasks.single.text, 'Зарядка');
    expect(appState.archivedTasks.single.reason, 'daily_skipped');
    await tester.tap(find.text('Архив'));
    await tester.pumpAndSettle();
    expect(find.textContaining('пропущена'), findsOneWidget);
  });

  testWidgets('Tasks: overdue long task moves to archive on page open', (
    WidgetTester tester,
  ) async {
    final appState = await pumpApp(tester);
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final yesterdayKey =
        '${yesterday.year.toString().padLeft(4, '0')}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}';

    await appState.upsertTask(
      TaskKind.long,
      text: 'Просроченная цель',
      deadlineDateKey: yesterdayKey,
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Задачи'));
    await tester.pumpAndSettle();

    expect(
      find.text('Просроченная долгосрочная задача перенесена в архив'),
      findsOneWidget,
    );
    expect(appState.tasks(TaskKind.long), isEmpty);
    expect(appState.archivedTasks.single.text, 'Просроченная цель');

    await tester.tap(find.text('Архив'));
    await tester.pumpAndSettle();
    expect(find.text('Просроченная цель'), findsOneWidget);
    expect(find.textContaining('просрочен дедлайн'), findsOneWidget);
  });

  testWidgets('Calendar: event time is displayed in day view', (
    WidgetTester tester,
  ) async {
    final appState = await pumpApp(tester);

    final now = DateTime.now();
    final todayKey =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    await appState.upsertCalendarEvent(
      CalendarEvent(
        id: 'test-event',
        title: 'Встреча',
        dateKey: todayKey,
        startTime: '09:00',
        endTime: '09:30',
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Календарь'));
    await tester.pumpAndSettle();

    // Open today's day view by tapping the day number.
    final dayCell = find.text('${now.day}').first;
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -220));
    await tester.pumpAndSettle();
    await tester.tap(dayCell, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.text('Встреча'), findsOneWidget);
    expect(find.textContaining('09:00–09:30'), findsOneWidget);
  });

  testWidgets('Habits: create daily habit and show it on home', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('Календарь'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Привычки'));
    await tester.pumpAndSettle();
    expect(find.text('Создать привычку'), findsOneWidget);

    await tester.tap(find.text('Создать привычку'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == 'Название привычки',
      ),
      'Вода',
    );
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    expect(find.text('Вода'), findsOneWidget);
    expect(find.textContaining('Дней подряд:'), findsOneWidget);
    expect(find.text('Сбросить все привычки'), findsOneWidget);

    await tester.tap(find.text('Вода'));
    await tester.pumpAndSettle();
    expect(find.text('Редактирование привычки'), findsOneWidget);
    await tester.enterText(
      find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == 'Название привычки',
      ),
      'Вода утром',
    );
    await tester.tap(find.text('Сохранить изменения'));
    await tester.pumpAndSettle();
    expect(find.text('Вода утром'), findsOneWidget);

    await tester.tap(find.text('Главная'));
    await tester.pumpAndSettle();
    expect(find.text('Вода утром'), findsOneWidget);
    expect(find.text('ДНЕЙ'), findsOneWidget);

    await tester.tap(find.text('Календарь'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сбросить все привычки'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сбросить'));
    await tester.pumpAndSettle();
    expect(find.text('Привычек пока нет'), findsOneWidget);
  });

  testWidgets('Home: tap day in mini calendar opens event creation', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    final now = DateTime.now();
    // Tap on today's day number in the mini week calendar.
    await tester.tap(find.text('${now.day}').first, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.text('Создать событие?'), findsOneWidget);
    await tester.tap(find.text('Да'));
    await tester.pumpAndSettle();

    expect(find.text('Новое событие'), findsOneWidget);
    expect(find.text('Сохранить'), findsOneWidget);
  });
}
