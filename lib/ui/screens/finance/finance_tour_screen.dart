import 'package:flutter/material.dart';

import '../../../l10n/app_strings.dart';
import 'finance_intro_layout.dart';

/// Экскурс по возможностям вкладок «Средства» и «Калькулятор вклада».
class FinanceTourScreen extends StatelessWidget {
  const FinanceTourScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final points = [
      (
        Icons.savings_outlined,
        context.tr(
          'Вкладка «Средства»: введите общую сумму в поле сверху и распределите её по категориям (обязательные и дополнительные).',
        ),
      ),
      (
        Icons.percent_outlined,
        context.tr(
          'Суммы по категориям можно ввести вручную или подставить процентными подсказками (чипы с долями).',
        ),
      ),
      (
        Icons.bookmark_outline,
        context.tr(
          'Сохраняйте снимки бюджета в список и удаляйте ненужные; кнопка «Сбросить значения» обнуляет черновик в полях.',
        ),
      ),
      (
        Icons.task_alt_outlined,
        context.tr(
          'После «Сохранить» поля на экране очищаются, сохранённый бюджет остаётся в списке ниже.',
        ),
      ),
      (
        Icons.playlist_add_outlined,
        context.tr(
          'При необходимости добавьте свою категорию с названием и суммой.',
        ),
      ),
      (
        Icons.calculate_outlined,
        context.tr(
          'Вкладка «Калькулятор вклада»: укажите сумму, годовую ставку и срок в месяцах или годах.',
        ),
      ),
      (
        Icons.trending_up_outlined,
        context.tr(
          'Сложные проценты: показываются итоговая сумма и чистая прибыль.',
        ),
      ),
      (
        Icons.restore_outlined,
        context.tr(
          'Черновик полей калькулятора сохраняется на устройстве между запусками.',
        ),
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Экскурс по финансам'))),
      body: FinanceIntroCard(
        heroIcon: Icons.explore_outlined,
        headline: context.tr('Возможности раздела «Финансы»'),
        subtitle: context.tr(
          'Две вкладки — «Средства» и «Калькулятор вклада». Краткий обзор перед работой с цифрами; данные остаются на устройстве.',
        ),
        points: points,
        footer: context.tr(
          'Этот экскурс можно снова открыть в разделе «Конфиденциальность».',
        ),
        acceptLabel: context.tr('Понятно'),
        onAccepted: () => Navigator.of(context).pop(),
      ),
    );
  }
}
