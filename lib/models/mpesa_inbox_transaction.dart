class MpesaPendingTransaction {
  final String reference;
  final double amount;
  final DateTime date;
  final String direction;
  final String sender;

  const MpesaPendingTransaction(
      {required this.reference,
      required this.amount,
      required this.date,
      required this.direction,
      required this.sender});

  factory MpesaPendingTransaction.fromMap(Map<dynamic, dynamic> map) {
    final rawAmount = map['amount'];
    final parsedAmount =
        rawAmount is num ? rawAmount.toDouble() : double.tryParse('$rawAmount');
    final rawDate = map['date'];
    final parsedDate =
        rawDate is DateTime ? rawDate : DateTime.tryParse('${map['date']}');
    return MpesaPendingTransaction(
        reference: '${map['reference']}',
        amount:
            parsedAmount != null && parsedAmount.isFinite ? parsedAmount : 0,
        date: parsedDate ?? DateTime.fromMillisecondsSinceEpoch(0),
        direction: map['direction']?.toString() ?? 'unknown',
        sender: map['sender']?.toString() ?? 'Safaricom');
  }

  Map<String, dynamic> toMap() => {
        'reference': reference,
        'amount': amount,
        'date': date.toIso8601String(),
        'direction': direction,
        'sender': sender
      };
}
