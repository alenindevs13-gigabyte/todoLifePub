import '../ui/screens/tasks/task_list_screen.dart';
import 'task_item.dart';

enum ArchivedTaskStatus { completed, missed, skipped, archived, overdue }

extension ArchivedTaskStatusX on ArchivedTaskStatus {
  String get labelRu {
    switch (this) {
      case ArchivedTaskStatus.completed:
        return 'выполнена';
      case ArchivedTaskStatus.missed:
        return 'не выполнена';
      case ArchivedTaskStatus.skipped:
        return 'пропущена';
      case ArchivedTaskStatus.archived:
        return 'перенесена вручную';
      case ArchivedTaskStatus.overdue:
        return 'просрочен дедлайн';
    }
  }
}

class ArchivedTaskItem {
  const ArchivedTaskItem({
    required this.id,
    required this.text,
    required this.kind,
    required this.done,
    required this.createdAtMs,
    required this.archivedAtMs,
    required this.reason,
    this.deadlineDateKey,
  });

  final String id;
  final String text;
  final TaskKind kind;
  final bool done;
  final int createdAtMs;
  final int archivedAtMs;
  final String reason;
  ArchivedTaskStatus get status {
    switch (reason) {
      case 'daily_completed':
        return ArchivedTaskStatus.completed;
      case 'daily_skipped':
        return ArchivedTaskStatus.skipped;
      case 'daily_missed':
        return ArchivedTaskStatus.missed;
      case 'long_overdue':
        return ArchivedTaskStatus.overdue;
      default:
        return ArchivedTaskStatus.archived;
    }
  }

  /// YYYY-MM-DD (optional). Preserved for archived long-term tasks.
  final String? deadlineDateKey;

  static ArchivedTaskItem fromTask({
    required TaskItem task,
    required TaskKind kind,
    required int archivedAtMs,
    required String reason,
  }) {
    return ArchivedTaskItem(
      id: task.id,
      text: task.text,
      kind: kind,
      done: task.done,
      createdAtMs: task.createdAtMs,
      archivedAtMs: archivedAtMs,
      reason: reason,
      deadlineDateKey: task.deadlineDateKey,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'text': text,
    'kind': kind.routeSegment,
    'done': done,
    'createdAtMs': createdAtMs,
    'archivedAtMs': archivedAtMs,
    'reason': reason,
    'deadlineDateKey': deadlineDateKey,
  };

  static ArchivedTaskItem fromJson(Map<String, Object?> j) {
    return ArchivedTaskItem(
      id: (j['id'] as String?) ?? '',
      text: (j['text'] as String?) ?? '',
      kind: TaskKindX.tryParse(j['kind'] as String?) ?? TaskKind.daily,
      done: (j['done'] as bool?) ?? false,
      createdAtMs: (j['createdAtMs'] as int?) ?? 0,
      archivedAtMs: (j['archivedAtMs'] as int?) ?? 0,
      reason: (j['reason'] as String?) ?? 'archived',
      deadlineDateKey: j['deadlineDateKey'] as String?,
    );
  }
}
