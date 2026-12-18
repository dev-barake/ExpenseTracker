import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/database_provider.dart';
import '../models/expense.dart';
import '../models/money_plan_models.dart';
import '../theme/app_theme.dart';
import '../widgets/expense_form.dart';
import 'all_expenses.dart';
import 'category_screen.dart';
import 'money_plan_screen.dart';
import 'money_plan_report_screen.dart';
import 'mpesa_transactions_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  static const name = '/home';
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Expense> expenses = [];
  MoneyPlanSettings? plan;
  double mpesaIncome = 0;
  bool loading = true;
  int _loadRequest = 0;
  final currency = NumberFormat.currency(locale: 'en_KE', symbol: 'KSh ');
  DatabaseProvider get db => context.read<DatabaseProvider>();

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final request = ++_loadRequest;
    final now = DateTime.now();
    final month = DateTime(now.year, now.month);
    final values = await Future.wait<dynamic>([
      db.fetchAllExpenses(),
      db.getMoneyPlanSettings(month),
      db.getMonthlyIncomeTotal(month),
    ]);
    if (!mounted || request != _loadRequest) return;
    setState(() {
      expenses = values[0] as List<Expense>;
      plan = values[1] as MoneyPlanSettings?;
      mpesaIncome = values[2] as double;
      loading = false;
    });
  }

  Future<void> open(String route) async {
    await Navigator.pushNamed(context, route);
    await load();
  }

  double get monthExpenses {
    final now = DateTime.now();
    return expenses
        .where((e) => e.date.year == now.year && e.date.month == now.month)
        .fold(0, (s, e) => s + e.amount);
  }

  double get todayExpenses {
    final now = DateTime.now();
    return expenses
        .where((e) =>
            e.date.year == now.year &&
            e.date.month == now.month &&
            e.date.day == now.day)
        .fold(0, (s, e) => s + e.amount);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
        body: SafeArea(
            child: RefreshIndicator(
                onRefresh: load,
                child: CustomScrollView(slivers: [
                  SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                      sliver: SliverToBoxAdapter(child: _header(colors))),
                  SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
                      sliver: SliverToBoxAdapter(child: _hero(colors))),
                  SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                      sliver: SliverToBoxAdapter(child: _snapshot(colors))),
                  SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 32, 20, 0),
                      sliver: SliverToBoxAdapter(
                          child: Text('Your financial workspace',
                              style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: colors.onSurface)))),
                  SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
                      sliver:
                          SliverToBoxAdapter(child: _navigationGrid(colors))),
                ]))));
  }

  Widget _header(ColorScheme colors) => Row(children: [
        Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
                color: colors.primary, borderRadius: BorderRadius.circular(15)),
            child: Icon(Icons.auto_awesome, color: colors.onPrimary)),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('PesaPilot',
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: colors.onSurface)),
          Text('Your money, made clear',
              style: TextStyle(color: colors.onSurfaceVariant))
        ])),
        IconButton(
            onPressed: context.read<ThemeController>().toggle,
            icon: Icon(Theme.of(context).brightness == Brightness.dark
                ? Icons.light_mode_outlined
                : Icons.dark_mode_outlined),
            tooltip: 'Toggle theme')
      ]);
  Future<void> openExpenseForm() async {
    await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (_) => const ExpenseForm());
    await load();
  }

  Widget _hero(ColorScheme colors) => Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
          color: colors.primary, borderRadius: BorderRadius.circular(28)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.insights, color: colors.onPrimary, size: 30),
        const SizedBox(height: 16),
        Text('Track spending.\nBuild wealth.',
            style: TextStyle(
                color: colors.onPrimary,
                fontSize: 30,
                height: 1.08,
                fontWeight: FontWeight.w900)),
        const SizedBox(height: 10),
        Text(
            'One calm view for daily expenses, M-Pesa activity, budgets, savings and goals.',
            style: TextStyle(
                color: colors.onPrimary.withAlpha(220),
                fontSize: 15,
                height: 1.35)),
        const SizedBox(height: 20),
        Wrap(spacing: 10, runSpacing: 10, children: [
          _heroButton('Add expense', Icons.add, openExpenseForm),
          _heroButton('Open money plan', Icons.account_balance_wallet,
              () => open(MoneyPlanScreen.name))
        ])
      ]));
  Widget _heroButton(String label, IconData icon, VoidCallback onTap) =>
      FilledButton.icon(
          onPressed: onTap,
          icon: Icon(icon, size: 18),
          label: Text(label),
          style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.onPrimary,
              foregroundColor: Theme.of(context).colorScheme.primary,
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12)));
  Widget _snapshot(ColorScheme colors) {
    final income = (plan?.monthlyIncome ?? 0) + mpesaIncome;
    final remaining = income - monthExpenses;
    return Row(children: [
      _stat('Total Expenses', currency.format(monthExpenses),
          Icons.trending_down, colors.error),
      const SizedBox(width: 10),
      _incomeStat(income, remaining, colors.tertiary)
    ]);
  }

  Widget _incomeStat(double income, double remaining, Color accent) => Expanded(
        child: SizedBox(
          height: 120,
          child: Card(
            color: accent.withAlpha(
              Theme.of(context).brightness == Brightness.dark ? 38 : 24,
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        plan == null
                            ? Icons.pending_outlined
                            : Icons.account_balance,
                        color: accent,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          plan == null ? 'Plan status' : 'Total Income',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    plan == null ? 'Not set up' : currency.format(income),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (plan != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Available ${currency.format(remaining)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );

  Widget _stat(String title, String value, IconData icon, Color accent) =>
      Expanded(
        child: SizedBox(
          height: 120,
          child: Card(
            color: accent.withAlpha(
              Theme.of(context).brightness == Brightness.dark ? 38 : 24,
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, color: accent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
  Widget _navigationGrid(ColorScheme colors) =>
      LayoutBuilder(builder: (context, constraints) {
        final wide = constraints.maxWidth > 600;
        final width =
            wide ? (constraints.maxWidth - 16) / 2 : constraints.maxWidth;
        return Wrap(spacing: 16, runSpacing: 16, children: [
          _navCard(
              width,
              colors,
              'Expenses',
              'See categories and daily spending',
              Icons.receipt_long,
              colors.primary,
              () => open(CategoryScreen.name)),
          _navCard(
              width,
              colors,
              'My Money Plan',
              'Allocate income and measure progress',
              Icons.account_balance_wallet,
              colors.secondary,
              () => open(MoneyPlanScreen.name)),
          _navCard(
              width,
              colors,
              'M-Pesa inbox',
              'Review and classify new SMS transactions',
              Icons.sms,
              colors.tertiary,
              () => open(MpesaTransactionsScreen.name)),
          _navCard(
              width,
              colors,
              'Reports',
              'Compare monthly spending and savings',
              Icons.bar_chart_rounded,
              Theme.of(context).brightness == Brightness.dark
                  ? const Color(0xffb2e66f)
                  : const Color(0xff4d8f18),
              () => open(MoneyPlanReportScreen.name)),
          _navCard(
              width,
              colors,
              'All transactions',
              'Search every recorded expense',
              Icons.search,
              Theme.of(context).brightness == Brightness.dark
                  ? const Color(0xffb9a9ff)
                  : const Color(0xff6d54c7),
              () => open(AllExpenses.name))
        ]);
      });
  Widget _navCard(double width, ColorScheme colors, String title,
          String subtitle, IconData icon, Color accent, VoidCallback onTap) =>
      SizedBox(
          width: width,
          child: Card(
              child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  onTap: onTap,
                  leading: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                          color: accent.withAlpha(40),
                          borderRadius: BorderRadius.circular(16)),
                      child: Icon(icon, color: accent)),
                  title: Text(title,
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text(subtitle),
                  trailing: Icon(Icons.arrow_forward_ios,
                      size: 15, color: colors.onSurfaceVariant))));
}
