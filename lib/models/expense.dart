class Expense {
  final int id; //unique if for every expense
  final String title; //what we are spending on
  final double amount; //how much we have spent
  final DateTime date; //date spent

  final String category; //category of the thing we spendng on

  //constractor
  Expense({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.category,
  });

  //Expense to 'map
  Map<String, dynamic> toMap() => {
        //id will generate automatically
        'title': title,
        'amount': amount.toString(),
        'date': date.toIso8601String(),
        'category': category,
      };

  // 'Map' to 'Expense'
  factory Expense.fromString(Map<String, dynamic> value) {
    final rawId = value['id'];
    final rawAmount = value['amount'];
    final rawDate = value['date'];
    return Expense(
        id: rawId is num ? rawId.toInt() : int.tryParse('$rawId') ?? 0,
        title: value['title']?.toString() ?? 'Untitled expense',
        amount: rawAmount is num
            ? rawAmount.toDouble()
            : double.tryParse('$rawAmount') ?? 0,
        date: rawDate is DateTime
            ? rawDate
            : DateTime.tryParse('$rawDate') ??
                DateTime.fromMillisecondsSinceEpoch(0),
        category: value['category']?.toString() ?? 'Other expenses');
  }
}
