import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_strings.dart';
import '../../scope/app_state_scope.dart';
import 'settings_section_back_button.dart';

class FirstStepsScreen extends StatelessWidget {
  const FirstStepsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final steps = appState.pendingFirstSteps;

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
            const SizedBox(height: 8),
            Text(
              context.tr(
                'Быстрый старт можно пропустить и исследовать приложение самостоятельно. Вернуться к нему можно позже: Настройки → Первые шаги.',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            if (steps.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(Icons.verified_outlined, size: 42),
                      const SizedBox(height: 12),
                      Text(
                        context.tr(
                          'Вы уже ознакомились с основными возможностями todoLife.',
                        ),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        context.tr(
                          'Можно сбросить обучение и пройти быстрый старт заново.',
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () async {
                          await appState.resetFirstStepsTraining();
                        },
                        child: Text(context.tr('Начать обучение заново')),
                      ),
                    ],
                  ),
                ),
              )
            else
              Card(
                child: Column(
                  children: [
                    for (final step in steps)
                      ListTile(
                        leading: const Icon(Icons.radio_button_unchecked),
                        title: Text(context.tr(step.titleKey)),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          appState.startFirstStepTraining(step.id);
                          context.go(step.route);
                        },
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
