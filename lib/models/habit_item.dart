class HabitItem {
  const HabitItem({
    required this.id,
    required this.title,
    required this.startDateKey,
    required this.createdAtMs,
    this.hiddenOnHome = false,
  });

  final String id;
  final String title;

  /// YYYY-MM-DD, local date.
  final String startDateKey;
  final int createdAtMs;
  final bool hiddenOnHome;

  HabitItem copyWith({
    String? title,
    String? startDateKey,
    int? createdAtMs,
    bool? hiddenOnHome,
  }) {
    return HabitItem(
      id: id,
      title: title ?? this.title,
      startDateKey: startDateKey ?? this.startDateKey,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      hiddenOnHome: hiddenOnHome ?? this.hiddenOnHome,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'startDateKey': startDateKey,
    'createdAtMs': createdAtMs,
    'hiddenOnHome': hiddenOnHome,
  };

  static HabitItem fromJson(Map<String, Object?> j) {
    return HabitItem(
      id: (j['id'] as String?) ?? '',
      title: (j['title'] as String?) ?? '',
      startDateKey: (j['startDateKey'] as String?) ?? '',
      createdAtMs: (j['createdAtMs'] as int?) ?? 0,
      hiddenOnHome: (j['hiddenOnHome'] as bool?) ?? false,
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
