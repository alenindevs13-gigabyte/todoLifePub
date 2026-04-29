import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../models/archived_task_item.dart';
import '../../scope/app_state_scope.dart';
import '../../../models/task_item.dart';

enum TaskKind { daily, long }

extension TaskKindX on TaskKind {
  String get label {
    switch (this) {
      case TaskKind.daily:
        return 'Задачи на день';
      case TaskKind.long:
        return 'Долгосрочные задачи';
    }
  }

  String get routeSegment {
    switch (this) {
      case TaskKind.daily:
        return 'daily';
      case TaskKind.long:
        return 'long';
    }
  }

  static TaskKind? tryParse(String? v) {
    switch (v) {
      case 'daily':
        return TaskKind.daily;
      case 'long':
        return TaskKind.long;
      default:
        return null;
    }
  }
}

enum _TasksTab { daily, long, archive }

extension _TasksTabX on _TasksTab {
  String get routeSegment {
    switch (this) {
      case _TasksTab.daily:
        return 'daily';
      case _TasksTab.long:
        return 'long';
      case _TasksTab.archive:
        return 'archive';
    }
  }

  static _TasksTab? tryParse(String? v) {
    switch (v) {
      case 'daily':
        return _TasksTab.daily;
      case 'long':
        return _TasksTab.long;
      case 'archive':
        return _TasksTab.archive;
      default:
        return null;
    }
  }
}

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  _TasksTab _tab = _TasksTab.daily;
  bool _initialized = false;
  bool _checkingOverdueLongTasks = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    final kindParam = GoRouterState.of(context).uri.queryParameters['kind'];
    _tab = _TasksTabX.tryParse(kindParam) ?? _TasksTab.daily;
    _initialized = true;
  }

  void _checkOverdueLongTasks() {
    if (_checkingOverdueLongTasks) return;
    _checkingOverdueLongTasks = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        if (!mounted) return;
        final appState = AppStateScope.of(context);
        final archived = await appState.archiveOverdueLongTasks();
        if (!mounted || archived.isEmpty) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              archived.length == 1
                  ? 'Просроченная долгосрочная задача перенесена в архив'
                  : 'Просроченные долгосрочные задачи перенесены в архив: ${archived.length}',
            ),
          ),
        );
      } finally {
        _checkingOverdueLongTasks = false;
      }
    });
  }

  Future<void> _openAddMenu() async {
    final selected = await showMenu<String>(
      context: context,
      position: const RelativeRect.fromLTRB(1000, 1000, 16, 16),
      items: const [
        PopupMenuItem(
          value: 'daily',
          child: ListTile(
            leading: Icon(Icons.add),
            title: Text('Задача на день'),
          ),
        ),
        PopupMenuItem(
          value: 'long',
          child: ListTile(
            leading: Icon(Icons.access_time),
            title: Text('Долгосрочная задача'),
          ),
        ),
      ],
    );
    if (!mounted || selected == null) return;
    context.go('/tasks/edit?kind=$selected');
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    // Non-blocking freshness check; if date changed, state will notify.
    appState.ensureDailyTasksFresh();
    _checkOverdueLongTasks();

    final hasLong = appState.tasks(TaskKind.long).isNotEmpty;
    final hasArchive = appState.archivedTasks.isNotEmpty;
    final effectiveTab = (!hasLong && _tab == _TasksTab.long)
        ? _TasksTab.daily
        : (!hasArchive && _tab == _TasksTab.archive)
        ? _TasksTab.daily
        : _tab;
    if (effectiveTab != _tab) _tab = effectiveTab;

    final kind = _tab == _TasksTab.long ? TaskKind.long : TaskKind.daily;
    final items = _tab == _TasksTab.archive
        ? const <TaskItem>[]
        : appState.tasks(kind);
    final archivedItems = appState.archivedTasks;
    final doneCount = items.where((t) => t.done).length;
    final title = _tab == _TasksTab.archive
        ? 'Архив'
        : kind == TaskKind.daily
        ? _todayLabel()
        : kind.label;

    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        floatingActionButton: FloatingActionButton(
          onPressed: _openAddMenu,
          child: const Icon(Icons.add),
        ),
        body: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ),
                        if (_tab != _TasksTab.archive)
                          IconButton(
                            tooltip: 'Сбросить все',
                            onPressed: items.isEmpty
                                ? null
                                : () async {
                                    final yes = await showDialog<bool>(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: const Text(
                                          'Сбросить все задачи?',
                                        ),
                                        content: Text(
                                          kind == TaskKind.daily
                                              ? 'Задачи на день будут перенесены в архив.'
                                              : 'Долгосрочные задачи будут перенесены в архив.',
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.of(
                                              context,
                                            ).pop(false),
                                            child: const Text('Отмена'),
                                          ),
                                          FilledButton(
                                            onPressed: () =>
                                                Navigator.of(context).pop(true),
                                            child: const Text('В архив'),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (yes == true) {
                                      final ids = items
                                          .map((t) => t.id)
                                          .toList();
                                      for (final id in ids) {
                                        await appState.archiveTask(
                                          kind,
                                          id,
                                          reason: 'manual_clear',
                                        );
                                      }
                                    }
                                  },
                            icon: const Icon(Icons.archive_outlined),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (hasLong || hasArchive)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: SegmentedButton<_TasksTab>(
                          segments: [
                            ButtonSegment(
                              value: _TasksTab.daily,
                              label: const Text('Сегодня'),
                            ),
                            if (hasLong)
                              const ButtonSegment(
                                value: _TasksTab.long,
                                label: Text('Долгосрочные'),
                              ),
                            if (hasArchive)
                              const ButtonSegment(
                                value: _TasksTab.archive,
                                label: Text('Архив'),
                              ),
                          ],
                          selected: {_tab},
                          onSelectionChanged: (s) {
                            final next = s.first;
                            setState(() => _tab = next);
                            context.go('/tasks?kind=${next.routeSegment}');
                          },
                        ),
                      ),
                    const SizedBox(height: 12),
                    if (_tab == _TasksTab.archive)
                      Text('В архиве: ${archivedItems.length}')
                    else
                      Text('Выполнено: $doneCount из ${items.length}'),
                  ],
                ),
              ),
            ),
            if (_tab == _TasksTab.archive && archivedItems.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: Text('Архив пуст.', textAlign: TextAlign.center),
                  ),
                ),
              )
            else if (_tab == _TasksTab.archive)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
                sliver: SliverList.builder(
                  itemCount: archivedItems.length,
                  itemBuilder: (context, index) {
                    final item = archivedItems[index];
                    return _ArchivedTaskTile(
                      item: item,
                      onDelete: () => appState.deleteArchivedTask(item.id),
                    );
                  },
                ),
              )
            else if (items.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: Text(
                      'Пока нет задач.\nНажмите + чтобы добавить.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
                sliver: SliverList.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return _TaskTile(
                      kind: kind,
                      item: item,
                      onToggle: (v) =>
                          appState.toggleTaskDone(kind, item.id, v),
                      onEdit: () => context.go(
                        '/tasks/edit?kind=${kind.routeSegment}&id=${Uri.encodeComponent(item.id)}',
                      ),
                      onDelete: () => appState.archiveTask(
                        kind,
                        item.id,
                        reason: 'manual_delete',
                      ),
                      onArchive: kind == TaskKind.long
                          ? () => appState.archiveTask(
                              kind,
                              item.id,
                              reason: 'manual_long',
                            )
                          : null,
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

String _todayLabel() {
  final now = DateTime.now();
  final f = DateFormat('EEEE, d MMMM', 'ru_RU');
  final s = f.format(now);
  final capped = s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
  return 'Сегодня: $capped';
}

class _TaskTile extends StatelessWidget {
  const _TaskTile({
    required this.kind,
    required this.item,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    required this.onArchive,
  });

  final TaskKind kind;
  final TaskItem item;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onArchive;

  @override
  Widget build(BuildContext context) {
    final lockedDoneDaily = kind == TaskKind.daily && item.done;
    final deadlineLabel =
        (kind == TaskKind.long &&
            item.deadlineDateKey != null &&
            item.deadlineDateKey!.trim().isNotEmpty)
        ? 'Дедлайн: ${item.deadlineDateKey}'
        : null;

    return Dismissible(
      key: ValueKey('${kind.routeSegment}-${item.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.centerRight,
        child: Icon(
          Icons.delete_outline,
          color: Theme.of(context).colorScheme.onErrorContainer,
        ),
      ),
      onDismissed: (_) => onDelete(),
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onEdit,
          child: Row(
            children: [
              Checkbox(
                value: item.done,
                onChanged: lockedDoneDaily ? null : (v) => onToggle(v ?? false),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.text),
                      if (deadlineLabel != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            deadlineLabel,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (onArchive != null)
                IconButton(
                  tooltip: 'В архив',
                  onPressed: onArchive,
                  icon: const Icon(Icons.archive_outlined),
                ),
              IconButton(
                tooltip: lockedDoneDaily
                    ? 'Выполненная задача заблокирована'
                    : 'Редактировать',
                onPressed: lockedDoneDaily ? null : onEdit,
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'В архив',
                onPressed: () async {
                  final yes = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Перенести задачу в архив?'),
                      content: Text(item.text),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          child: const Text('Отмена'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.of(context).pop(true),
                          child: const Text('В архив'),
                        ),
                      ],
                    ),
                  );
                  if (yes == true) onDelete();
                },
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArchivedTaskTile extends StatelessWidget {
  const _ArchivedTaskTile({required this.item, required this.onDelete});

  final ArchivedTaskItem item;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final archivedAt = DateTime.fromMillisecondsSinceEpoch(item.archivedAtMs);
    final archivedLabel = DateFormat('d MMMM yyyy', 'ru_RU').format(archivedAt);
    final kindLabel = item.kind == TaskKind.daily
        ? 'Ежедневная'
        : 'Долгосрочная';
    final reasonLabel = switch (item.reason) {
      'daily_completed' => 'выполнена',
      'long_overdue' => 'просрочен дедлайн',
      _ => 'перенесена вручную',
    };

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ListTile(
        leading: const Icon(Icons.archive_outlined),
        title: Text(item.text),
        subtitle: Text(
          [
            '$kindLabel задача, $reasonLabel',
            'Архив: $archivedLabel',
            if (item.deadlineDateKey != null)
              'Дедлайн: ${item.deadlineDateKey}',
          ].join('\n'),
        ),
        isThreeLine: item.deadlineDateKey != null,
        trailing: IconButton(
          tooltip: 'Удалить из архива',
          onPressed: () async {
            final yes = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Удалить из архива?'),
                content: Text(item.text),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text('Отмена'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: const Text('Удалить'),
                  ),
                ],
              ),
            );
            if (yes == true) onDelete();
          },
          icon: const Icon(Icons.delete_outline),
        ),
      ),
    );
  }
}
