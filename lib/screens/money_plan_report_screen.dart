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
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final value = await db.getMoneyPlanSettings();
    if (!mounted) return;
    plan = value;
    await refresh();
  }

  Future<void> refresh() async {
    final request = ++_refreshRequest;
    final requestedMonth = month;
    final values = await Future.wait<dynamic>([
      db.getMonthlyExpenseTotal(requestedMonth),
      db.getSavingsTransactions(requestedMonth),
      db.getMonthlyIncomeTotal(requestedMonth)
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
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text('Set up your money plan to view reports.',
                        textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Back to money plan'))
                  ]))));
    }
    final actualSavings = savings.fold<double>(0, (s, e) => s + e.amount);
    return Scaffold(
        appBar: AppBar(title: const Text('Monthly report')),
        body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
            children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                IconButton(
                    onPressed: () async {
                      setState(
                          () => month = DateTime(month.year, month.month - 1));
                      await refresh();
                    },
                    icon: const Icon(Icons.chevron_left)),
                Text(DateFormat('MMMM yyyy').format(month),
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                IconButton(
                    onPressed: () async {
                      setState(
                          () => month = DateTime(month.year, month.month + 1));
                      await refresh();
                    },
                    icon: const Icon(Icons.chevron_right))
              ]),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(children: [
                      row('Planned monthly income', plan!.monthlyIncome),
                      row('M-Pesa income', mpesaIncome),
                      row('Total expenses', expenses),
                      row('Actual savings', actualSavings),
                      row(
                          'Unspent balance',
                          plan!.monthlyIncome +
                              mpesaIncome -
                              expenses -
                              actualSavings)
                    ])),
              ),
              const SizedBox(height: 24),
              const Text('Savings targets',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              reportSaving(MoneyPlanBucket.retirement),
              reportSaving(MoneyPlanBucket.emergency),
              const SizedBox(height: 12),
              const Text(
                  'This report distinguishes actual contributions from unspent money.',
                  style: TextStyle(color: Colors.grey))
            ]));
  }

  Widget row(String label, double value) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            Expanded(
              flex: 5,
              child: Text(label),
            ),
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
    final target = plan!.allocationFor(bucket);
    final actual = savings
        .where((e) => e.bucket == bucket)
        .fold<double>(0, (s, e) => s + e.amount);
    final remaining =
        (target - actual).clamp(0.0, double.infinity).toDouble();
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              bucket.label,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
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
