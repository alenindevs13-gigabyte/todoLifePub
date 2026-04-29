import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_strings.dart';
import '../../../app_state.dart';
import '../../../models/notification_alert_style.dart';
import '../../../services/android_system_settings.dart';
import '../../scope/app_state_scope.dart';
import 'settings_section_back_button.dart';

class NotificationDiagnosticsScreen extends StatefulWidget {
  const NotificationDiagnosticsScreen({super.key});

  @override
  State<NotificationDiagnosticsScreen> createState() =>
      _NotificationDiagnosticsScreenState();
}

class _NotificationDiagnosticsScreenState
    extends State<NotificationDiagnosticsScreen> {
  String? _lastError;
  bool _sendingTest = false;
  bool _stepMarked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_stepMarked) return;
    _stepMarked = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AppStateScope.of(
        context,
      ).markFirstStepComplete(AppState.firstStepNotifications);
    });
  }

  Future<void> _open(Future<void> Function() action) async {
    setState(() => _lastError = null);
    try {
      await action();
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() => _lastError = e.message ?? e.code);
    } catch (e) {
      if (!mounted) return;
      setState(() => _lastError = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: const SettingsSectionBackButton(),
        title: Text(context.tr('Уведомления')),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              context.tr('Проверка надёжности'),
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              context.tr(
                'Если уведомления не приходят, проверьте системное разрешение, звук, вибрацию и ограничения батареи для todoLife.',
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  FutureBuilder<bool?>(
                    future: appState.notificationsEnabled(),
                    builder: (context, snapshot) {
                      final enabled = snapshot.data;
                      final label = enabled == null
                          ? context.tr('Статус разрешений недоступен')
                          : enabled
                          ? context.tr('Уведомления разрешены')
                          : context.tr('Уведомления выключены');
                      return ListTile(
                        leading: Icon(
                          enabled == false
                              ? Icons.notifications_off_outlined
                              : Icons.check_circle_outline,
                        ),
                        title: Text(label),
                        subtitle: Text(
                          context.tr(
                            'На Android 13+ разрешение нужно выдать отдельно.',
                          ),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.notifications_active_outlined),
                    title: Text(context.tr('Системные уведомления')),
                    subtitle: Text(
                      context.tr(
                        'Откройте настройки уведомлений приложения и убедитесь, что они разрешены.',
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () =>
                        _open(AndroidSystemSettings.openNotificationSettings),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.battery_saver_outlined),
                    title: Text(context.tr('Батарея и фоновые ограничения')),
                    subtitle: Text(
                      context.tr(
                        'Проверьте, что система не ограничивает работу приложения в фоне.',
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _open(AndroidSystemSettings.openAppSettings),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ListenableBuilder(
              listenable: appState,
              builder: (context, _) {
                return Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Text(
                          context.tr('Стиль оповещений'),
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: Text(
                          context.tr(
                            'Задаёт звук и вибрацию для напоминаний о событиях и остальных уведомлений приложения.',
                          ),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      for (var i = 0;
                          i < NotificationAlertStyle.values.length;
                          i++) ...[
                        if (i > 0) const Divider(height: 1),
                        ListTile(
                          leading: Icon(
                            appState.notificationAlertStyle ==
                                    NotificationAlertStyle.values[i]
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off_outlined,
                          ),
                          title: Text(
                            _alertStyleLabel(
                              context,
                              NotificationAlertStyle.values[i],
                            ),
                          ),
                          onTap: () {
                            appState.setNotificationAlertStyle(
                              NotificationAlertStyle.values[i],
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _sendingTest
                  ? null
                  : () async {
                      setState(() => _sendingTest = true);
                      try {
                        await appState.showTestNotification();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              context.tr('Тестовое уведомление отправлено'),
                            ),
                          ),
                        );
                      } finally {
                        if (mounted) setState(() => _sendingTest = false);
                      }
                    },
              icon: _sendingTest
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_outlined),
              label: Text(context.tr('Проверить уведомление')),
            ),
            if (_lastError != null) ...[
              const SizedBox(height: 16),
              Text(
                '${context.tr('Не удалось открыть системный экран:')} $_lastError',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String _alertStyleLabel(BuildContext context, NotificationAlertStyle s) {
  switch (s) {
    case NotificationAlertStyle.vibrationOnly:
      return context.tr('Только вибрация');
    case NotificationAlertStyle.vibrationAndSound:
      return context.tr('Вибрация и звук');
    case NotificationAlertStyle.soundOnly:
      return context.tr('Только звук');
    case NotificationAlertStyle.systemDefault:
      return context.tr('Как в системе');
  }
}
