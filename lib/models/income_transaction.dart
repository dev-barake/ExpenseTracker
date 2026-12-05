class IncomeTransaction {
  final int? id;
  final double amount;
  final DateTime date;
  final String description;
  final String? reference;

  const IncomeTransaction({
    this.id,
    required this.amount,
    required this.date,
    required this.description,
    this.reference,
  });
}
