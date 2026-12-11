class MpesaPendingTransaction {
  final String reference;
  final double amount;
  final DateTime date;
  final String direction;
  final String sender;
  final String message;
  final String status;
  final String? allocation;

  const MpesaPendingTransaction({
    required this.reference,
    required this.amount,
    required this.date,
    required this.direction,
    required this.sender,
    this.message = '',
    this.status = 'pending',
    this.allocation,
  });

  bool get isRelevantTransactionMessage {
    if (message.trim().isEmpty ||
        (direction != 'received' && direction != 'sent')) {
      return false;
    }
    final incoming = RegExp(
      r"\b(?:you|i)\s+(?:(?:have|has|ve)\s+)?received\b|"
      r"\breceived\s+money\b|\bcredited\b|\bdeposit(?:ed)?\b",
      caseSensitive: false,
    );
    final outgoing = RegExp(
      r"\b(?:you\s+)?(?:have\s+)?sent\b|\bsent\s+to\b|"
      r"\bpaid\s+to\b|\b(?:buy|bought)\s+goods\b|\bpaybill\b|"
      r"\b(?:withdraw|withdrew|airtime|transferred|transfer)\b|"
      r"\bpayment\s+to\b",
      caseSensitive: false,
    );
    return direction == 'received'
        ? incoming.hasMatch(message)
        : outgoing.hasMatch(message);
  }

  bool get isReceivedMoneyMessage =>
      direction == 'received' && isRelevantTransactionMessage;

  factory MpesaPendingTransaction.fromMap(Map<dynamic, dynamic> map) {
    final rawAmount = map['amount'];
    final parsedAmount =
        rawAmount is num ? rawAmount.toDouble() : double.tryParse('$rawAmount');
    final rawDate = map['date'];
    final parsedDate =
        rawDate is DateTime ? rawDate : DateTime.tryParse('${map['date']}');
    return MpesaPendingTransaction(
      reference: '${map['reference']}',
      amount: parsedAmount != null && parsedAmount.isFinite ? parsedAmount : 0,
      date: parsedDate ?? DateTime.fromMillisecondsSinceEpoch(0),
      direction: map['direction']?.toString() ?? 'unknown',
      sender: map['sender']?.toString() ?? 'Safaricom',
      message: map['message']?.toString() ?? '',
      status: map['status']?.toString() ?? 'pending',
      allocation: map['allocation']?.toString(),
    );
  }

  Map<String, dynamic> toMap() => {
        'reference': reference,
        'amount': amount,
        'date': date.toIso8601String(),
        'direction': direction,
        'sender': sender,
        'message': message,
      };
}
