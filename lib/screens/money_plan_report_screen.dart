import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/database_provider.dart';
import '../models/money_plan_models.dart';

class MoneyPlanReportScreen extends StatefulWidget {
  const MoneyPlanReportScreen({super.key});
  static const name = '/money_plan_report';

  @override
  State<MoneyPlanReportScreen> createState() => _MoneyPlanReportScreenState();
}

class _MoneyPlanReportScreenState extends State<MoneyPlanReportScreen> {
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  MoneyPlanSettings? plan;
  double expenses = 0;
  double mpesaIncome = 0;
  List<SavingsTransaction> savings = [];
  bool loading = true;
  int _refreshRequest = 0;
  final money = NumberFormat.currency(locale: 'en_KE', symbol: 'KSh ');
  DatabaseProvider get db => context.read<DatabaseProvider>();

  bool get hasMonthlyRecords =>
      expenses != 0 || mpesaIncome != 0 || savings.isNotEmpty;

  double get reportMonthlyIncome =>
      hasMonthlyRecords ? (plan?.monthlyIncome ?? 0) + mpesaIncome : 0;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final value = await db.getMoneyPlanSettings();
    if (!mounted) return;
    setState(() => plan = value);
    await refresh();
  }

  Future<void> refresh() async {
    final request = ++_refreshRequest;
    final requestedMonth = month;
    final values = await Future.wait<dynamic>([
      db.getMonthlyExpenseTotal(requestedMonth),
      db.getSavingsTransactions(requestedMonth),
      db.getMonthlyIncomeTotal(requestedMonth),
    ]);
    if (!mounted || request != _refreshRequest || month != requestedMonth) {
      return;
    }
    setState(() {
      expenses = values[0] as double;
      savings = values[1] as List<SavingsTransaction>;
      mpesaIncome = values[2] as double;
      loading = false;
    });
  }

  Future<void> changeMonth(int offset) async {
    if (mounted) {
      setState(() => month = DateTime(month.year, month.month + offset));
    }
    await refresh();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (plan == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Monthly report')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Set up your money plan to view reports.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Back to money plan'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final actualSavings = savings.fold<double>(0, (s, e) => s + e.amount);
    final monthLabel = DateFormat('MMMM yyyy').format(month);

    return Scaffold(
      appBar: AppBar(title: const Text('Monthly report')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () => changeMonth(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              Text(
                monthLabel,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              IconButton(
                onPressed: () => changeMonth(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (!hasMonthlyRecords)
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Text(
                  'No income, expenses, or savings were recorded for $monthLabel.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          if (!hasMonthlyRecords) const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  row('Monthly income', reportMonthlyIncome),
                  row('M-Pesa income', mpesaIncome),
                  row('Total expenses', expenses),
                  row('Actual savings', actualSavings),
                  row(
                    'Unspent balance',
                    reportMonthlyIncome - expenses - actualSavings,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Savings targets',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          reportSaving(MoneyPlanBucket.emergency),
          const SizedBox(height: 12),
          Text(
            'This report distinguishes actual contributions from unspent money.',
            style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget row(String label, double value) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            Expanded(flex: 5, child: Text(label)),
            Expanded(
              flex: 4,
              child: Text(
                money.format(value),
                textAlign: TextAlign.left,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      );

  Widget reportSaving(MoneyPlanBucket bucket) {
    final target = reportMonthlyIncome * (plan!.percentages[bucket] ?? 0) / 100;
    final actual = savings
        .where((e) => e.bucket == bucket)
        .fold<double>(0, (s, e) => s + e.amount);
    final remaining = (target - actual).clamp(0.0, double.infinity).toDouble();
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(bucket.label,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            row('Target', target),
            row('Actual contributions', actual),
            row('Remaining', remaining),
          ],
        ),
      ),
    );
  }
}
