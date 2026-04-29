import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_strings.dart';
import '../../../models/deposit_calc.dart';
import '../../../models/finance_drafts.dart';
import '../../formatters/thousands_separator_input_formatter.dart';
import '../../scope/app_state_scope.dart';

class DepositCalculatorScreen extends StatefulWidget {
  const DepositCalculatorScreen({super.key});

  @override
  State<DepositCalculatorScreen> createState() =>
      _DepositCalculatorScreenState();
}

class _DepositCalculatorScreenState extends State<DepositCalculatorScreen> {
  final _p = TextEditingController();
  final _r = TextEditingController();
  final _t = TextEditingController();

  DepositTermUnit _unit = DepositTermUnit.months;
  bool _initialized = false;
  final _money = NumberFormat('#,##0.00', 'ru_RU');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    final draft = AppStateScope.of(context).depositCalculatorDraft;
    _p.text = draft.principal == 0 ? '' : _fmtInput(draft.principal);
    _r.text = draft.ratePercentPerYear == 0
        ? ''
        : _fmtInput(draft.ratePercentPerYear);
    _t.text = draft.termValue == 0 ? '' : _fmtInput(draft.termValue);
    _unit = draft.termUnit;
    _initialized = true;
  }

  @override
  void dispose() {
    _p.dispose();
    _r.dispose();
    _t.dispose();
    super.dispose();
  }

  double _parse(String s) {
    final normalized = s
        .replaceAll(RegExp(r'[\s\u00A0]'), '')
        .replaceAll(',', '.')
        .trim();
    return double.tryParse(normalized) ?? 0;
  }

  String _fmtMoney(double v) => _money.format(v);

  String _fmtInput(num value) {
    final text = value.toStringAsFixed(value % 1 == 0 ? 0 : 2);
    return text.replaceAll('.', ',');
  }

  Future<void> _persistDraft() async {
    await AppStateScope.of(context).updateDepositCalculatorDraft(
      DepositCalculatorDraft(
        principal: _parse(_p.text),
        ratePercentPerYear: _parse(_r.text),
        termValue: _parse(_t.text),
        termUnit: _unit,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final principal = _parse(_p.text);
    final rate = _parse(_r.text);
    final term = _parse(_t.text);
    final input = DepositInput(
      principal: principal,
      ratePercentPerYear: rate,
      termValue: term,
      termUnit: _unit,
      compoundsPerYear: 12,
    );
    final res = calculateDeposit(input);
    final error = (principal < 0 || rate < 0 || term < 0)
        ? context.tr('Значения не могут быть отрицательными.')
        : null;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text(
            context.tr('Депозитный калькулятор'),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _p,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9\\s\\u00A0\\.,]')),
              ThousandsSeparatorInputFormatter(),
            ],
            decoration: InputDecoration(
              labelText: context.tr('Сумма вклада'),
              border: const OutlineInputBorder(),
            ),
            onChanged: (_) async {
              await _persistDraft();
              if (mounted) setState(() {});
            },
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _r,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9\\.,]')),
            ],
            decoration: InputDecoration(
              labelText: context.tr('Ставка, % годовых'),
              border: const OutlineInputBorder(),
            ),
            onChanged: (_) async {
              await _persistDraft();
              if (mounted) setState(() {});
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _t,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9\\.,]')),
                  ],
                  decoration: InputDecoration(
                    labelText: context.tr('Срок'),
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (_) async {
                    await _persistDraft();
                    if (mounted) setState(() {});
                  },
                ),
              ),
              const SizedBox(width: 12),
              DropdownButton<DepositTermUnit>(
                value: _unit,
                items: [
                  DropdownMenuItem(
                    value: DepositTermUnit.months,
                    child: Text(context.tr('мес')),
                  ),
                  DropdownMenuItem(
                    value: DepositTermUnit.years,
                    child: Text(context.tr('лет')),
                  ),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  setState(() => _unit = v);
                  _persistDraft();
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${context.tr('Итоговая сумма:')} ${_fmtMoney(res.total)}',
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${context.tr('Чистая прибыль:')} ${_fmtMoney(res.profit)}',
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.tr('Капитализация: 12 раз в год'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
