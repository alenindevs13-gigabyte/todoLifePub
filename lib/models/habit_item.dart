class HabitItem {
  const HabitItem({
    required this.id,
    required this.title,
    required this.startDateKey,
    required this.createdAtMs,
  });

  final String id;
  final String title;

  /// YYYY-MM-DD, local date.
  final String startDateKey;
  final int createdAtMs;

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'startDateKey': startDateKey,
    'createdAtMs': createdAtMs,
  };

  static HabitItem fromJson(Map<String, Object?> j) {
    return HabitItem(
      id: (j['id'] as String?) ?? '',
      title: (j['title'] as String?) ?? '',
      startDateKey: (j['startDateKey'] as String?) ?? '',
      createdAtMs: (j['createdAtMs'] as int?) ?? 0,
    );
  }

  int daysCount(DateTime now) {
    final start = DateTime.tryParse(startDateKey);
    if (start == null) return 0;
    final startDay = DateTime(start.year, start.month, start.day);
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(startDay).inDays;
    return diff < 0 ? 0 : diff + 1;
  }
}
