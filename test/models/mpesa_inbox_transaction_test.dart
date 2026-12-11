import 'package:flutter_test/flutter_test.dart';
import 'package:expense_tracker_app/models/mpesa_inbox_transaction.dart';

MpesaPendingTransaction transaction({
  required String message,
  String direction = 'received',
}) {
  return MpesaPendingTransaction(
    reference: 'ABC12345678',
    amount: 100,
    date: DateTime(2026, 12, 7),
    direction: direction,
    sender: 'MPESA',
    message: message,
  );
}

void main() {
  group('M-Pesa transaction message filtering', () {
    test('includes incoming money messages', () {
      expect(
        transaction(message: 'You have received KSh 100.00')
            .isRelevantTransactionMessage,
        isTrue,
      );
    });

    test('includes outgoing payment messages', () {
      expect(
        transaction(
          message: 'Confirmed. KSh 100.00 sent to Jane.',
          direction: 'sent',
        ).isRelevantTransactionMessage,
        isTrue,
      );
    });

    test('excludes a sent message classified as incoming', () {
      expect(
        transaction(
          message: 'You have received KSh 100.00',
          direction: 'sent',
        ).isRelevantTransactionMessage,
        isFalse,
      );
    });

    test('excludes balance messages', () {
      expect(
        transaction(
          message: 'Your M-PESA balance is KSh 1,000.00',
        ).isRelevantTransactionMessage,
        isFalse,
      );
    });

    test('excludes unrelated M-Pesa messages', () {
      expect(
        transaction(
          message: 'Your M-PESA account is active.',
        ).isRelevantTransactionMessage,
        isFalse,
      );
    });
  });
}
