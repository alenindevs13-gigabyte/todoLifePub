// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';

import 'package:todolife/app_state.dart';
import 'package:todolife/main.dart';
import 'package:todolife/models/calendar_event.dart';
import 'package:todolife/services/user_storage.dart';
import 'package:todolife/ui/screens/settings/first_steps_screen.dart';
import 'package:todolife/ui/screens/finance/salary_split_screen.dart';
import 'package:todolife/ui/screens/settings/settings_screen.dart';
import 'package:todolife/ui/screens/tasks/task_list_screen.dart';
import 'package:todolife/ui/widgets/realistic_time_picker_dialog.dart';

import 'widget_test_common.dart';

void main() {
  setUpAll(() async {
    await initWidgetTestBinding();
  });

  Future<AppState> pumpApp(
    WidgetTester tester, {
    bool showFirstStepsPrompt = false,
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final storage = await UserStorage.open();
    final appState = AppState(storage);
    await appState.init();
    if (!showFirstStepsPrompt) {
      await appState.dismissFirstStepsOffer();
    }
    await tester.pumpWidget(MyApp(appState: appState));
    await pumpSettleFast(tester);
    return appState;
  }

  Future<void> acceptFinanceIntro(WidgetTester tester) async {
    final button = find.text('Понятно, открыть финансы');
    await tester.tap(button);
    await pumpSettleFast(tester);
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
    await pumpSettleFast(tester);
    expect(find.textContaining('Сегодня:'), findsOneWidget);

    // Salary split.
    await tester.tap(find.text('Финансы'));
    await pumpSettleFast(tester);
    await acceptFinanceIntro(tester);
    expect(
      find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == 'Средства',
      ),
      findsOneWidget,
    );

    // Calendar.
    await tester.tap(find.text('Календарь'));
    await pumpSettleFast(tester);
    expect(find.text('Пн'), findsOneWidget);
    expect(find.text('Вс'), findsOneWidget);

    // Settings.
    await tester.tap(find.text('Настройки'));
    await pumpSettleFast(tester);
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets('Time picker keeps hour mode and supports one-minute steps', (
    WidgetTester tester,
  ) async {
    TimeOfDay? picked;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              picked = await RealisticTimePickerDialog.show(
                context,
                initial: const TimeOfDay(hour: 2, minute: 35),
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await pumpSettleFast(tester);
    final clockFace = find.byKey(
      const ValueKey('realistic-time-picker-clock-face'),
    );
    await tester.tapAt(tester.getCenter(clockFace) + const Offset(120, 0));
    await pumpSettleFast(tester);

    expect(find.text('03'), findsOneWidget);
    expect(find.text('35'), findsOneWidget);

    await tester.tap(find.text('35'));
    await pumpSettleFast(tester);
    await tester.tapAt(tester.getCenter(clockFace) + const Offset(-80, 89));
    await pumpSettleFast(tester);
    await tester.ensureVisible(find.text('OK'));
    await pumpSettleFast(tester);
    await tester.tap(find.text('OK'));
    await pumpSettleFast(tester);

    expect(picked, const TimeOfDay(hour: 3, minute: 37));
  });

  testWidgets('Finance: first entry shows protection intro', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('Финансы'));
    await pumpSettleFast(tester);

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

  testWidgets('Finance privacy details open privacy documents page', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('Финансы'));
    await pumpSettleFast(tester);
    await tester.tap(find.text('Подробнее о конфиденциальности'));
    await pumpSettleFast(tester);

    expect(find.text('Документы конфиденциальности'), findsOneWidget);
    expect(find.text('Политика конфиденциальности'), findsOneWidget);
    expect(find.text('Условия использования'), findsOneWidget);
    expect(find.text('Согласие (шаблон)'), findsOneWidget);
  });

  testWidgets('Screenshot blocking requires PIN confirmation', (
    WidgetTester tester,
  ) async {
    final appState = await pumpApp(tester);
    await appState.setAppPin('1234');

    await tester.tap(find.text('Настройки'));
    await pumpSettleFast(tester);
    await tester.tap(find.text('Конфиденциальность'));
    await pumpSettleFast(tester);

    expect(find.text('Запрет скриншотов'), findsOneWidget);
    expect(find.text('Запрет скриншотов (Android)'), findsNothing);

    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await pumpSettleFast(tester);
    await tester.tap(find.widgetWithText(SwitchListTile, 'Запрет скриншотов'));
    await pumpSettleFast(tester);

    expect(find.text('Введите PIN-код'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '1234');
    await tester.tap(find.text('Подтвердить'));
    await pumpSettleFast(tester);

    expect(appState.lockSettings.preventScreenshots, isTrue);
  });

  testWidgets('First steps: prompt can be dismissed and remains in Settings', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, showFirstStepsPrompt: true);

    expect(find.text('Пройти быстрый старт?'), findsOneWidget);
    await tester.tap(find.text('Не сейчас'));
    await pumpSettleFast(tester);

    expect(find.text('Пройти быстрый старт?'), findsNothing);
    expect(
      find.text('Быстрый старт можно пройти позже: Настройки → Первые шаги.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Настройки'));
    await pumpSettleFast(tester);
    await tester.tap(find.text('Первые шаги'));
    await pumpSettleFast(tester);

    expect(find.byType(FirstStepsScreen), findsOneWidget);
    expect(find.text('Создайте первую ежедневную задачу'), findsOneWidget);
  });

  testWidgets('First steps: accepting prompt opens checklist', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, showFirstStepsPrompt: true);

    await tester.tap(find.text('Пройти'));
    await pumpSettleFast(tester);

    expect(find.byType(FirstStepsScreen), findsOneWidget);
    expect(find.text('Быстрый старт'), findsOneWidget);
  });

  testWidgets('First steps: completed step disappears', (
    WidgetTester tester,
  ) async {
    final appState = await pumpApp(tester, showFirstStepsPrompt: true);

    await tester.tap(find.text('Не сейчас'));
    await pumpSettleFast(tester);
    await appState.markFirstStepComplete(AppState.firstStepDailyTask);
    await tester.tap(find.text('Настройки'));
    await pumpSettleFast(tester);
    await tester.tap(find.text('Первые шаги'));
    await pumpSettleFast(tester);

    expect(find.text('Создайте первую ежедневную задачу'), findsNothing);
    expect(find.text('Добавьте событие в календарь'), findsOneWidget);
  });

  testWidgets('First steps: guided step returns to checklist with notice', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, showFirstStepsPrompt: true);

    await tester.tap(find.text('Пройти'));
    await pumpSettleFast(tester);
    await tester.tap(find.text('Настройте раздел финансов'));
    await pumpSettleFast(tester);
    await tester.tap(find.text('Понятно, открыть финансы'));
    await tester.pump(const Duration(milliseconds: 900));
    await pumpSettleFast(tester);

    expect(find.byType(FirstStepsScreen), findsOneWidget);
    expect(find.text('Настройте раздел финансов'), findsNothing);
    expect(
      find.text('Задача выполнена: Настройте раздел финансов'),
      findsOneWidget,
    );
  });

  testWidgets('First steps: completion shows enjoy app dialog', (
    WidgetTester tester,
  ) async {
    final appState = await pumpApp(tester, showFirstStepsPrompt: true);

    await tester.tap(find.text('Пройти'));
    await pumpSettleFast(tester);
    for (final step in AppState.firstStepDefinitions) {
      if (step.id != AppState.firstStepFinance) {
        await appState.markFirstStepComplete(step.id);
      }
    }
    await pumpSettleFast(tester);
    await tester.tap(find.text('Настройте раздел финансов'));
    await pumpSettleFast(tester);
    await tester.tap(find.text('Понятно, открыть финансы'));
    await pumpSettleFast(tester);

    expect(find.text('Быстрый старт пройден'), findsOneWidget);
    expect(find.text('Приятного использования приложения.'), findsOneWidget);
    expect(find.text('Отлично'), findsOneWidget);
  });

  testWidgets('First steps: completed state and reset work', (
    WidgetTester tester,
  ) async {
    final appState = await pumpApp(tester, showFirstStepsPrompt: true);

    await tester.tap(find.text('Не сейчас'));
    await pumpSettleFast(tester);
    for (final step in AppState.firstStepDefinitions) {
      await appState.markFirstStepComplete(step.id);
    }
    await tester.tap(find.text('Настройки'));
    await pumpSettleFast(tester);
    await tester.tap(find.text('Первые шаги'));
    await pumpSettleFast(tester);

    expect(
      find.text('Вы уже ознакомились с основными возможностями todoLife.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Начать обучение заново'));
    await pumpSettleFast(tester);

    expect(find.text('Создайте первую ежедневную задачу'), findsOneWidget);
  });

  testWidgets('Task edit screen opens from daily task list', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    // Daily -> +
    await tester.tap(find.text('Задачи'));
    await pumpSettleFast(tester);
    await tester.tap(find.byIcon(Icons.add));
    await pumpSettleFast(tester);
    await tester.tap(find.text('Задача на день'));
    await pumpSettleFast(tester);
    expect(find.text('Новая задача'), findsOneWidget);

    // Save to return (edit route is opened via go(), no back stack).
    await tester.enterText(find.byType(TextField).first, 'Тест');
    await tester.tap(find.text('Сохранить'));
    await pumpSettleFast(tester);
  });

  testWidgets(
    'Finance: percent chip fills amount; reset clears allocations; save/delete budget works',
    (WidgetTester tester) async {
      await pumpApp(tester);

      await tester.tap(find.text('Финансы'));
      await pumpSettleFast(tester);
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
      await pumpSettleFast(tester);

      expect(find.text('Суммы по категориям'), findsOneWidget);

      // Tap percent helper on first category to auto-fill.
      await tester.tap(find.text('10%').first);
      await pumpSettleFast(tester);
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
      await pumpSettleFast(tester);
      expect(find.text('Сохраненные бюджеты'), findsOneWidget);

      // Delete saved budget.
      await tester.scrollUntilVisible(
        find.byTooltip('Удалить'),
        200,
        scrollable: financeScroll,
      );
      await tester.tap(find.byTooltip('Удалить').first);
      await pumpSettleFast(tester);
      await tester.tap(find.text('Удалить'));
      await pumpSettleFast(tester);

      // Reset allocations.
      await tester.scrollUntilVisible(
        find.text('Сбросить значения'),
        -300,
        scrollable: financeScroll,
      );
      await tester.tap(find.text('Сбросить значения'));
      await pumpSettleFast(tester);
      await tester.tap(find.text('Сбросить'));
      await pumpSettleFast(tester);
      expect(find.textContaining('Подстановка: —'), findsWidgets);
    },
  );

  testWidgets('Task edit: back button prompts on unsaved changes', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('Задачи'));
    await pumpSettleFast(tester);
    await tester.tap(find.byIcon(Icons.add));
    await pumpSettleFast(tester);
    await tester.tap(find.text('Задача на день'));
    await pumpSettleFast(tester);
    expect(find.text('Новая задача'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Несохранено');
    await tester.tap(find.byIcon(Icons.arrow_back));
    await pumpSettleFast(tester);

    expect(find.text('Изменения не сохранены'), findsOneWidget);
    await tester.tap(find.text('Остаться'));
    await pumpSettleFast(tester);
    expect(find.text('Новая задача'), findsOneWidget);
  });

  testWidgets('Tasks: long-term creation enables segmented toggle', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('Задачи'));
    await pumpSettleFast(tester);

    // Create long task via FAB menu.
    await tester.tap(find.byIcon(Icons.add));
    await pumpSettleFast(tester);
    await tester.tap(find.text('Долгосрочная задача'));
    await pumpSettleFast(tester);

    await tester.enterText(find.byType(TextField).first, 'Цель');
    await tester.tap(find.text('Сохранить'));
    await pumpSettleFast(tester);

    // Segmented appears once long tasks exist.
    expect(find.text('Долгосрочные'), findsOneWidget);
    await tester.tap(find.text('Долгосрочные'));
    await pumpSettleFast(tester);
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
    await pumpSettleFast(tester);
    expect(find.text('Выпить воду'), findsOneWidget);
    final checkbox = tester.widget<Checkbox>(find.byType(Checkbox).first);
    expect(checkbox.onChanged, isNull);

    await appState.archiveTask(TaskKind.daily, taskId, reason: 'manual_delete');
    await pumpSettleFast(tester);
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
    await pumpSettleFast(tester);

    expect(find.text('Повторяется каждый день'), findsOneWidget);
    await tester.tap(find.byTooltip('Пропустить сегодня'));
    await pumpSettleFast(tester);
    await tester.tap(find.text('Пропустить'));
    await pumpSettleFast(tester);

    expect(appState.tasks(TaskKind.daily), isEmpty);
    expect(appState.archivedTasks.single.text, 'Зарядка');
    expect(appState.archivedTasks.single.reason, 'daily_skipped');
    await tester.tap(find.text('Архив'));
    await pumpSettleFast(tester);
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
    await pumpSettleFast(tester);

    await tester.tap(find.text('Задачи'));
    await pumpSettleFast(tester);

    expect(
      find.text('Просроченная долгосрочная задача перенесена в архив'),
      findsOneWidget,
    );
    expect(appState.tasks(TaskKind.long), isEmpty);
    expect(appState.archivedTasks.single.text, 'Просроченная цель');

    await tester.tap(find.text('Архив'));
    await pumpSettleFast(tester);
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
    await pumpSettleFast(tester);

    await tester.tap(find.text('Календарь'));
    await pumpSettleFast(tester);

    // Open today's day view by tapping the day number.
    final dayCell = find.text('${now.day}').first;
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -220));
    await pumpSettleFast(tester);
    await tester.tap(dayCell, warnIfMissed: false);
    await pumpSettleFast(tester);

    expect(find.text('Встреча'), findsOneWidget);
    expect(find.textContaining('09:00–09:30'), findsOneWidget);
  });

  testWidgets('Habits: create daily habit and show it on home', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('Календарь'));
    await pumpSettleFast(tester);
    await tester.tap(find.text('Привычки'));
    await pumpSettleFast(tester);
    expect(find.text('Создать привычку'), findsOneWidget);

    await tester.tap(find.text('Создать привычку'));
    await pumpSettleFast(tester);
    await tester.enterText(
      find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == 'Название привычки',
      ),
      'Вода',
    );
    await tester.tap(find.text('Сохранить'));
    await pumpSettleFast(tester);

    expect(find.text('Вода'), findsOneWidget);
    expect(find.textContaining('Дней подряд:'), findsOneWidget);
    expect(find.text('Сбросить все привычки'), findsOneWidget);

    await tester.tap(find.text('Вода'));
    await pumpSettleFast(tester);
    expect(find.text('Редактирование привычки'), findsOneWidget);
    await tester.enterText(
      find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == 'Название привычки',
      ),
      'Вода утром',
    );
    await tester.tap(find.text('Сохранить изменения'));
    await pumpSettleFast(tester);
    expect(find.text('Вода утром'), findsOneWidget);

    await tester.tap(find.text('Главная'));
    await pumpSettleFast(tester);
    expect(find.text('Привычки на главном экране'), findsOneWidget);
    expect(
      find.text(
        'Карточку привычки можно смахнуть вверх, чтобы скрыть её с главного экрана. Скрытые привычки остаются в календаре, а на главной появится тонкая палочка для возврата.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Понятно'));
    await pumpSettleFast(tester);
    expect(find.text('Вода утром'), findsOneWidget);
    expect(find.text('ДНЕЙ'), findsOneWidget);

    await tester.tap(find.text('Календарь'));
    await pumpSettleFast(tester);
    await tester.tap(find.text('Сбросить все привычки'));
    await pumpSettleFast(tester);
    await tester.tap(find.text('Сбросить'));
    await pumpSettleFast(tester);
    expect(find.text('Привычек пока нет'), findsOneWidget);
  });

  testWidgets('Home: tap day in mini calendar opens event creation', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    final now = DateTime.now();
    // Tap on today's day number in the mini week calendar.
    await tester.tap(find.text('${now.day}').first, warnIfMissed: false);
    await pumpSettleFast(tester);

    expect(find.text('Создать событие?'), findsOneWidget);
    await tester.tap(find.text('Да'));
    await pumpSettleFast(tester);

    expect(find.text('Новое событие'), findsOneWidget);
    expect(find.text('Сохранить'), findsOneWidget);
  });
}
