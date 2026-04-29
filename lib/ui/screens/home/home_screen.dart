import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app_state.dart';
import '../../../l10n/app_strings.dart';
import '../../../models/habit_item.dart';
import '../../scope/app_state_scope.dart';
import '../calendar/calendar_screen.dart';
import '../tasks/task_list_screen.dart';

/// Цитата для главного экрана: автор и источник текста.
class _ScreenQuote {
  const _ScreenQuote({required this.text, required this.author, this.source});

  final String text;
  final String author;
  final String? source;
}

bool _homeDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

Color _homeForeground(BuildContext context, {double alpha = 1}) {
  final color = _homeDark(context)
      ? Colors.white
      : Theme.of(context).colorScheme.onSurface;
  return color.withValues(alpha: alpha);
}

Color _homeGlassFill(BuildContext context, {double lightAlpha = 0.72}) {
  final scheme = Theme.of(context).colorScheme;
  return (_homeDark(context) ? Colors.white : scheme.surfaceContainerHighest)
      .withValues(alpha: _homeDark(context) ? 0.10 : lightAlpha);
}

Color _homeGlassBorder(BuildContext context, {double lightAlpha = 0.95}) {
  final scheme = Theme.of(context).colorScheme;
  return (_homeDark(context) ? Colors.white : scheme.outlineVariant).withValues(
    alpha: _homeDark(context) ? 0.22 : lightAlpha,
  );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime _selected = DateTime.now();
  DateTime _weekAnchor = DateTime.now(); // Monday of visible week
  Timer? _quoteTimer;
  int _quoteIndex = 0;
  final _quoteRandom = math.Random();
  bool _habitHomeHintDialogShowing = false;

  /// Стоики, коучи, бизнес-спикеры, мысли о деньгах и об отношении к жизни.
  static const _quotes = <_ScreenQuote>[
    // ——— Зенон, Клеанф, Хрисипп (раннее стоа, чаже фрагменты) ———

    // ——— Мусоний Руф ———
    _ScreenQuote(
      text:
          'Труд — это упражнение добродетели, а праздное тело питает праздную душу.',
      author: 'Мусоний Руф',
      source: '«О том, что труд — не плохо», бес. XI',
    ),
    // ——— Гиерокл (стоа II в.) ———
    _ScreenQuote(
      text: 'Богат не тот, кто много имеет, а тот, кому мало нужно.',
      author: 'Эпикур',
    ),
    _ScreenQuote(
      text:
          'Сначала скажи себе, каким ты хочешь быть, и затем делай, что нужно.',
      author: 'Эпиктет',
      source: '«Руководство» (Энхиридион), 23 (по смыслу)',
    ),
    _ScreenQuote(
      text:
          'Распознавай, что в твоей воле, а что вне её: круги заботы располагай в порядке важного.',
      author: 'Гиерокл',
      source: '«О прокладке кругов»; II в. н.э.',
    ),
    // ——— Сенека ———
    _ScreenQuote(
      text:
          'Жизнь длинна, если уметь ею распоряжаться; если растранжиривать — она коротка, хоть веков много.',
      author: 'Луций Анней Сенека',
      source: '«О краткости жизни»',
    ),
    _ScreenQuote(
      text:
          'Сегодня — часть твоей жизни, не скупись вложить в неё ясный выбор — такова стоическая ценность сиюминутного.',
      author: 'Луций Анней Сенека',
      source: 'Письмо к Луцилию, 1 (о цене дня)',
    ),
    // ——— Эпиктет (Арриан) ———
    _ScreenQuote(
      text:
          'В твоей власти суждение, порыв, стремление, отклонение — остальное не в твоей власти.',
      author: 'Эпиктет',
      source: '«Руководство» (Энхиридион), 1',
    ),
    _ScreenQuote(
      text: 'Счастье твоей жизни зависит от качества твоих мыслей.',
      author: 'Марк Аврелий',
      source: '«Размышления» (часто цитируемая мысль)',
    ),
    _ScreenQuote(
      text: 'Дисциплина важнее мотивации.',
      author: 'Народная мудрость',
    ),
    _ScreenQuote(
      text:
          'Сначала скажи себе, кем хочешь быть; потом по необходимости поступай.',
      author: 'Эпиктет',
      source: '«Руководство» (Энхиридион), 23 (по смыслу)',
    ),
    _ScreenQuote(
      text: 'Успех — это сумма небольших усилий, повторяемых изо дня в день.',
      author: 'Роберт Колльер',
    ),
    // ——— Марк Аврелий ———
    _ScreenQuote(
      text: 'Власть над своими мыслями — вот что делает блаженство жизни.',
      author: 'Марк Аврелий',
      source: '«Размышления», IV, 3',
    ),

    _ScreenQuote(
      text:
          'Ты можешь жить, как велит природа, если внутри соглашаешься с ней, а не с обидой.',
      author: 'Марк Аврелий',
      source: '«Размышления», V, 1 (о согласии с духом дела)',
    ),
    _ScreenQuote(
      text:
          'Душа унижается, если отдаёт внешнему, что внутренняя воля должна хранить.',
      author: 'Марк Аврелий',
      source: '«Размышления», VIII, 47',
    ),
    _ScreenQuote(
      text:
          'Доброе дело, сделанное в тайне, не менее доблестно, чем в глазах толпы.',
      author: 'Марк Аврелий',
      source: '«Размышления», X, 8 (по смыслу о добродетели)',
    ),
    _ScreenQuote(
      text:
          'Ступь за ступенью, без спешки: хватит пены — достаточно воли и трезвого суждения.',
      author: 'Марк Аврелий',
      source: '«Размышления» (смысл стоического неспешащего порядка)',
    ),
    // ——— Коучи, наставники ———
    _ScreenQuote(
      text:
          'Успех — это спокойное уверенное знание, что ты вложил в жизнь всё, чтобы стать лучшим, каким можешь быть.',
      author: 'Джон Вуден',
      source: 'тренер UCLA; пирамида успеха, интервью',
    ),
    _ScreenQuote(
      text: 'Побеждает не сила, а воля: не важен размер, важен характер.',
      author: 'Винс Ломбарди',
      source: 'NFL; публичные речи, 1960-е (по смыслу)',
    ),
    _ScreenQuote(
      text:
          'Команда, которая доверяет друг другу, бьётся за общую ценность, а не за личный процент в статистике.',
      author: 'Фил Джексон',
      source: 'книга «11 колец»; опыт в NBA',
    ),
    _ScreenQuote(
      text:
          'Тренер велит правде о прогрессе, не ободрению: ловите правду, не похвалу — так растёте.',
      author: 'Билл Кэмпбелл',
      source: 'наставник в Кремниевой долине; «Trillion Dollar Coach»',
    ),
    _ScreenQuote(
      text:
          'Высшая мера власти — не власть над другими, а власть над собой: выбирайте реакции.',
      author: 'Тони Роббинс',
      source: 'семинары; «Разбуди великана внутри»',
    ),
    // ——— Бизнес-ораторы, лидерство ———
    _ScreenQuote(
      text:
          'Фокус — это умение сказать «нет» сотням хороших вещей ради пары великолепных.',
      author: 'Стив Джобс',
      source: 'выпускная речь в Стэнфорде, 2005',
    ),
    _ScreenQuote(
      text:
          'Покупают не продукт, а то, ради чего он существует: начинай с «зачем».',
      author: 'Саймон Синек',
      source: '«Start With Why»; золотой круг, TED',
    ),
    _ScreenQuote(
      text:
          'Радикальная правда + радикальная прозрачность: так выдерживают кризисы, а не скрывают их.',
      author: 'Рэй Далио',
      source: '«Принципы: жизнь и работа»',
    ),
    _ScreenQuote(
      text:
          'День первый, а не день второй: в организации должна оставаться любопытная новичковая душа.',
      author: 'Джефф Безос',
      source: 'письмо акционерам Amazon, концепция Day 1',
    ),
    _ScreenQuote(
      text:
          'Ошибка, признанная и исправленная, сильнее сотни прикрытых: культура учится на слабых местах.',
      author: 'Сатья Наделла',
      source: 'книга «Обнови», Microsoft',
    ),
    _ScreenQuote(
      text:
          'Успех — это обычно следствие применения основных вещей, а не тайн.',
      author: 'Джим Рон',
      source: 'аудиосеминары, 1980–90-е (по смыслу)',
    ),
    // ——— Финансы, инвестиции, учёт ———
    _ScreenQuote(
      text:
          'Цена — что вы платите, ценность — что получаете: инвестиция в ясное различение окупается вечно.',
      author: 'Уоррен Баффет',
      source: 'письмо акционерам Berkshire Hathaway',
    ),
    _ScreenQuote(
      text:
          'Не копи после расходов — откладывай до расходов: сначала «заплати себе».',
      author: 'Джордж С. Клейсон',
      source: '«Самый богатый человек в Вавилоне»',
    ),
    _ScreenQuote(
      text: 'Рынок — устройство переноса денег от нетерпеливых к терпеливым.',
      author: 'Уоррен Баффет',
      source: 'публичные выступления; цит. изложение',
    ),
    _ScreenQuote(
      text:
          'Богатство — то, чего остаётся после вычитания внешнего: свобода от привязанности к деньгам стоит дороже счёта.',
      author: 'Навал Равикант',
      source: 'The Almanack of Naval Ravikant',
    ),
    _ScreenQuote(
      text:
          'Инвестиции должны наиболее разумно, а не наиболее волнующе выглядеть: ведите сбережения скучно и регулярно.',
      author: 'Морган Хаусел',
      source: '«Психология денег» (The Psychology of Money)',
    ),
    // ——— Жизнь, смысл, отношение ———
    _ScreenQuote(
      text:
          'Всё можно у человека отобрать, кроме одного — последнего свободного выбора: как отреагировать.',
      author: 'Виктор Франкл',
      source: '«…сказать жизни „да“» (логотерапия)',
    ),
    _ScreenQuote(
      text:
          'Пока не примете ответственность за свою жизнь, вас везут, а не вы ведёте.',
      author: 'Эрик Берн',
      source: '«Игры, в которые играют люди» (по смыслу ответственного «Я»)',
    ),
    _ScreenQuote(
      text:
          'Счастье — не цель, а побочный продукт осмысленного труда и внимания к реальным ценностям.',
      author: 'Виктор Франкл',
      source: '«Человек в поисках смысла»; эссе',
    ),
    _ScreenQuote(
      text:
          'Пока сравниваешь с другими, спотыкаешься: единственный полезный эталон — вчерашний ты.',
      author: 'Джеймс Клир',
      source: '«Атомные привычки»; фокус на 1% улучшения',
    ),
    _ScreenQuote(
      text:
          'Люби жизнь, которую имеешь, прежде чем иметь жизнь, в которой уверен: мир внутри важнее гонки за внешним.',
      author: 'Робин Шарма',
      source:
          '«Монах, который продал свой „феррари“» (по смыслу благодарности и выбора)',
    ),
    // ——— Оригинальные мысли (как в ранних версиях, автор todoLife) ———
    _ScreenQuote(
      text: 'Начни с малого — но начни сегодня.',
      author: 'todoLife',
    ),
    _ScreenQuote(text: 'Делай важное первым.', author: 'todoLife'),
    _ScreenQuote(text: 'Системы побеждают настроение.', author: 'todoLife'),
    _ScreenQuote(text: 'Планируй, чтобы жить легче.', author: 'todoLife'),
    _ScreenQuote(
      text: 'Не жди идеального момента — создай его.',
      author: 'todoLife',
    ),
    _ScreenQuote(text: 'Один шаг в день — это тоже путь.', author: 'todoLife'),
    _ScreenQuote(
      text: 'Дисциплина — это забота о будущем себе.',
      author: 'todoLife',
    ),
    _ScreenQuote(text: 'Стабильность сильнее рывков.', author: 'todoLife'),
    _ScreenQuote(
      text: 'Побеждает тот, кто возвращается к делу.',
      author: 'todoLife',
    ),
    _ScreenQuote(
      text: 'Маленькие привычки строят большие результаты.',
      author: 'todoLife',
    ),
    _ScreenQuote(
      text: 'Доводи до конца хотя бы одну вещь.',
      author: 'todoLife',
    ),
    _ScreenQuote(text: 'Сделай проще. Сделай сейчас.', author: 'todoLife'),
    _ScreenQuote(text: 'День — это единица победы.', author: 'todoLife'),
    _ScreenQuote(
      text: 'Сложные цели состоят из простых действий.',
      author: 'todoLife',
    ),
    _ScreenQuote(text: 'Сначала порядок — потом скорость.', author: 'todoLife'),
    _ScreenQuote(text: 'Стабильно — значит надёжно.', author: 'todoLife'),
    _ScreenQuote(
      text: 'Действуй так, будто мотивация уже пришла.',
      author: 'todoLife',
    ),
    _ScreenQuote(text: 'Не сравнивай. Улучшай.', author: 'todoLife'),
    _ScreenQuote(text: 'Сила в привычке.', author: 'todoLife'),
    _ScreenQuote(
      text: 'Управляй временем, а не настроение — собой.',
      author: 'todoLife',
    ),
    _ScreenQuote(text: 'Каждый чек-лист — это ясность.', author: 'todoLife'),
    _ScreenQuote(text: 'Сначала здоровье, затем задачи.', author: 'todoLife'),
    _ScreenQuote(text: 'Тишина — это тоже прогресс.', author: 'todoLife'),
    _ScreenQuote(
      text: 'Не усложняй то, что можно выполнить.',
      author: 'todoLife',
    ),
    _ScreenQuote(
      text: 'Задачи на бумаге — меньше тревоги в голове.',
      author: 'todoLife',
    ),
    _ScreenQuote(text: 'Отдых — часть дисциплины.', author: 'todoLife'),
    _ScreenQuote(
      text: 'Делай по чуть-чуть, но каждый день.',
      author: 'todoLife',
    ),
    _ScreenQuote(
      text: 'Накопление — это стратегия, не жертва.',
      author: 'todoLife',
    ),
    _ScreenQuote(
      text: 'Бюджет — это свобода, а не ограничения.',
      author: 'todoLife',
    ),
    _ScreenQuote(
      text: 'Твои деньги должны работать на тебя.',
      author: 'todoLife',
    ),
    _ScreenQuote(text: 'Контроль начинается с учёта.', author: 'todoLife'),
    _ScreenQuote(text: 'Считай — и увидишь рост.', author: 'todoLife'),
    _ScreenQuote(
      text: 'Простые правила побеждают сложные планы.',
      author: 'todoLife',
    ),
    _ScreenQuote(text: 'Рутина — это форма силы.', author: 'todoLife'),
    _ScreenQuote(
      text: 'Ничего не меняется, если ничего не менять.',
      author: 'todoLife',
    ),
    _ScreenQuote(
      text: 'Сделай сегодня то, за что завтра скажешь спасибо.',
      author: 'todoLife',
    ),
    _ScreenQuote(text: 'Вдохновение приходит в процессе.', author: 'todoLife'),
    _ScreenQuote(
      text: 'Сконцентрируйся на следующем шаге.',
      author: 'todoLife',
    ),
    _ScreenQuote(
      text: 'Каждая задача — кирпич в твоём будущем.',
      author: 'todoLife',
    ),
    _ScreenQuote(
      text: 'Упорядочи день — и появится энергия.',
      author: 'todoLife',
    ),
    _ScreenQuote(
      text: 'Сделай минимум — и это уже победа.',
      author: 'todoLife',
    ),
    _ScreenQuote(text: 'Пять минут — тоже время.', author: 'todoLife'),
    _ScreenQuote(text: 'Стабильный темп — лучший темп.', author: 'todoLife'),
    _ScreenQuote(text: 'Сомнение не делает дело.', author: 'todoLife'),
    _ScreenQuote(
      text: 'План без действия — просто желание.',
      author: 'todoLife',
    ),
    _ScreenQuote(text: 'Действие лечит страх.', author: 'todoLife'),
    _ScreenQuote(
      text: 'Лучший тайм-менеджмент — приоритеты.',
      author: 'todoLife',
    ),
    _ScreenQuote(
      text: 'Сначала главное — потом остальное.',
      author: 'todoLife',
    ),
    _ScreenQuote(text: 'Окружай себя ясностью.', author: 'todoLife'),
    _ScreenQuote(
      text: 'Не откладывай лёгкое: оно становится тяжёлым.',
      author: 'todoLife',
    ),
    _ScreenQuote(
      text: 'Сделай один звонок. Напиши одно сообщение. Сдвинь дело.',
      author: 'todoLife',
    ),
    _ScreenQuote(text: 'Твоя цель любит регулярность.', author: 'todoLife'),
    _ScreenQuote(text: 'Меньше шума — больше результата.', author: 'todoLife'),
    _ScreenQuote(
      text: 'Сосредоточься на том, что можешь контролировать.',
      author: 'todoLife',
    ),
    _ScreenQuote(text: 'Дисциплина — это выбор.', author: 'todoLife'),
    _ScreenQuote(
      text: 'Отмечай выполненное — мозг любит прогресс.',
      author: 'todoLife',
    ),
    _ScreenQuote(
      text: 'Список дел — это карта, а не приговор.',
      author: 'todoLife',
    ),
    _ScreenQuote(
      text: 'Если устал — замедлись, но не останавливайся.',
      author: 'todoLife',
    ),
    _ScreenQuote(
      text: 'День без плана — день на автопилоте.',
      author: 'todoLife',
    ),
    _ScreenQuote(
      text: 'Чистая голова начинается с чистого списка.',
      author: 'todoLife',
    ),
    _ScreenQuote(text: 'Твоя дисциплина — твоя опора.', author: 'todoLife'),
    _ScreenQuote(
      text: 'Сначала постоянство, потом скорость.',
      author: 'todoLife',
    ),
    _ScreenQuote(
      text: 'Сделай один маленький шаг прямо сейчас.',
      author: 'todoLife',
    ),
    _ScreenQuote(
      text: 'Побеждает тот, кто не сдаётся на простом.',
      author: 'todoLife',
    ),
    _ScreenQuote(text: 'Умение заканчивать — суперсила.', author: 'todoLife'),
    _ScreenQuote(
      text: 'Долгосрочно выигрывает терпеливый.',
      author: 'todoLife',
    ),
    _ScreenQuote(text: 'Сначала фундамент, потом вершины.', author: 'todoLife'),
    _ScreenQuote(text: 'Сократи до сущности.', author: 'todoLife'),
    _ScreenQuote(text: 'Решение — это действие.', author: 'todoLife'),
    _ScreenQuote(text: 'Сделай сегодня на 1% лучше.', author: 'todoLife'),
    _ScreenQuote(
      text: 'Сильные привычки — тихие привычки.',
      author: 'todoLife',
    ),
    _ScreenQuote(
      text: 'Записывай: память любит подводить.',
      author: 'todoLife',
    ),
    _ScreenQuote(text: 'Время — твой главный актив.', author: 'todoLife'),
    _ScreenQuote(
      text: 'Свобода — это порядок в делах и деньгах.',
      author: 'todoLife',
    ),
    _ScreenQuote(text: 'Если задача пугает — разбей её.', author: 'todoLife'),
    _ScreenQuote(
      text: 'Минимум действий > максимум размышлений.',
      author: 'todoLife',
    ),
    _ScreenQuote(
      text: 'Дедлайн — это форма заботы о результате.',
      author: 'todoLife',
    ),
    _ScreenQuote(text: 'Уважай своё время: ставь границы.', author: 'todoLife'),
    _ScreenQuote(
      text: 'Не нужно всё успеть — нужно успеть важное.',
      author: 'todoLife',
    ),
    _ScreenQuote(text: 'Один список. Один день. Один шаг.', author: 'todoLife'),
    _ScreenQuote(text: 'Сначала ясность, потом мотивация.', author: 'todoLife'),
    _ScreenQuote(
      text: 'Проверяй план утром, благодарь себя вечером.',
      author: 'todoLife',
    ),
    _ScreenQuote(text: 'Твои действия — твой характер.', author: 'todoLife'),
    _ScreenQuote(
      text: 'Привычка экономить — привычка побеждать.',
      author: 'todoLife',
    ),
    _ScreenQuote(
      text: 'Сбережения — это уважение к будущему.',
      author: 'todoLife',
    ),
    _ScreenQuote(text: 'Где внимание — там рост.', author: 'todoLife'),
    _ScreenQuote(
      text: 'Порядок — это роскошь, доступная каждому.',
      author: 'todoLife',
    ),
    _ScreenQuote(text: 'Будь верен процессу.', author: 'todoLife'),
    _ScreenQuote(text: 'Путь строится шагами.', author: 'todoLife'),
    _ScreenQuote(
      text: 'Работай с тем, что есть — и станет больше.',
      author: 'todoLife',
    ),
  ];

  static const _quotesEn = <_ScreenQuote>[
    _ScreenQuote(text: 'Start small, but start today.', author: 'todoLife'),
    _ScreenQuote(text: 'Discipline beats motivation.', author: 'todoLife'),
    _ScreenQuote(text: 'Do the important thing first.', author: 'todoLife'),
    _ScreenQuote(
      text: 'Success is the sum of small efforts repeated every day.',
      author: 'Robert Collier',
    ),
    _ScreenQuote(text: 'The path is built step by step.', author: 'todoLife'),
    _ScreenQuote(text: 'Strong habits are quiet habits.', author: 'todoLife'),
    _ScreenQuote(
      text: 'Order is a luxury available to everyone.',
      author: 'todoLife',
    ),
    _ScreenQuote(
      text: 'Where attention goes, growth follows.',
      author: 'todoLife',
    ),
  ];

  void _nextQuote() {
    final appState = AppStateScope.maybeOf(context);
    final quotes = appState?.locale.languageCode == 'en' ? _quotesEn : _quotes;
    final n = quotes.length;
    if (n == 0) return;
    setState(() {
      if (n == 1) {
        _quoteIndex = 0;
        return;
      }
      int next;
      do {
        next = _quoteRandom.nextInt(n);
      } while (next == _quoteIndex);
      _quoteIndex = next;
    });
  }

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _selected = today;
    _weekAnchor = _startOfWeek(today);
    _quoteTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!mounted) return;
      _nextQuote();
    });
  }

  @override
  void dispose() {
    _quoteTimer?.cancel();
    super.dispose();
  }

  DateTime _startOfWeek(DateTime d) {
    final day = DateTime(d.year, d.month, d.day);
    final mondayIndex = (day.weekday + 6) % 7; // Monday=0
    return day.subtract(Duration(days: mondayIndex));
  }

  String _dateKey(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final isDark = _homeDark(context);
    if (TickerMode.valuesOf(context).enabled &&
        appState.shouldShowHabitHomeHint &&
        !_habitHomeHintDialogShowing) {
      _habitHomeHintDialogShowing = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showHabitHomeHint(appState);
      });
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateKey =
        '${today.year.toString().padLeft(4, '0')}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    // (Intentionally unused for now) Keep today key available for future Home widgets.
    // ignore: unused_local_variable
    final daily = appState.tasks(TaskKind.daily);
    // ignore: unused_local_variable
    final dailyLeft = daily
        .where((t) => t.done == false)
        .toList(growable: false);
    // ignore: unused_local_variable
    final eventsList = appState.eventsForDateKey(dateKey);
    final topTitle = 'TODO LIFE';
    final topSubtitle = 'ПЛАН И ДИСЦИПЛИНА';

    final selected = DateTime(_selected.year, _selected.month, _selected.day);
    final weekStart = _startOfWeek(_weekAnchor);
    final weekDays = List.generate(7, (i) => weekStart.add(Duration(days: i)));
    final nextMonthStart =
        DateTime(weekStart.year, weekStart.month + 1, 1);
    final selectedKey = _dateKey(selected);
    final selectedEvents = appState.eventsForDateKey(selectedKey);
    final activeHabits = appState.activeHabits;
    final hiddenHomeHabits = appState.hiddenHomeHabits;

    return Stack(
      children: [
        Positioned.fill(
          child: Image.asset('assets/images/home_bg.jpg', fit: BoxFit.cover),
        ),
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? const [
                        Color(0xC8000000),
                        Color(0x8A000000),
                        Color(0x66000000),
                      ]
                    : [
                        scheme.surface.withValues(alpha: 0.94),
                        scheme.surface.withValues(alpha: 0.82),
                        scheme.primaryContainer.withValues(alpha: 0.62),
                      ],
                stops: [0.0, 0.55, 1.0],
              ),
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Keep spacing consistent across screens.

                return Stack(
                  children: [
                    // (Removed) left vertical label per request.

                    // Top-left title block
                    Positioned(
                      left: 0,
                      top: 0,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            topTitle,
                            style: TextStyle(
                              color: _homeForeground(context),
                              fontSize: 14,
                              letterSpacing: 2.6,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            topSubtitle,
                            style: TextStyle(
                              color: _homeForeground(context, alpha: 0.65),
                              fontSize: 10,
                              letterSpacing: 2.4,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // (Removed) Big metric + mode buttons per request.
                    if (activeHabits.isNotEmpty)
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 54,
                        height: 98,
                        child: _HabitGlassStrip(
                          habits: activeHabits,
                          onHide: (habit) async {
                            await appState.setHabitHiddenOnHome(habit.id, true);
                          },
                        ),
                      ),

                    if (hiddenHomeHabits.isNotEmpty)
                      Positioned(
                        left: 0,
                        top: activeHabits.isEmpty ? 72 : 142,
                        child: _HiddenHabitsHandle(
                          onReveal: () async {
                            await appState.showHiddenHabitsOnHome();
                          },
                        ),
                      ),

                    // Motivation quote (auto-rotate every 30s)
                    Positioned(
                      left: 0,
                      right: 0,
                      top: activeHabits.isEmpty ? 110 : 174,
                      bottom: 210,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 280),
                            switchInCurve: Curves.easeOut,
                            switchOutCurve: Curves.easeIn,
                            child: _QuoteView(
                              key: ValueKey('quote_$_quoteIndex'),
                              quote:
                                  (context.strings.isEn
                                  ? _quotesEn
                                  : _quotes)[_quoteIndex %
                                      (context.strings.isEn
                                          ? _quotesEn.length
                                          : _quotes.length)],
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Bottom: calendar strip + events summary
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: _BottomCalendar(
                        today: today,
                        selected: selected,
                        weekDays: weekDays,
                        nextMonthStart: nextMonthStart,
                        hasEvents: (d) =>
                            appState.hasEventsForDateKey(_dateKey(d)),
                        onSelect: (d) async {
                          setState(() {
                            _selected = d;
                            _weekAnchor = _startOfWeek(d);
                          });
                          final create = await showDialog<bool>(
                            context: context,
                            builder: (dialogContext) => AlertDialog(
                              title: Text(context.tr('Создать событие?')),
                              content: Text(
                                DateFormat(
                                  'd MMMM yyyy',
                                  context.strings.isEn ? 'en_US' : 'ru_RU',
                                ).format(d),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.of(dialogContext).pop(false),
                                  child: Text(context.tr('Отмена')),
                                ),
                                FilledButton(
                                  onPressed: () =>
                                      Navigator.of(dialogContext).pop(true),
                                  child: Text(context.tr('Да')),
                                ),
                              ],
                            ),
                          );
                          if (create != true || !context.mounted) return;
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => CalendarEventEditScreen(date: d),
                            ),
                          );
                        },
                        onPrevWeek: () => setState(() {
                          _weekAnchor = _weekAnchor.subtract(
                            const Duration(days: 7),
                          );
                        }),
                        onNextWeek: () => setState(() {
                          _weekAnchor = _weekAnchor.add(
                            const Duration(days: 7),
                          );
                        }),
                        onToday: () => setState(() {
                          _selected = today;
                          _weekAnchor = _startOfWeek(today);
                        }),
                        events: selectedEvents,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _showHabitHomeHint(AppState appState) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.swipe_up_outlined),
        title: Text(dialogContext.tr('Привычки на главном экране')),
        content: Text(
          dialogContext.tr(
            'Карточку привычки можно смахнуть вверх, чтобы скрыть её с главного экрана. Скрытые привычки остаются в календаре, а на главной появится тонкая палочка для возврата.',
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(dialogContext.tr('Понятно')),
          ),
        ],
      ),
    );
    if (!mounted) return;
    _habitHomeHintDialogShowing = false;
    await appState.dismissHabitHomeHint();
  }
}

class _HabitGlassStrip extends StatelessWidget {
  const _HabitGlassStrip({required this.habits, required this.onHide});

  final List<HabitItem> habits;
  final ValueChanged<HabitItem> onHide;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: habits.length,
      separatorBuilder: (_, _) => const SizedBox(width: 10),
      itemBuilder: (context, i) {
        final h = habits[i];
        return Dismissible(
          key: ValueKey('home-habit-${h.id}'),
          direction: DismissDirection.up,
          onDismissed: (_) => onHide(h),
          background: const _HabitDismissBackground(),
          child: _HabitGlassCard(title: h.title, days: h.daysCount(now)),
        );
      },
    );
  }
}

class _HiddenHabitsHandle extends StatelessWidget {
  const _HiddenHabitsHandle({required this.onReveal});

  final VoidCallback onReveal;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onReveal,
      onHorizontalDragEnd: (_) => onReveal(),
      onVerticalDragEnd: (_) => onReveal(),
      child: SizedBox(
        width: 32,
        height: 90,
        child: Align(
          alignment: Alignment.centerLeft,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                width: 8,
                height: 72,
                decoration: BoxDecoration(
                  color: _homeForeground(context, alpha: 0.42),
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [
                    BoxShadow(
                      color: Theme.of(
                        context,
                      ).colorScheme.shadow.withValues(alpha: 0.08),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HabitDismissBackground extends StatelessWidget {
  const _HabitDismissBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 98,
      decoration: BoxDecoration(
        color: _homeGlassFill(context, lightAlpha: 0.86),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Center(
        child: Icon(
          Icons.visibility_off_outlined,
          color: _homeForeground(context),
        ),
      ),
    );
  }
}

class _HabitGlassCard extends StatelessWidget {
  const _HabitGlassCard({required this.title, required this.days});

  final String title;
  final int days;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          width: 98,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _homeGlassFill(context),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _homeGlassBorder(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$days',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _homeForeground(context),
                  fontSize: 26,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                context.tr('ДНЕЙ'),
                style: TextStyle(
                  color: _homeForeground(context, alpha: 0.58),
                  fontSize: 8,
                  letterSpacing: 1.8,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _homeForeground(context, alpha: 0.90),
                  fontSize: 11,
                  height: 1.12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuoteView extends StatelessWidget {
  const _QuoteView({super.key, required this.quote});

  final _ScreenQuote quote;

  static String _attributionLine(_ScreenQuote q) {
    if (q.author.toLowerCase() == 'todolife') return '';
    if (q.source == null || q.source!.isEmpty) return q.author;
    return '${q.author} · ${q.source}';
  }

  @override
  Widget build(BuildContext context) {
    // Keep layout robust for small heights (e.g. tests / web resize).
    return LayoutBuilder(
      builder: (context, c) {
        final tiny = c.maxHeight < 90;
        final compact = c.maxHeight < 140;
        final quoteSize = tiny ? 14.0 : (compact ? 18.0 : 22.0);
        final quoteLines = tiny ? 2 : (compact ? 3 : 4);
        final authorSize = compact ? 9.0 : 10.0;
        final gap = compact ? 6.0 : 10.0;
        final attribution = tiny ? '' : _attributionLine(quote);

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '“${quote.text}”',
              maxLines: quoteLines,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: _homeForeground(context, alpha: 0.92),
                fontSize: quoteSize,
                height: 1.16,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
              ),
            ),
            if (attribution.isNotEmpty) ...[
              SizedBox(height: gap),
              Text(
                attribution,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _homeForeground(context, alpha: 0.62),
                  fontSize: authorSize,
                  letterSpacing: 0.2,
                  fontWeight: FontWeight.w500,
                  height: 1.2,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _BottomCalendar extends StatelessWidget {
  const _BottomCalendar({
    required this.today,
    required this.selected,
    required this.weekDays,
    required this.nextMonthStart,
    required this.hasEvents,
    required this.onSelect,
    required this.onPrevWeek,
    required this.onNextWeek,
    required this.onToday,
    required this.events,
  });

  final DateTime today;
  final DateTime selected;
  final List<DateTime> weekDays;
  /// Первый день месяца, следующего за месяцем понедельника видимой недели.
  final DateTime nextMonthStart;
  final bool Function(DateTime) hasEvents;
  final ValueChanged<DateTime> onSelect;
  final VoidCallback onPrevWeek;
  final VoidCallback onNextWeek;
  final VoidCallback onToday;
  final List<dynamic> events; // CalendarEvent, but avoid import cycle here.

  @override
  Widget build(BuildContext context) {
    final locale = context.strings.isEn ? 'en_US' : 'ru_RU';
    final nextMonthLabel = DateFormat(
      'LLLL',
      locale,
    ).format(nextMonthStart).toUpperCase();

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: onPrevWeek,
                icon: Icon(
                  Icons.chevron_left,
                  color: _homeForeground(context, alpha: 0.75),
                ),
              ),
              TextButton(
                onPressed: onToday,
                child: Text(
                  context.tr('СЕГОДНЯ'),
                  style: TextStyle(
                    color: _homeForeground(context, alpha: 0.72),
                    fontSize: 10,
                    letterSpacing: 2.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {
                      context.go('/calendar', extra: nextMonthStart);
                    },
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      nextMonthLabel,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        color: _homeForeground(context, alpha: 0.72),
                        fontSize: 11,
                        letterSpacing: 2.8,
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.underline,
                        decorationColor: _homeForeground(
                          context,
                          alpha: 0.4,
                        ),
                        decorationThickness: 1,
                      ),
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: onNextWeek,
                icon: Icon(
                  Icons.chevron_right,
                  color: _homeForeground(context, alpha: 0.75),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onHorizontalDragEnd: (d) {
              final v = d.primaryVelocity ?? 0;
              if (v.abs() < 120) return;
              if (v > 0) {
                onPrevWeek();
              } else {
                onNextWeek();
              }
            },
            child: Row(
              children: [
                for (final d in weekDays) ...[
                  Expanded(
                    child: _MiniDay(
                      date: d,
                      isToday:
                          d.year == today.year &&
                          d.month == today.month &&
                          d.day == today.day,
                      selected:
                          d.year == selected.year &&
                          d.month == selected.month &&
                          d.day == selected.day,
                      hasEvents: hasEvents(d),
                      onTap: () => onSelect(d),
                    ),
                  ),
                  if (d != weekDays.last) const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (events.isNotEmpty)
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () {
                // Open day details via existing CalendarDayScreen.
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => CalendarDayScreen(date: selected),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.strings.isEn
                          ? 'EVENTS: ${events.length}'
                          : 'СОБЫТИЙ: ${events.length}',
                      style: TextStyle(
                        color: _homeForeground(context, alpha: 0.62),
                        fontSize: 9,
                        letterSpacing: 2.0,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      (events.first as dynamic).title.toString().toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _homeForeground(context, alpha: 0.52),
                        fontSize: 9,
                        letterSpacing: 1.6,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
              child: Text(
                context.strings.isEn ? 'NO EVENTS' : 'СОБЫТИЙ НЕТ',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _homeForeground(context, alpha: 0.45),
                  fontSize: 9,
                  letterSpacing: 2.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MiniDay extends StatelessWidget {
  const _MiniDay({
    required this.date,
    required this.isToday,
    required this.selected,
    required this.hasEvents,
    required this.onTap,
  });

  final DateTime date;
  final bool isToday;
  final bool selected;
  final bool hasEvents;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final border = selected
        ? _homeForeground(context, alpha: 0.8)
        : _homeGlassBorder(context);
    final fg = selected
        ? _homeForeground(context)
        : _homeForeground(context, alpha: 0.7);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(color: border, width: selected ? 1.2 : 1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              DateFormat(
                'EE',
                context.strings.isEn ? 'en_US' : 'ru_RU',
              ).format(date).toUpperCase(),
              style: TextStyle(
                color: fg,
                fontSize: 9,
                letterSpacing: 1.6,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${date.day}',
              style: TextStyle(
                color: fg,
                fontSize: 13,
                letterSpacing: 0.4,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              height: 4,
              width: 4,
              decoration: BoxDecoration(
                color: hasEvents
                    ? _homeForeground(context, alpha: 0.85)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            if (isToday) ...[
              const SizedBox(height: 4),
              Container(
                height: 1,
                width: 16,
                color: _homeForeground(context, alpha: 0.35),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
