import 'package:flutter/widgets.dart';

import '../ui/scope/app_state_scope.dart';

class AppStrings {
  const AppStrings(this.isEn);

  final bool isEn;

  static AppStrings of(BuildContext context) {
    final appState = AppStateScope.maybeOf(context);
    final languageCode =
        appState?.locale.languageCode ??
        Localizations.localeOf(context).languageCode;
    return AppStrings(languageCode == 'en');
  }

  String call(String ru) {
    if (!isEn) return ru;
    return _en[ru] ?? ru;
  }

  String archiveCleanupDays(int days) => isEn
      ? 'Delete archived tasks after $days days'
      : 'Удалять задачи из архива через $days дней';

  String archiveCleanupPeriodValue(int days) =>
      isEn ? '$days days' : '$days дней';

  String tasksDoneCount(int done, int total) =>
      isEn ? 'Done: $done of $total' : 'Выполнено: $done из $total';

  String archiveCount(int count) =>
      isEn ? 'Archive: $count' : 'В архиве: $count';

  String overdueLongArchived(int count) {
    if (isEn) {
      return count == 1
          ? 'Overdue long-term task was moved to archive'
          : 'Overdue long-term tasks were moved to archive: $count';
    }
    return count == 1
        ? 'Просроченная долгосрочная задача перенесена в архив'
        : 'Просроченные долгосрочные задачи перенесены в архив: $count';
  }

  String todayLabel(String date) => isEn ? 'Today: $date' : 'Сегодня: $date';

  String deadline(String value) =>
      isEn ? 'Deadline: $value' : 'Дедлайн: $value';

  String archivedAt(String value) =>
      isEn ? 'Archived: $value' : 'Архив: $value';

  String kindTask(String kindLabel, String reasonLabel) => isEn
      ? '$kindLabel task, $reasonLabel'
      : '$kindLabel задача, $reasonLabel';

  String createEventDate(String formattedDate) =>
      isEn ? 'Date: $formattedDate' : formattedDate;

  String habitStartAndDays(String start, int days) => isEn
      ? 'Start: $start\nStreak days: $days'
      : 'Старт: $start\nДней подряд: $days';

  String habitSaved(bool isEdit) {
    if (isEn) {
      return isEdit
          ? 'Habit updated'
          : 'Great start: habit created. One small step every day.';
    }
    return isEdit
        ? 'Привычка обновлена'
        : 'Отличное начало: привычка создана. Маленький шаг каждый день.';
  }

  String taskKindDaily() => isEn ? 'Daily tasks' : 'Задачи на день';
  String taskKindLong() => isEn ? 'Long-term tasks' : 'Долгосрочные задачи';

  String archivedTaskKindDaily() => isEn ? 'Daily' : 'Ежедневная';
  String archivedTaskKindLong() => isEn ? 'Long-term' : 'Долгосрочная';

  String reasonLabel(String reason) {
    switch (reason) {
      case 'daily_completed':
        return isEn ? 'completed' : 'выполнена';
      case 'daily_skipped':
        return isEn ? 'skipped' : 'пропущена';
      case 'daily_missed':
        return isEn ? 'missed' : 'не выполнена';
      case 'long_overdue':
        return isEn ? 'deadline overdue' : 'просрочен дедлайн';
      default:
        return isEn ? 'moved manually' : 'перенесена вручную';
    }
  }
}

extension AppStringsContext on BuildContext {
  AppStrings get strings => AppStrings.of(this);
  String tr(String ru) => AppStrings.of(this)(ru);
}

const _en = <String, String>{
  'Главная': 'Home',
  'Задачи': 'Tasks',
  'Календарь': 'Calendar',
  'Финансы': 'Finance',
  'Настройки': 'Settings',
  'Первые шаги': 'First steps',
  'Быстрый старт': 'Quick start',
  'Быстрый старт пройден': 'Quick start completed',
  'Приятного использования приложения.': 'Enjoy using the app.',
  'Отлично': 'Great',
  'Пройти быстрый старт?': 'Start quick start?',
  'Короткое обучение поможет пройти основные разделы todoLife.':
      'A short guide will help you explore the main todoLife sections.',
  'Можно отказаться и изучать приложение самостоятельно. Вернуться можно позже: Настройки → Первые шаги.':
      'You can skip it and explore the app on your own. You can return later: Settings → First steps.',
  'Не сейчас': 'Not now',
  'Пройти': 'Start',
  'Быстрый старт можно пройти позже: Настройки → Первые шаги.':
      'You can start quick start later: Settings → First steps.',
  'Быстрый старт можно пропустить и исследовать приложение самостоятельно. Вернуться к нему можно позже: Настройки → Первые шаги.':
      'You can skip quick start and explore the app on your own. You can return later: Settings → First steps.',
  'Задача выполнена': 'Task completed',
  'Этот список помогает пройти основные разделы приложения после обучения.':
      'This checklist helps you explore the main sections after onboarding.',
  'Создайте первую ежедневную задачу': 'Create your first daily task',
  'Добавьте событие в календарь': 'Add a calendar event',
  'Создайте привычку в календаре': 'Create a habit in Calendar',
  'Настройте раздел финансов': 'Set up Finance',
  'Проверьте уведомления': 'Check notifications',
  'Включите PIN или биометрию': 'Enable PIN or biometrics',
  'Вы уже ознакомились с основными возможностями todoLife.':
      'You are already familiar with the main todoLife features.',
  'Можно сбросить обучение и пройти быстрый старт заново.':
      'You can reset training and go through quick start again.',
  'Начать обучение заново': 'Start training again',
  'Произошла ошибка': 'Something went wrong',
  'Мы получили технический отчёт о недавнем сбое. Если не было сети, отчёт будет отправлен при следующем подключении. Приносим извинения за неудобства — мы учтём сбой и продолжим улучшать todoLife.':
      'We received a technical report about the recent problem. If you were offline, it will send when you reconnect. We are sorry for the inconvenience — we will use it to improve todoLife.',
  'Уведомления': 'Notifications',
  'Проверка надёжности': 'Reliability check',
  'Если уведомления не приходят, проверьте системное разрешение, звук, вибрацию и ограничения батареи для todoLife.':
      'If notifications do not arrive, check system permission, sound, vibration, and battery restrictions for todoLife.',
  'Статус разрешений недоступен': 'Permission status unavailable',
  'Уведомления разрешены': 'Notifications allowed',
  'Уведомления выключены': 'Notifications disabled',
  'На Android 13+ разрешение нужно выдать отдельно.':
      'On Android 13+, notification permission must be granted separately.',
  'Системные уведомления': 'System notifications',
  'Откройте настройки уведомлений приложения и убедитесь, что они разрешены.':
      'Open app notification settings and make sure notifications are allowed.',
  'Батарея и фоновые ограничения': 'Battery and background limits',
  'Проверьте, что система не ограничивает работу приложения в фоне.':
      'Check that the system is not restricting the app in the background.',
  'Проверить уведомление': 'Check notification',
  'Тестовое уведомление отправлено': 'Test notification sent',
  'Стиль оповещений': 'Alert style',
  'Задаёт звук и вибрацию для напоминаний о событиях и остальных уведомлений приложения.':
      'Sets sound and vibration for event reminders and other app notifications.',
  'Только вибрация': 'Vibration only',
  'Вибрация и звук': 'Vibration and sound',
  'Только звук': 'Sound only',
  'Как в системе': 'Like system defaults',
  'Не удалось открыть системный экран:': 'Could not open system screen:',
  'Назад': 'Back',
  'Тема': 'Theme',
  'Язык': 'Language',
  'Короткий чек-лист после обучения': 'Short checklist after onboarding',
  'Проверка надёжности и системные настройки':
      'Reliability check and system settings',
  'Конфиденциальность': 'Privacy',
  'Политика, условия, управление данными': 'Policy, terms, data controls',
  'Документы конфиденциальности': 'Privacy documents',
  'Политика, условия использования и согласие на обработку данных':
      'Policy, terms of use, and data processing consent',
  'Очистка архива задач': 'Archive cleanup',
  'Выключено: архив хранится до ручного удаления':
      'Off: archive is kept until manual deletion',
  'Срок очистки архива': 'Cleanup period',
  'Сегодня': 'Today',
  'Долгосрочные': 'Long-term',
  'Архив': 'Archive',
  'Сбросить все': 'Archive all',
  'Сбросить все задачи?': 'Archive all tasks?',
  'Задачи на день будут перенесены в архив.':
      'Daily tasks will be moved to archive.',
  'Долгосрочные задачи будут перенесены в архив.':
      'Long-term tasks will be moved to archive.',
  'Отмена': 'Cancel',
  'В архив': 'Archive',
  'Архив пуст.': 'Archive is empty.',
  'Пока нет задач.\nНажмите + чтобы добавить.':
      'No tasks yet.\nTap + to add one.',
  'Повторяется каждый день': 'Repeats every day',
  'Пропустить сегодня': 'Skip today',
  'Пропустить сегодня?': 'Skip today?',
  'Пропустить': 'Skip',
  'Выполненная задача заблокирована': 'Completed task is locked',
  'Редактировать': 'Edit',
  'Перенести задачу в архив?': 'Move task to archive?',
  'Удалить из архива': 'Delete from archive',
  'Удалить из архива?': 'Delete from archive?',
  'Задача на день': 'Daily task',
  'Долгосрочная задача': 'Long-term task',
  'Новая задача': 'New task',
  'Редактирование задачи': 'Edit task',
  'Изменения не сохранены': 'Unsaved changes',
  'Выйти без сохранения?': 'Leave without saving?',
  'Остаться': 'Stay',
  'Выйти': 'Leave',
  'Текст задачи': 'Task text',
  'Добавить дедлайн': 'Add deadline',
  'Убрать дедлайн': 'Remove deadline',
  'Повторять каждый день': 'Repeat every day',
  'После выполнения задача завтра появится снова.':
      'After completion, the task will appear again tomorrow.',
  'Сохранить': 'Save',
  'События': 'Events',
  'Привычки': 'Habits',
  'Привычки на главном экране': 'Habits on Home',
  'Карточку привычки можно смахнуть вверх, чтобы скрыть её с главного экрана. Скрытые привычки остаются в календаре, а на главной появится тонкая палочка для возврата.':
      'Swipe a habit card up to hide it from Home. Hidden habits stay in Calendar, and Home will show a thin handle to bring them back.',
  'Создать привычку': 'Create habit',
  'Сбросить все привычки?': 'Reset all habits?',
  'Все привычки будут удалены. Это действие нельзя отменить.':
      'All habits will be deleted. This cannot be undone.',
  'Сбросить': 'Reset',
  'Сбросить все привычки': 'Reset all habits',
  'Привычек пока нет': 'No habits yet',
  'Добавьте ежедневную привычку, и счётчик будет расти автоматически с даты старта.':
      'Add a daily habit, and the counter will grow automatically from the start date.',
  'Удалить привычку?': 'Delete habit?',
  'Редактирование привычки': 'Edit habit',
  'Новая привычка': 'New habit',
  'Название привычки': 'Habit name',
  'Сохранить изменения': 'Save changes',
  'Событий нет. Нажмите + чтобы добавить.': 'No events. Tap + to add one.',
  'Редактирование': 'Edit',
  'Новое событие': 'New event',
  'Название': 'Title',
  'Заметка': 'Note',
  'Начало': 'Start',
  'Конец': 'End',
  'Без напоминания': 'No reminder',
  'За 5 минут': '5 minutes before',
  'За 15 минут': '15 minutes before',
  'За 30 минут': '30 minutes before',
  'За 60 минут': '60 minutes before',
  'Напоминание': 'Reminder',
  'Создать событие?': 'Create event?',
  'Да': 'Yes',
  'СЕГОДНЯ': 'TODAY',
  'ДНЕЙ': 'DAYS',
  'Средства': 'Funds',
  'Калькулятор вклада': 'Deposit calculator',
  'Как защищены финансы': 'How finance is protected',
  'Кратко о хранении финансовых данных на устройстве':
      'Briefly: how financial data is kept on your device',
  'Финансы под вашей защитой': 'Finance under your protection',
  'Перед началом коротко расскажем, как todoLife относится к финансовым данным.':
      'Before you start, here is how todoLife treats financial data.',
  'Данные финансового раздела хранятся на вашем устройстве.':
      'Finance section data is stored on your device.',
  'Мы не отправляем суммы, категории и расчёты на сервер без вашего явного действия.':
      'We do not send amounts, categories, or calculations to a server without your explicit action.',
  'На поддерживаемых устройствах финансовые данные сохраняются в защищённом хранилище системы.':
      'On supported devices, financial data is saved in the system protected storage.',
  'Для дополнительной защиты можно включить PIN или биометрию в настройках.':
      'For extra protection, you can enable PIN or biometrics in settings.',
  'Это короткое объяснение можно открыть позже в разделе Конфиденциальность.':
      'You can open this short explanation later in Privacy.',
  'Понятно, открыть финансы': 'Got it, open Finance',
  'Подробнее о конфиденциальности': 'More about privacy',
  'Понятно': 'Got it',
  'Экскурс по финансам': 'Finance tour',
  'Обзор вкладок «Средства» и «Калькулятор вклада»':
      'Overview of the Funds and Deposit calculator tabs',
  'Возможности раздела «Финансы»': 'What you can do in Finance',
  'Две вкладки — «Средства» и «Калькулятор вклада». Краткий обзор перед работой с цифрами; данные остаются на устройстве.':
      'Two tabs—Funds and Deposit calculator. A short overview before working with numbers; data stays on your device.',
  'Вкладка «Средства»: введите общую сумму в поле сверху и распределите её по категориям (обязательные и дополнительные).':
      'Funds tab: enter the total amount at the top and split it across categories (required and optional).',
  'Суммы по категориям можно ввести вручную или подставить процентными подсказками (чипы с долями).':
      'Category amounts can be typed manually or filled using percentage hints (share chips).',
  'Сохраняйте снимки бюджета в список и удаляйте ненужные; кнопка «Сбросить значения» обнуляет черновик в полях.':
      'Save budget snapshots to the list and delete ones you do not need; Reset clears the draft in the fields.',
  'После «Сохранить» поля на экране очищаются, сохранённый бюджет остаётся в списке ниже.':
      'After Save, fields on screen clear; the saved budget stays in the list below.',
  'При необходимости добавьте свою категорию с названием и суммой.':
      'Add your own category with a name and amount when needed.',
  'Вкладка «Калькулятор вклада»: укажите сумму, годовую ставку и срок в месяцах или годах.':
      'Deposit calculator tab: enter amount, annual rate, and term in months or years.',
  'Сложные проценты: показываются итоговая сумма и чистая прибыль.':
      'Compound interest: shows the final amount and net profit.',
  'Черновик полей калькулятора сохраняется на устройстве между запусками.':
      'Calculator field drafts are saved on the device between app launches.',
  'Этот экскурс можно снова открыть в разделе «Конфиденциальность».':
      'You can open this tour again under Privacy.',
  'Об анонимной аналитике': 'About anonymous analytics',
  'Об отчётах о сбоях': 'About crash reports',
  'Анонимная аналитика': 'Anonymous analytics',
  'Агрегированные события использования (без текста задач)':
      'Aggregated usage events (no task text)',
  'Отчёты о сбоях': 'Crash reports',
  'Техническая диагностика для исправления ошибок':
      'Technical diagnostics to fix errors',
  'При включённой анонимной аналитике приложение отправляет обезличенные сигналы: открытие приложения, переключение вкладок и раз в сутки сводку счётчиков активности. Текст задач, календаря, финансов и других личных данных не отправляется. Так видно, какими разделами пользуются в среднем, и проще улучшать стабильность и развитие todoLife. Вы можете выключить аналитику в любой момент.':
      'When anonymous analytics is on, the app sends de-identified signals: app opens, tab changes, and once a day a summary of activity counters. Task text, calendar, finances, and other personal content are not sent. This shows which areas of the app are used in aggregate and helps improve stability and future todoLife updates. You can turn analytics off anytime.',
  'При включённых отчётах о сбоях после ошибки приложение может автоматически подготовить технический отчёт (описание ошибки, стек вызовов и последние диагностические записи) и поставить его в очередь на отправку при появлении сети. Это ускоряет поиск и исправление редких сбоев — стабильнее приложение для вас и других пользователей. Пока опция выключена, автоотчёты в очередь не попадают. Настройку можно изменить в любой момент.':
      'When crash reports are on, after an error the app may automatically prepare a technical report (error description, stack trace, and recent diagnostic notes) and queue it to send when the network is available. That speeds up finding and fixing rare crashes—a more stable app for you and others. While the option is off, auto-reports are not queued. You can change this anytime.',
  'todoLife работает': 'todoLife works',
  'Депозитный калькулятор': 'Deposit calculator',
  'Значения не могут быть отрицательными.': 'Values cannot be negative.',
  'Сумма вклада': 'Deposit amount',
  'Ставка, % годовых': 'Rate, % per year',
  'Срок': 'Term',
  'мес': 'mo',
  'лет': 'yr',
  'Итоговая сумма:': 'Final amount:',
  'Чистая прибыль:': 'Net profit:',
  'Капитализация: 12 раз в год': 'Compounding: 12 times per year',
  'Кредиты': 'Loans',
  'Инвестиции': 'Investments',
  'Долги': 'Debts',
  'Кошелек': 'Wallet',
  'Покупки': 'Shopping',
  'Еда': 'Food',
  'КВ': 'Utilities',
  'Введите сумму, чтобы начать распределение.':
      'Enter an amount to start allocation.',
  'Сбросить значения?': 'Reset values?',
  'Проценты, суммы и категории будут очищены.':
      'Percents, amounts, and categories will be cleared.',
  'Сбросить значения': 'Reset values',
  'Есть остаток:': 'Remaining:',
  'Добавить категорию': 'Add category',
  'Превышение остатка': 'Over remaining amount',
  'Распределено:': 'Allocated:',
  'Подстановка по %:': 'Percent helper:',
  'Суммами:': 'By amounts:',
  'Остаток:': 'Remaining:',
  'Дефицит:': 'Deficit:',
  'Сохраненные бюджеты': 'Saved budgets',
  'Удалить бюджет?': 'Delete budget?',
  'Это действие нельзя отменить.': 'This cannot be undone.',
  'ЗП:': 'Income:',
  'Удалить': 'Delete',
  'Пользовательские:': 'Custom:',
  'Сумма': 'Amount',
  'Суммы по категориям': 'Category amounts',
  'Очистить': 'Clear',
  'Подстановка:': 'Helper:',
  'Введено:': 'Entered:',
  'Новая категория': 'New category',
  'Остаток сейчас:': 'Remaining now:',
  'Добавить': 'Add',
  'Приложение заблокировано': 'App is locked',
  'Введите PIN или подтвердите биометрию.': 'Enter PIN or confirm biometrics.',
  'Сначала выберите способ разблокировки.': 'Choose how to unlock first.',
  'Введите PIN-код': 'Enter your PIN',
  'PIN-код не установлен.\nВы можете установить его позже в настройках.':
      'PIN is not set.\nYou can set it later in settings.',
  'Позже': 'Later',
  'Разблокировать': 'Unlock',
  'Использовать биометрию/пароль устройства': 'Use biometrics/device password',
  'Неверный PIN': 'Incorrect PIN',
  'Не удалось подтвердить': 'Could not confirm',
  'Биометрия не подтверждена. Настройка не включена.':
      'Biometrics were not confirmed. Setting was not enabled.',
  'Биометрия включена для разблокировки приложения':
      'Biometrics enabled for app unlock',
  'Разблокировка по биометрии/паролю устройства':
      'Unlock with device biometrics/password',
  'Опционально, вместо PIN': 'Optional, instead of PIN',
  'Недоступно на этом устройстве': 'Not available on this device',
  'Сначала включите «Блокировка приложения» (пункт выше), затем можно включить биометрию.':
      'Turn on "App lock" first (the item above), then you can enable biometrics.',
  'PIN-код установлен': 'PIN code set',
  'Далее': 'Next',
  'Создать новый PIN-код': 'Create a new PIN code',
  'Потребуется ввести старый PIN': 'You will need to enter the old PIN',
  'PIN-код обновлён': 'PIN code updated',
  'Блокировка приложения': 'App lock',
  'PIN при возврате в приложение': 'PIN when returning to the app',
  'Изменить PIN-код': 'Change PIN code',
  'Текущий PIN': 'Current PIN',
  'Задайте PIN для включения блокировки': 'Set a PIN to enable app lock',
  'Включено, PIN сохранён': 'On — PIN saved',
  'Выключено, PIN сохранён': 'Off — PIN saved',
  'Включите переключатель выше, чтобы создать PIN.':
      'Turn on the switch above to create a PIN.',
  'Автоблокировка': 'Auto-lock',
  'Запрет скриншотов': 'Block screenshots',
  'Скрывает экран в скриншотах и записи':
      'Hides the screen in screenshots and recordings',
  'Сбросить все данные': 'Reset all data',
  'Удалит задачи, календарь и финансы': 'Deletes tasks, calendar, and finance',
  'Сбросить все данные?': 'Reset all data?',
  'Это действие нельзя отменить. Данные будут удалены с устройства.':
      'This cannot be undone. Data will be deleted from the device.',
  'Данные удалены': 'Data deleted',
  'Выберите время': 'Select time',
  'Готово': 'Done',
  'ОК': 'OK',
  'Новая цитата': 'New quote',
  'Совет: свайпните влево/вправо по карточке.':
      'Tip: swipe left/right on the card.',
};
