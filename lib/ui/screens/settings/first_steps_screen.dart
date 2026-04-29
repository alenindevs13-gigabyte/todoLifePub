import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_strings.dart';
import 'settings_section_back_button.dart';

class FirstStepsScreen extends StatelessWidget {
  const FirstStepsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const steps = [
      ('Создайте первую ежедневную задачу', '/tasks?kind=daily'),
      ('Добавьте событие в календарь', '/calendar'),
      ('Создайте привычку в календаре', '/calendar'),
      ('Настройте раздел финансов', '/finance'),
      ('Проверьте уведомления', '/settings/notifications'),
      ('Включите PIN или биометрию', '/settings/privacy'),
    ];

    return Scaffold(
      appBar: AppBar(
        leading: const SettingsSectionBackButton(),
        title: Text(context.tr('Первые шаги')),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              context.tr('Быстрый старт'),
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              context.tr(
                'Этот список помогает пройти основные разделы приложения после обучения.',
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  for (final step in steps)
                    ListTile(
                      leading: const Icon(Icons.radio_button_unchecked),
                      title: Text(context.tr(step.$1)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.go(step.$2),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
