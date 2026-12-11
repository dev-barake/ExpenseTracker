import 'package:flutter/services.dart';
import '../models/mpesa_inbox_transaction.dart';

class MpesaSmsService {
  static const _channel = MethodChannel('expense_tracker_app/mpesa_sms');
  static Future<bool> get isSupported async =>
      (await _channel.invokeMethod<bool>('isSupported')) ?? false;
  static Future<bool> get hasPermission async =>
      (await _channel.invokeMethod<bool>("hasPermission")) ?? false;
  static Future<bool> requestPermission() async =>
      (await _channel.invokeMethod<bool>('requestPermission')) ?? false;
  static Future<List<MpesaPendingTransaction>> pending() async {
    final values =
        await _channel.invokeMethod<List<dynamic>>('getPendingTransactions') ??
            [];
    return _parseTransactions(values);
  }

  static Future<List<MpesaPendingTransaction>> history(int months) async {
    final values = await _channel.invokeMethod<List<dynamic>>(
          'getHistoricalTransactions',
          {'months': months},
        ) ??
        [];
    return _parseTransactions(values);
  }

  static List<MpesaPendingTransaction> _parseTransactions(
    List<dynamic> values,
  ) {
    return values
        .map(
          (value) => MpesaPendingTransaction.fromMap(
            Map<dynamic, dynamic>.from(value as Map),
          ),
        )
        .toList();
  }

  static Future<void> markProcessed(String reference) =>
      _channel.invokeMethod('markProcessed', {'reference': reference});
}
