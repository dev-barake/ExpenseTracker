enum IncomeFrequency { weekly, biweekly, monthly }

enum MoneyPlanBucket { mustHaves, retirement, emergency, lifestyle }

extension IncomeFrequencyLabel on IncomeFrequency {
  String get value => name;
  String get label => switch (this) {
        IncomeFrequency.weekly => 'Weekly',
        IncomeFrequency.biweekly => 'Biweekly',
        IncomeFrequency.monthly => 'Monthly',
      };

  static IncomeFrequency fromValue(String? value) =>
      IncomeFrequency.values.firstWhere((e) => e.name == value,
          orElse: () => IncomeFrequency.monthly);
}

extension MoneyPlanBucketLabel on MoneyPlanBucket {
  String get value => name;
  String get label => switch (this) {
        MoneyPlanBucket.mustHaves => 'Must-haves',
        MoneyPlanBucket.retirement => 'Retirement savings',
        MoneyPlanBucket.emergency => 'Emergency savings',
        MoneyPlanBucket.lifestyle => 'Lifestyle wants',
      };
}

class MoneyPlanSettings {
  final double income;
  final IncomeFrequency frequency;
  final Map<MoneyPlanBucket, double> percentages;
  final String rollover;

  const MoneyPlanSettings(
      {required this.income,
      required this.frequency,
      required this.percentages,
      required this.rollover});

  double get monthlyIncome => switch (frequency) {
        IncomeFrequency.weekly => income * 52 / 12,
        IncomeFrequency.biweekly => income * 26 / 12,
        IncomeFrequency.monthly => income,
      };

  double allocationFor(MoneyPlanBucket bucket) =>
      monthlyIncome * (percentages[bucket] ?? 0) / 100;
}

class SavingsTransaction {
  final int? id;
  final double amount;
  final MoneyPlanBucket bucket;
  final DateTime date;
  final int? goalId;
  final String description;

  const SavingsTransaction(
      {this.id,
      required this.amount,
      required this.bucket,
      required this.date,
      this.description = "",
      this.goalId});
}

class SavingsGoal {
  final int? id;
  final String name;
  final double targetAmount;
  final DateTime targetDate;
  final String description;
  final double savedAmount;

  const SavingsGoal(
      {this.id,
      required this.name,
      required this.targetAmount,
      required this.targetDate,
      this.description = '',
      this.savedAmount = 0});

  double get progress =>
      targetAmount <= 0 ? 0 : (savedAmount / targetAmount).clamp(0.0, 1.0);

  double get monthlyNeeded {
    final months = (targetDate.year - DateTime.now().year) * 12 +
        targetDate.month -
        DateTime.now().month;
    final remaining = (targetAmount - savedAmount).clamp(0, double.infinity);
    return months <= 0 ? remaining.toDouble() : (remaining / months).toDouble();
  }
}
