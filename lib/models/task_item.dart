class TaskItem {
  const TaskItem({
    required this.id,
    required this.text,
    required this.done,
    required this.createdAtMs,
    this.deadlineDateKey,
    this.repeatDaily = false,
  });

  final String id;
  final String text;
  final bool done;
  final int createdAtMs;

  /// YYYY-MM-DD (optional). Used for long-term tasks deadline.
  final String? deadlineDateKey;

  /// Daily tasks marked as templates are recreated after completion.
  final bool repeatDaily;

  TaskItem copyWith({
    String? text,
    bool? done,
    String? deadlineDateKey,
    bool? repeatDaily,
  }) {
    return TaskItem(
      id: id,
      text: text ?? this.text,
      done: done ?? this.done,
      createdAtMs: createdAtMs,
      deadlineDateKey: deadlineDateKey ?? this.deadlineDateKey,
      repeatDaily: repeatDaily ?? this.repeatDaily,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'text': text,
    'done': done,
    'createdAtMs': createdAtMs,
    'deadlineDateKey': deadlineDateKey,
    'repeatDaily': repeatDaily,
  };

  static TaskItem fromJson(Map<String, Object?> j) {
    return TaskItem(
      id: (j['id'] as String?) ?? '',
      text: (j['text'] as String?) ?? '',
      done: (j['done'] as bool?) ?? false,
      createdAtMs: (j['createdAtMs'] as int?) ?? 0,
      deadlineDateKey: j['deadlineDateKey'] as String?,
      repeatDaily: (j['repeatDaily'] as bool?) ?? false,
    );
  }
}
