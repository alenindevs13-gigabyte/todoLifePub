import 'package:flutter/material.dart';

import '../../../l10n/app_strings.dart';
import 'finance_intro_layout.dart';

class FinancePrivacyIntroScreen extends StatelessWidget {
  const FinancePrivacyIntroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final points = [
      (
        Icons.phone_android_outlined,
        context.tr(
          'Данные финансового раздела хранятся на вашем устройстве.',
        ),
      ),
      (
        Icons.cloud_off_outlined,
        context.tr(
          'Мы не отправляем суммы, категории и расчёты на сервер без вашего явного действия.',
        ),
      ),
      (
        Icons.verified_user_outlined,
        context.tr(
          'На поддерживаемых устройствах финансовые данные сохраняются в защищённом хранилище системы.',
        ),
      ),
      (
        Icons.lock_outline,
        context.tr(
          'Для дополнительной защиты можно включить PIN или биометрию в настройках.',
        ),
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Как защищены финансы'))),
      body: FinanceIntroCard(
        headline: context.tr('Финансы под вашей защитой'),
        subtitle: context.tr(
          'Перед началом коротко расскажем, как todoLife относится к финансовым данным.',
        ),
        points: points,
        footer: context.tr(
          'Это короткое объяснение можно открыть позже в разделе Конфиденциальность.',
        ),
        acceptLabel: context.tr('Понятно'),
        onAccepted: () => Navigator.of(context).pop(),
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
    final points = [
      (
        Icons.phone_android_outlined,
        context.tr(
          'Данные финансового раздела хранятся на вашем устройстве.',
        ),
      ),
      (
        Icons.cloud_off_outlined,
        context.tr(
          'Мы не отправляем суммы, категории и расчёты на сервер без вашего явного действия.',
        ),
      ),
      (
        Icons.verified_user_outlined,
        context.tr(
          'На поддерживаемых устройствах финансовые данные сохраняются в защищённом хранилище системы.',
        ),
      ),
      (
        Icons.lock_outline,
        context.tr(
          'Для дополнительной защиты можно включить PIN или биометрию в настройках.',
        ),
      ),
    ];

    return FinanceIntroCard(
      headline: context.tr('Финансы под вашей защитой'),
      subtitle: context.tr(
        'Перед началом коротко расскажем, как todoLife относится к финансовым данным.',
      ),
      points: points,
      footer: context.tr(
        'Это короткое объяснение можно открыть позже в разделе Конфиденциальность.',
      ),
      acceptLabel: acceptLabel,
      onAccepted: onAccepted,
      onDetails: onDetails,
    );
  }
}
