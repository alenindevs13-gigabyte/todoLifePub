import 'package:flutter/material.dart';

import '../../../l10n/app_strings.dart';

class FinancePrivacyIntroScreen extends StatelessWidget {
  const FinancePrivacyIntroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(title: Text(context.tr('Как защищены финансы'))),
        body: FinancePrivacyIntroCard(
          acceptLabel: context.tr('Понятно'),
          onAccepted: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }
}

class FinancePrivacyIntroCard extends StatelessWidget {
  const FinancePrivacyIntroCard({
    super.key,
    required this.acceptLabel,
    required this.onAccepted,
    this.onDetails,
  });

  final String acceptLabel;
  final VoidCallback onAccepted;
  final VoidCallback? onDetails;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final points = [
      (
        icon: Icons.phone_android_outlined,
        text: context.tr(
          'Данные финансового раздела хранятся на вашем устройстве.',
        ),
      ),
      (
        icon: Icons.cloud_off_outlined,
        text: context.tr(
          'Мы не отправляем суммы, категории и расчёты на сервер без вашего явного действия.',
        ),
      ),
      (
        icon: Icons.verified_user_outlined,
        text: context.tr(
          'На поддерживаемых устройствах финансовые данные сохраняются в защищённом хранилище системы.',
        ),
      ),
      (
        icon: Icons.lock_outline,
        text: context.tr(
          'Для дополнительной защиты можно включить PIN или биометрию в настройках.',
        ),
      ),
    ];

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 48,
                            color: scheme.primary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            context.tr('Финансы под вашей защитой'),
                            style: theme.textTheme.headlineSmall,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            context.tr(
                              'Перед началом коротко расскажем, как todoLife относится к финансовым данным.',
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          for (final point in points) ...[
                            _FinancePrivacyPoint(
                              icon: point.icon,
                              text: point.text,
                            ),
                            const SizedBox(height: 12),
                          ],
                          Text(
                            context.tr(
                              'Это короткое объяснение можно открыть позже в разделе Конфиденциальность.',
                            ),
                            style: theme.textTheme.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilledButton(onPressed: onAccepted, child: Text(acceptLabel)),
                  if (onDetails != null) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: onDetails,
                      child: Text(context.tr('Подробнее о конфиденциальности')),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FinancePrivacyPoint extends StatelessWidget {
  const _FinancePrivacyPoint({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: scheme.primary),
        const SizedBox(width: 12),
        Expanded(child: Text(text)),
      ],
    );
  }
}
