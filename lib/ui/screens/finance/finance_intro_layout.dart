import 'package:flutter/material.dart';

import '../../../l10n/app_strings.dart';

/// Общая вёрстка «карточка-экскурс» для раздела Финансы (защита данных, обзор функций).
class FinanceIntroCard extends StatelessWidget {
  const FinanceIntroCard({
    super.key,
    this.heroIcon = Icons.account_balance_wallet_outlined,
    required this.headline,
    required this.subtitle,
    required this.points,
    required this.footer,
    required this.acceptLabel,
    required this.onAccepted,
    this.onDetails,
    this.detailsButtonLabel,
  });

  final IconData heroIcon;
  final String headline;
  final String subtitle;
  final List<(IconData icon, String text)> points;
  final String footer;
  final String acceptLabel;
  final VoidCallback onAccepted;
  final VoidCallback? onDetails;
  final String? detailsButtonLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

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
                            heroIcon,
                            size: 48,
                            color: scheme.primary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            headline,
                            style: theme.textTheme.headlineSmall,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            subtitle,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          for (final point in points) ...[
                            FinanceIntroPoint(
                              icon: point.$1,
                              text: point.$2,
                            ),
                            const SizedBox(height: 12),
                          ],
                          Text(
                            footer,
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
                      child: Text(
                        detailsButtonLabel ??
                            context.tr('Подробнее о конфиденциальности'),
                      ),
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

class FinanceIntroPoint extends StatelessWidget {
  const FinanceIntroPoint({super.key, required this.icon, required this.text});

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
