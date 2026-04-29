import 'deposit_calc.dart';

class DepositCalculatorDraft {
  const DepositCalculatorDraft({
    required this.principal,
    required this.ratePercentPerYear,
    required this.termValue,
    required this.termUnit,
  });

  static const empty = DepositCalculatorDraft(
    principal: 0,
    ratePercentPerYear: 0,
    termValue: 0,
    termUnit: DepositTermUnit.months,
  );

  final double principal;
  final double ratePercentPerYear;
  final double termValue;
  final DepositTermUnit termUnit;

  Map<String, Object?> toJson() => {
    'principal': principal,
    'ratePercentPerYear': ratePercentPerYear,
    'termValue': termValue,
    'termUnit': termUnit.name,
  };

  static DepositCalculatorDraft fromJson(Map<String, Object?> json) {
    final rawTermUnit = json['termUnit'];
    final termUnit = switch (rawTermUnit) {
      'years' => DepositTermUnit.years,
      _ => DepositTermUnit.months,
    };
    return DepositCalculatorDraft(
      principal: _num(json['principal']),
      ratePercentPerYear: _num(json['ratePercentPerYear']),
      termValue: _num(json['termValue']),
      termUnit: termUnit,
    );
  }
}

class SavingsPlanDraft {
  const SavingsPlanDraft({
    required this.goal,
    required this.alreadySaved,
    required this.months,
    required this.annualRatePercent,
  });

  static const empty = SavingsPlanDraft(
    goal: 0,
    alreadySaved: 0,
    months: 0,
    annualRatePercent: 0,
  );

  final double goal;
  final double alreadySaved;
  final int months;
  final double annualRatePercent;

  Map<String, Object?> toJson() => {
    'goal': goal,
    'alreadySaved': alreadySaved,
    'months': months,
    'annualRatePercent': annualRatePercent,
  };

  static SavingsPlanDraft fromJson(Map<String, Object?> json) {
    return SavingsPlanDraft(
      goal: _num(json['goal']),
      alreadySaved: _num(json['alreadySaved']),
      months: _num(json['months']).toInt(),
      annualRatePercent: _num(json['annualRatePercent']),
    );
  }
}

double _num(Object? value) => value is num ? value.toDouble() : 0;
