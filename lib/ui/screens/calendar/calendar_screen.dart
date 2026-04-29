import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../app_state.dart';
import '../../../l10n/app_strings.dart';
import '../../../models/calendar_event.dart';
import '../../../models/habit_item.dart';
import '../../scope/app_state_scope.dart';
import '../../widgets/realistic_time_picker_dialog.dart';

enum _CalendarMode { events, habits }

String _capitalize(String value) {
  if (value.isEmpty) return value;
  return '${value[0].toUpperCase()}${value.substring(1)}';
}

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, this.initialMonth});

  /// Первый день месяца, который нужно показать при открытии (день игнорируется).
  final DateTime? initialMonth;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _month;
  _CalendarMode _mode = _CalendarMode.events;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final seed = widget.initialMonth;
    _month = seed != null
        ? DateTime(seed.year, seed.month)
        : DateTime(now.year, now.month);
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
    final locale = context.strings.isEn ? 'en_US' : 'ru_RU';
    final monthLabel = DateFormat('LLLL yyyy', locale).format(_month);

    final first = DateTime(_month.year, _month.month, 1);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final startWeekday = (first.weekday + 6) % 7; // Monday=0
    final totalCells = ((startWeekday + daysInMonth + 6) ~/ 7) * 7;

    return SafeArea(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: SegmentedButton<_CalendarMode>(
              segments: [
                ButtonSegment(
                  value: _CalendarMode.events,
                  label: Text(context.tr('События')),
                  icon: const Icon(Icons.event_note),
                ),
                ButtonSegment(
                  value: _CalendarMode.habits,
                  label: Text(context.tr('Привычки')),
                  icon: const Icon(Icons.track_changes),
                ),
              ],
              selected: {_mode},
              onSelectionChanged: (v) {
                setState(() => _mode = v.first);
              },
            ),
          ),
          if (_mode == _CalendarMode.events) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () {
                      setState(() {
                        _month = DateTime(_month.year, _month.month - 1);
                      });
                    },
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Text(
                      monthLabel,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      setState(() {
                        _month = DateTime(_month.year, _month.month + 1);
                      });
                    },
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  for (final d in const [1, 2, 3, 4, 5, 6, 7])
                    _Weekday(
                      _capitalize(
                        DateFormat.E(locale).format(DateTime(2024, 1, d)),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                ),
                itemCount: totalCells,
                itemBuilder: (context, i) {
                  final dayIndex = i - startWeekday + 1;
                  if (dayIndex < 1 || dayIndex > daysInMonth) {
                    return const SizedBox.shrink();
                  }
                  final d = DateTime(_month.year, _month.month, dayIndex);
                  final key = _dateKey(d);
                  final hasEvents = appState.hasEventsForDateKey(key);
                  final isToday =
                      DateTime.now().year == d.year &&
                      DateTime.now().month == d.month &&
                      DateTime.now().day == d.day;

                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => CalendarDayScreen(date: d),
                        ),
                      );
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isToday
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).dividerColor,
                        ),
                        color: hasEvents
                            ? Theme.of(context).colorScheme.primaryContainer
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$dayIndex',
                        style: TextStyle(
                          fontWeight: hasEvents
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: hasEvents
                              ? Theme.of(context).colorScheme.onPrimaryContainer
                              : null,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
          ] else
            const _HabitsModeView(),
        ],
      ),
    );
  }
}

class _Weekday extends StatelessWidget {
  const _Weekday(this.label);
  final String label;
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelMedium,
      ),
    );
  }
}

class _HabitsModeView extends StatelessWidget {
  const _HabitsModeView();

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final habits = appState.habits;
    final now = DateTime.now();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const HabitEditScreen()),
              );
            },
            icon: const Icon(Icons.add),
            label: Text(context.tr('Создать привычку')),
          ),
          const SizedBox(height: 12),
          if (habits.isNotEmpty) ...[
            OutlinedButton.icon(
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: Text(context.tr('Сбросить все привычки?')),
                    content: Text(
                      context.tr(
                        'Все привычки будут удалены. Это действие нельзя отменить.',
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                        child: Text(context.tr('Отмена')),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                        child: Text(context.tr('Сбросить')),
                      ),
                    ],
                  ),
                );
                if (ok == true) {
                  await appState.clearHabits();
                }
              },
              icon: const Icon(Icons.delete_sweep_outlined),
              label: Text(context.tr('Сбросить все привычки')),
            ),
            const SizedBox(height: 12),
          ],
          if (habits.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Icon(
                      Icons.track_changes,
                      size: 42,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      context.tr('Привычек пока нет'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      context.tr(
                        'Добавьте ежедневную привычку, и счётчик будет расти автоматически с даты старта.',
                      ),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            )
          else
            ...habits.map(
              (h) => Card(
                child: ListTile(
                  leading: CircleAvatar(child: Text('${h.daysCount(now)}')),
                  title: Text(h.title),
                  subtitle: Text(
                    context.strings.habitStartAndDays(
                      _formatDateKey(context, h.startDateKey),
                      h.daysCount(now),
                    ),
                  ),
                  isThreeLine: true,
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) async {
                      if (value == 'edit') {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => HabitEditScreen(habit: h),
                          ),
                        );
                        return;
                      }
                      if (value == 'delete') {
                        await _confirmDeleteHabit(context, appState, h);
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'edit',
                        child: Text(context.tr('Редактировать')),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(context.tr('Удалить')),
                      ),
                    ],
                  ),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => HabitEditScreen(habit: h),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  static String _formatDateKey(BuildContext context, String key) {
    final d = DateTime.tryParse(key);
    if (d == null) return key;
    return DateFormat(
      'd MMMM yyyy',
      context.strings.isEn ? 'en_US' : 'ru_RU',
    ).format(d);
  }

  static Future<void> _confirmDeleteHabit(
    BuildContext context,
    AppState appState,
    HabitItem habit,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.tr('Удалить привычку?')),
        content: Text(habit.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(context.tr('Отмена')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(context.tr('Удалить')),
          ),
        ],
      ),
    );
    if (ok == true) {
      await appState.deleteHabit(habit.id);
    }
  }
}

class HabitEditScreen extends StatefulWidget {
  const HabitEditScreen({super.key, this.habit});

  final HabitItem? habit;

  @override
  State<HabitEditScreen> createState() => _HabitEditScreenState();
}

class _HabitEditScreenState extends State<HabitEditScreen> {
  final _title = TextEditingController();
  DateTime _startDate = DateTime.now();

  String _dateKey(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  @override
  void initState() {
    super.initState();
    final habit = widget.habit;
    if (habit != null) {
      _title.text = habit.title;
      final start = DateTime.tryParse(habit.startDateKey);
      if (start != null) {
        _startDate = DateTime(start.year, start.month, start.day);
        return;
      }
    }
    final now = DateTime.now();
    _startDate = DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final locale = context.strings.isEn ? 'en_US' : 'ru_RU';
    final dateLabel = DateFormat('d MMMM yyyy', locale).format(_startDate);
    final existing = widget.habit;
    final isEdit = existing != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEdit
              ? context.tr('Редактирование привычки')
              : context.tr('Новая привычка'),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _title,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: context.tr('Название привычки'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _startDate,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                  locale: Locale(context.strings.isEn ? 'en' : 'ru'),
                );
                if (picked == null) return;
                setState(() {
                  _startDate = DateTime(picked.year, picked.month, picked.day);
                });
              },
              icon: const Icon(Icons.calendar_month),
              label: Text(
                context.strings.isEn
                    ? 'Start day: $dateLabel'
                    : 'День начала: $dateLabel',
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () async {
                final title = _title.text.trim();
                if (title.isEmpty) return;
                final nowMs = DateTime.now().millisecondsSinceEpoch;
                await appState.upsertHabit(
                  HabitItem(
                    id: existing?.id ?? '$nowMs-${title.hashCode}',
                    title: title,
                    startDateKey: _dateKey(_startDate),
                    createdAtMs: existing?.createdAtMs ?? nowMs,
                    hiddenOnHome: existing?.hiddenOnHome ?? false,
                  ),
                );
                if (!context.mounted) return;
                final messenger = ScaffoldMessenger.of(context);
                Navigator.of(context).pop();
                messenger.showSnackBar(
                  SnackBar(content: Text(context.strings.habitSaved(isEdit))),
                );
              },
              child: Text(
                isEdit
                    ? context.tr('Сохранить изменения')
                    : context.tr('Сохранить'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CalendarDayScreen extends StatelessWidget {
  const CalendarDayScreen({super.key, required this.date});
  final DateTime date;

  String _dateKey(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final key = _dateKey(date);
    final events = appState.eventsForDateKey(key);
    final locale = context.strings.isEn ? 'en_US' : 'ru_RU';
    final title = DateFormat('d MMMM, EEEE', locale).format(date);

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => CalendarEventEditScreen(date: date),
            ),
          );
        },
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: events.isEmpty
            ? Center(
                child: Text(
                  context.tr('Событий нет. Нажмите + чтобы добавить.'),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: events.length,
                itemBuilder: (context, i) {
                  final e = events[i];
                  final time = [
                    if (e.startTime != null) e.startTime,
                    if (e.endTime != null) e.endTime,
                  ].whereType<String>().join('–');
                  return Card(
                    child: ListTile(
                      title: Text(e.title),
                      subtitle: Text(
                        [
                          if (time.isNotEmpty) time,
                          if ((e.note ?? '').trim().isNotEmpty) e.note!.trim(),
                        ].join('\n'),
                      ),
                      isThreeLine: (e.note ?? '').trim().isNotEmpty,
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => appState.deleteCalendarEvent(e.id),
                      ),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => CalendarEventEditScreen(
                              date: date,
                              eventId: e.id,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class CalendarEventEditScreen extends StatefulWidget {
  const CalendarEventEditScreen({super.key, required this.date, this.eventId});
  final DateTime date;
  final String? eventId;

  @override
  State<CalendarEventEditScreen> createState() =>
      _CalendarEventEditScreenState();
}

class _CalendarEventEditScreenState extends State<CalendarEventEditScreen> {
  final _title = TextEditingController();
  final _note = TextEditingController();
  TimeOfDay? _start;
  TimeOfDay? _end;
  int? _reminder;
  bool _initialized = false;

  String _dateKey(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    final appState = AppStateScope.of(context);
    if (widget.eventId != null) {
      final key = _dateKey(widget.date);
      final existing = appState
          .eventsForDateKey(key)
          .where((e) => e.id == widget.eventId)
          .cast()
          .toList();
      if (existing.isNotEmpty) {
        final e = existing.first;
        _title.text = e.title;
        _note.text = e.note ?? '';
        _reminder = e.reminderMinutes;
        _start = _parseTime(e.startTime);
        _end = _parseTime(e.endTime);
      }
    }
    _initialized = true;
  }

  TimeOfDay? _parseTime(String? s) {
    if (s == null) return null;
    final parts = s.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return TimeOfDay(hour: h, minute: m);
  }

  String? _formatTime(TimeOfDay? t) {
    if (t == null) return null;
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }

  Future<TimeOfDay?> _pickRealisticTime(TimeOfDay? initial) async {
    final init = initial ?? TimeOfDay.now();
    return RealisticTimePickerDialog.show(
      context,
      initial: init,
      minuteStep: 1,
    );
  }

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final isEdit = widget.eventId != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEdit ? context.tr('Редактирование') : context.tr('Новое событие'),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _title,
              decoration: InputDecoration(
                labelText: context.tr('Название'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: context.tr('Заметка'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final picked = await _pickRealisticTime(_start);
                      if (picked == null) return;
                      setState(() => _start = picked);
                    },
                    child: Text(
                      _start == null
                          ? context.tr('Начало')
                          : _formatTime(_start)!,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final picked = await _pickRealisticTime(_end ?? _start);
                      if (picked == null) return;
                      setState(() => _end = picked);
                    },
                    child: Text(
                      _end == null ? context.tr('Конец') : _formatTime(_end)!,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int?>(
              initialValue: _reminder,
              items: [
                DropdownMenuItem(
                  value: null,
                  child: Text(context.tr('Без напоминания')),
                ),
                DropdownMenuItem(
                  value: 5,
                  child: Text(context.tr('За 5 минут')),
                ),
                DropdownMenuItem(
                  value: 15,
                  child: Text(context.tr('За 15 минут')),
                ),
                DropdownMenuItem(
                  value: 30,
                  child: Text(context.tr('За 30 минут')),
                ),
                DropdownMenuItem(
                  value: 60,
                  child: Text(context.tr('За 60 минут')),
                ),
              ],
              onChanged: (v) => setState(() => _reminder = v),
              decoration: InputDecoration(
                labelText: context.tr('Напоминание'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () async {
                final title = _title.text.trim();
                if (title.isEmpty) return;
                final now = DateTime.now().millisecondsSinceEpoch;
                final id = widget.eventId ?? '$now-${title.hashCode}';
                final event = CalendarEvent(
                  id: id,
                  title: title,
                  dateKey: _dateKey(widget.date),
                  startTime: _formatTime(_start),
                  endTime: _formatTime(_end),
                  note: _note.text.trim().isEmpty ? null : _note.text.trim(),
                  reminderMinutes: _reminder,
                  createdAtMs: now,
                );
                await appState.upsertCalendarEvent(event);
                if (!context.mounted) return;
                Navigator.of(context).pop();
              },
              child: Text(context.tr('Сохранить')),
            ),
          ],
        ),
      ),
    );
  }
}
