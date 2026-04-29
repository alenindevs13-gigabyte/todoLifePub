/// Как подаются локальные уведомления: звук и вибрация.
enum NotificationAlertStyle {
  /// Только вибрация, без звука.
  vibrationOnly,

  /// Вибрация и звук уведомления.
  vibrationAndSound,

  /// Только звук, без вибрации.
  soundOnly,

  /// Системные значения по умолчанию (важность и приоритет по умолчанию).
  systemDefault;

  static NotificationAlertStyle fromStorage(int? v) {
    switch (v) {
      case 1:
        return vibrationAndSound;
      case 2:
        return soundOnly;
      case 3:
        return systemDefault;
      case 0:
      default:
        return vibrationOnly;
    }
  }

  int get storageValue => index;
}
