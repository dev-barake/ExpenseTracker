import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/database_provider.dart';
import '../widgets/app_notification.dart';
import '../models/expense.dart';
import '../models/money_plan_models.dart';
import 'money_plan_mapping_screen.dart';
import 'money_plan_report_screen.dart';
import 'mpesa_transactions_screen.dart';
import 'savings_goal_editor_screen.dart';

enum _MoneyPlanAction { mappings, report, mpesa, edit }

class MoneyPlanScreen extends StatefulWidget {
  const MoneyPlanScreen({super.key});
  static const name = '/money_plan';
  @override
  State<MoneyPlanScreen> createState() => _MoneyPlanScreenState();
}

class _MoneyPlanScreenState extends State<MoneyPlanScreen> {
  MoneyPlanSettings? plan;
  List<SavingsTransaction> savings = [];
  double get totalMonthlyIncome => (plan?.monthlyIncome ?? 0) + mpesaIncome;
  List<SavingsGoal> goals = [];
  List<Expense> expenses = [];
  double mpesaIncome = 0;
  Map<String, String> mappings = {};
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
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
    final value = await db.getMoneyPlanSettings(month);
    if (!mounted) return;
    setState(() {
      plan = value;
      loading = false;
    });
    if (value != null) await refresh();
  }

  Future<void> refresh() async {
    final request = ++_refreshRequest;
    final requestedMonth = month;
    final data = await Future.wait<dynamic>([
      db.getSavingsTransactions(requestedMonth),
      db.getSavingsGoals(),
      db.fetchAllExpenses(),
      db.getCategoryMappings(),
      db.getMonthlyIncomeTotal(requestedMonth),
    ]);
    if (!mounted || request != _refreshRequest || month != requestedMonth) {
      return;
    }
    setState(() {
      savings = data[0] as List<SavingsTransaction>;
      goals = data[1] as List<SavingsGoal>;
      expenses = data[2] as List<Expense>;
      mappings = data[3] as Map<String, String>;
      mpesaIncome = data[4] as double;
    });
  }

  MoneyPlanBucket bucket(String category) {
    final mapped = mappings[category];
    final name = category.toLowerCase();
    for (final value in MoneyPlanBucket.values) {
      if (mapped == value.name) return value;
    }
    if (name.contains('shopping') ||
        name.contains('entertainment') ||
        name.contains('restaurant') ||
        name.contains('dining') ||
        name.contains('takeout') ||
        name.contains('personal care')) return MoneyPlanBucket.lifestyle;
    if (name.contains('insurance') || name.contains('cover')) {
      return MoneyPlanBucket.retirement;
    }
    return MoneyPlanBucket.mustHaves;
  }

  String allocationForCategory(String category) {
    final mapped = mappings[category];
    final isStandard =
        MoneyPlanBucket.values.any((value) => value.name == mapped);
    final isCustom =
        mapped != null && plan?.customAllocations.containsKey(mapped) == true;
    return (isStandard || isCustom) ? mapped! : bucket(category).name;
  }

  double spent(MoneyPlanBucket b) => expenses
      .where((e) =>
          e.date.year == month.year &&
          e.date.month == month.month &&
          bucket(e.category) == b)
      .fold(0, (s, e) => s + e.amount);
  double saved(MoneyPlanBucket b) => savings
      .where((e) => e.goalId == null && e.bucket == b)
      .fold(0, (s, e) => s + e.amount);

  @override
  Widget build(BuildContext context) {
    if (loading)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (plan == null)
      return Scaffold(
          appBar: AppBar(title: const Text('My Money Plan')), body: setup());
    final totalExpenses = expenses
        .where((e) => e.date.year == month.year && e.date.month == month.month)
        .fold<double>(0, (s, e) => s + e.amount);
    final totalSaved = savings.fold<double>(0, (s, e) => s + e.amount);
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Money Plan'),
        actions: [
          PopupMenuButton<_MoneyPlanAction>(
            tooltip: 'Money plan options',
            icon: const Icon(Icons.more_vert),
            onSelected: (action) async {
              switch (action) {
                case _MoneyPlanAction.mappings:
                  await Navigator.pushNamed(
                      context, MoneyPlanMappingScreen.name);
                  break;
                case _MoneyPlanAction.report:
                  await Navigator.pushNamed(
                      context, MoneyPlanReportScreen.name);
                  break;
                case _MoneyPlanAction.mpesa:
                  await Navigator.pushNamed(
                      context, MpesaTransactionsScreen.name);
                  if (mounted) await refresh();
                  break;
                case _MoneyPlanAction.edit:
                  await editPlan();
                  break;
              }
            },
            itemBuilder: (context) => [
              _moneyPlanMenuItem(
                _MoneyPlanAction.mappings,
                Icons.category_outlined,
                'Category mapping',
              ),
              _moneyPlanMenuItem(
                _MoneyPlanAction.report,
                Icons.receipt_long_outlined,
                'Monthly report',
              ),
              _moneyPlanMenuItem(
                _MoneyPlanAction.mpesa,
                Icons.sms_outlined,
                'M-Pesa messages',
              ),
              _moneyPlanMenuItem(
                _MoneyPlanAction.edit,
                Icons.tune_rounded,
                'Edit plan',
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
          onPressed: addSaving,
          icon: const Icon(Icons.savings),
          label: const Text('Record saving')),
      body: RefreshIndicator(
          onRefresh: refresh,
          child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
              children: [
                monthSelector(),
                const SizedBox(height: 12),
                overview(totalExpenses, totalSaved),
                const SizedBox(height: 22),
                const Text('Allocation overview',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ...MoneyPlanBucket.values.map((b) => Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: allocation(b))),
                ...plan!.customAllocations.entries.map((entry) => Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: customAllocation(entry.key, entry.value))),
                const SizedBox(height: 6),
                health(plan!.monthlyIncome + mpesaIncome, totalExpenses,
                    totalSaved),
                const SizedBox(height: 22),
                goalsView(),
                const SizedBox(height: 80),
              ])),
    );
  }

  Widget setup() {
    return ListView(padding: const EdgeInsets.all(20), children: [
      monthSelector(),
      const SizedBox(height: 12),
      Card(
          child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.account_balance_wallet, size: 56),
                    const SizedBox(height: 16),
                    const Text("Build your money plan",
                        style: TextStyle(
                            fontSize: 24, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text(
                        "Set your take-home income and divide it between broad money groups. Your detailed expense categories will be linked to these groups so you can see what was spent and what remains."),
                    const SizedBox(height: 20),
                    SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                            onPressed: editPlan,
                            icon: const Icon(Icons.add_chart),
                            label:
                                const Text("Set up income and allocations"))),
                  ]))),
      const SizedBox(height: 16),
      Card(
          child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text("What you will see",
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    SizedBox(height: 10),
                    Text("• Spending progress by broad allocation group"),
                    Text("• Protection and future-reserve contributions"),
                    Text("• Remaining allocation balances"),
                    Text("• Savings goal progress and monthly reports"),
                  ]))),
    ]);
  }

  Widget overview(double expensesTotal, double savingsTotal) => Card(
      child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Income overview',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            line('Planned base income', money.format(plan!.monthlyIncome)),
            line('M-Pesa income', money.format(mpesaIncome)),
            line('Monthly income', money.format(totalMonthlyIncome)),
            line('Total expenses', money.format(expensesTotal)),
            line('Actual savings', money.format(savingsTotal)),
            line('Unspent balance',
                money.format(totalMonthlyIncome - expensesTotal - savingsTotal))
          ])));

  PopupMenuItem<_MoneyPlanAction> _moneyPlanMenuItem(
    _MoneyPlanAction action,
    IconData icon,
    String label,
  ) {
    return PopupMenuItem<_MoneyPlanAction>(
      value: action,
      height: 52,
      child: Row(
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 14),
          Text(label),
        ],
      ),
    );
  }

  Widget line(String label, String value) => Padding(
      padding: const EdgeInsets.only(top: 7),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Text(label),
          ),
          Expanded(
            flex: 4,
            child: Text(
              value,
              textAlign: TextAlign.left,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ));
  Widget monthSelector() =>
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        IconButton(
            onPressed: () async {
              setState(() => month = DateTime(month.year, month.month - 1));
              await load();
            },
            icon: const Icon(Icons.chevron_left)),
        Text(DateFormat('MMMM yyyy').format(month),
            style: const TextStyle(fontWeight: FontWeight.bold)),
        IconButton(
            onPressed: () async {
              final now = DateTime.now();
              if (month.year == now.year && month.month == now.month) return;
              setState(() => month = DateTime(month.year, month.month + 1));
              await load();
            },
            icon: const Icon(Icons.chevron_right))
      ]);
  Widget allocation(MoneyPlanBucket b) {
    final target = totalMonthlyIncome * (plan!.percentages[b] ?? 0) / 100;
    final saving = b == MoneyPlanBucket.emergency;
    final actual = saving ? saved(b) : spent(b);
    final remaining = (target - actual).clamp(0, double.infinity);
    final scheme = Theme.of(context).colorScheme;
    final accent = switch (b) {
      MoneyPlanBucket.mustHaves => scheme.primary,
      MoneyPlanBucket.retirement => scheme.secondary,
      MoneyPlanBucket.emergency => scheme.tertiary,
      MoneyPlanBucket.lifestyle => const Color(0xff77b82a),
      MoneyPlanBucket.health => const Color(0xffe07a5f),
    };
    return Card(
        color: accent.withAlpha(
          Theme.of(context).brightness == Brightness.dark ? 34 : 20,
        ),
        child: Padding(
            padding: const EdgeInsets.all(18),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(b.label),
                Text(
                    '${plan!.percentages[b]!.toStringAsFixed(0)}%  ${money.format(target)}')
              ]),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                  value: target == 0 ? 0 : (actual / target).clamp(0.0, 1.0)),
              const SizedBox(height: 6),
              Text(
                b.description,
                style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 6),
              Text(saving
                  ? '${money.format(actual)} contributed • ${money.format(remaining)} target remaining'
                  : '${money.format(actual)} spent • ${money.format(remaining)} remaining')
            ])));
  }

  Widget customAllocation(String name, double percentage) {
    final target = totalMonthlyIncome * percentage / 100;
    final actual = expenses
        .where((e) =>
            e.date.year == month.year &&
            e.date.month == month.month &&
            allocationForCategory(e.category) == name)
        .fold<double>(0, (sum, e) => sum + e.amount);
    final remaining = (target - actual).clamp(0, double.infinity);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Expanded(
                child: Text(name,
                    style: const TextStyle(fontWeight: FontWeight.w600))),
            Text('${percentage.toStringAsFixed(0)}%  ${money.format(target)}'),
          ]),
          const SizedBox(height: 8),
          Text(
              '${money.format(actual)} spent • ${money.format(remaining)} remaining'),
        ]),
      ),
    );
  }

  Widget health(double incomeTotal, double expensesTotal, double savedTotal) =>
      Card(
          child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                  '${(expensesTotal / incomeTotal * 100).toStringAsFixed(1)}% of income spent • ${(savedTotal / incomeTotal * 100).toStringAsFixed(1)}% actually saved')));
  Widget goalsView() =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Savings goals',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          TextButton(onPressed: openGoalEditor, child: const Text('Add goal'))
        ]),
        if (goals.isEmpty) const Text('No goals yet.'),
        ...goals.map(goalCard)
      ]);
  Widget goalCard(SavingsGoal g) => Card(
      child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          title: Text(g.name),
          subtitle:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            LinearProgressIndicator(value: g.progress),
            Text(
                '${money.format(g.savedAmount)} of ${money.format(g.targetAmount)} • ${(g.progress * 100).toStringAsFixed(0)}%'),
            Text(
                'Need ${money.format(g.monthlyNeeded)} monthly by ${DateFormat.yMMMd().format(g.targetDate)}')
          ]),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(
                onPressed: () => openGoalEditor(g),
                icon: const Icon(Icons.edit)),
            IconButton(
                onPressed: () => contribute(g),
                icon: const Icon(Icons.add_circle))
          ])));

  Future<void> editPlan() async {
    final income = TextEditingController(text: plan?.income.toString() ?? '');
    final fixedBuckets = MoneyPlanBucket.values;
    final values = <String, double>{
      for (final bucket in fixedBuckets)
        bucket.label: plan?.percentages[bucket] ??
            DatabaseProvider.defaultPercentages[bucket]!,
      ...?plan?.customAllocations,
    };
    final newAllocation = TextEditingController();
    var frequency = plan?.frequency ?? IncomeFrequency.monthly;

    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (pageContext) => StatefulBuilder(
          builder: (context, setDialogState) {
            final total =
                values.values.fold<double>(0, (sum, value) => sum + value);
            final valid =
                values.values.every((value) => value.isFinite && value >= 0) &&
                    (total - 100).abs() < .001;
            final customNames = values.keys
                .where((name) =>
                    !fixedBuckets.any((bucket) => bucket.label == name))
                .toList();

            Widget allocationField(String name, {required bool custom}) {
              final percentage = (values[name] ?? 0).clamp(0.0, 100.0);
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 8, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                          ),
                          Text('${percentage.toStringAsFixed(0)}%'),
                          if (custom)
                            IconButton(
                              tooltip: 'Remove allocation',
                              onPressed: () =>
                                  setDialogState(() => values.remove(name)),
                              icon: const Icon(Icons.delete_outline),
                            ),
                        ],
                      ),
                      if (!custom) ...[
                        Text(
                          fixedBuckets
                              .firstWhere((bucket) => bucket.label == name)
                              .description,
                          style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant),
                        ),
                      ],
                      Slider(
                        value: percentage.toDouble(),
                        min: 0,
                        max: 100,
                        divisions: 100,
                        label: '${percentage.toStringAsFixed(0)}%',
                        onChanged: (value) =>
                            setDialogState(() => values[name] = value),
                      ),
                    ],
                  ),
                ),
              );
            }

            return Scaffold(
              appBar: AppBar(
                  title: Text(
                      plan == null ? 'Add money plan' : 'Edit money plan')),
              body: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: income,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Take-home income per pay period',
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<IncomeFrequency>(
                        initialValue: frequency,
                        isDense: true,
                        decoration: const InputDecoration(
                          labelText: 'Pay frequency',
                          isDense: true,
                        ),
                        items: IncomeFrequency.values
                            .map((value) => DropdownMenuItem(
                                  value: value,
                                  child: Text(value.label),
                                ))
                            .toList(),
                        onChanged: (value) {
                          if (value != null)
                            setDialogState(() => frequency = value);
                        },
                      ),
                      const SizedBox(height: 18),
                      const Text('Standard allocations',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 18)),
                      const SizedBox(height: 4),
                      Text(
                        'These built-in groups organize your detailed expense categories.',
                        style: TextStyle(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 12),
                      ...fixedBuckets.map((bucket) =>
                          allocationField(bucket.label, custom: false)),
                      if (customNames.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        const Text('Your allocations',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 18)),
                        const SizedBox(height: 4),
                        Text(
                          'Add your own allocation groups for categories that need separate tracking.',
                          style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant),
                        ),
                        const SizedBox(height: 12),
                        ...customNames
                            .map((name) => allocationField(name, custom: true)),
                      ],
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: newAllocation,
                              decoration: const InputDecoration(
                                labelText: 'New custom allocation',
                                hintText: 'e.g. Giving or Education fund',
                                isDense: true,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Add custom allocation',
                            onPressed: () {
                              final name = newAllocation.text.trim();
                              if (name.isEmpty ||
                                  values.keys.any((item) =>
                                      item.toLowerCase() ==
                                      name.toLowerCase())) {
                                showAppNotification(
                                    pageContext,
                                    name.isEmpty
                                        ? 'Enter an allocation name.'
                                        : 'That allocation already exists.');
                                return;
                              }
                              setDialogState(() {
                                values[name] = 0;
                                newAllocation.clear();
                              });
                            },
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        valid
                            ? 'All allocations total 100%.'
                            : 'Allocations must total 100%.',
                        style: TextStyle(
                          color: valid
                              ? Theme.of(context).colorScheme.tertiary
                              : Theme.of(context).colorScheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              bottomNavigationBar: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                          onPressed: () => Navigator.pop(pageContext),
                          child: const Text('Cancel')),
                      const SizedBox(width: 12),
                      FilledButton(
                        onPressed: () {
                          final incomeValue =
                              double.tryParse(income.text.trim());
                          if (incomeValue == null ||
                              !incomeValue.isFinite ||
                              incomeValue <= 0) {
                            showAppNotification(pageContext,
                                'Enter a valid take-home income before saving.');
                            return;
                          }
                          if (!valid) {
                            showAppNotification(
                                pageContext, 'Allocations must total 100%.');
                            return;
                          }
                          Navigator.pop(pageContext, true);
                        },
                        child: const Text('Save'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );

    final savedIncome = double.tryParse(income.text.trim());
    if (ok == true && savedIncome != null) {
      final fixedPercentages = <MoneyPlanBucket, double>{
        for (final bucket in fixedBuckets) bucket: values[bucket.label] ?? 0,
      };
      final custom = <String, double>{
        for (final entry in values.entries)
          if (!fixedBuckets.any((bucket) => bucket.label == entry.key))
            entry.key: entry.value,
      };
      final value = MoneyPlanSettings(
        income: savedIncome,
        frequency: frequency,
        percentages: fixedPercentages,
        customAllocations: custom,
        rollover: 'leave',
      );
      await db.saveMoneyPlanSettings(value, month);
      if (mounted) setState(() => plan = value);
      await refresh();
    }
  }

  Future<SavingsTransaction?> recordSavingDialog(String title,
      {String description = "", bool includeCategory = true}) async {
    final amountController = TextEditingController();
    var selectedBucket = MoneyPlanBucket.emergency;
    return showDialog<SavingsTransaction>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
                    title: Text(title),
                    content: Column(mainAxisSize: MainAxisSize.min, children: [
                      TextField(
                          controller: amountController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: "Amount", prefixText: "KSh ")),
                      if (includeCategory) const SizedBox(height: 16),
                      if (includeCategory)
                        DropdownButtonFormField<MoneyPlanBucket>(
                            value: selectedBucket,
                            decoration: const InputDecoration(
                                labelText: "Reserve category"),
                            items: [MoneyPlanBucket.emergency]
                                .map((bucket) => DropdownMenuItem(
                                    value: bucket, child: Text(bucket.label)))
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setDialogState(() => selectedBucket = value);
                              }
                            }),
                    ]),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          child: const Text("Cancel")),
                      ElevatedButton(
                          onPressed: () {
                            final value =
                                double.tryParse(amountController.text.trim());
                            if (value == null ||
                                value <= 0 ||
                                !value.isFinite) {
                              showAppNotification(dialogContext,
                                  "Enter a valid savings amount.");
                              return;
                            }
                            Navigator.pop(
                                dialogContext,
                                SavingsTransaction(
                                    amount: value,
                                    bucket: selectedBucket,
                                    date: DateTime.now(),
                                    description: description));
                          },
                          child: const Text("Save"))
                    ])));
  }

  Future<void> addSaving() async {
    final transaction = await recordSavingDialog("Record actual savings");
    if (transaction == null) return;
    await db.addSavingsTransaction(transaction);
    await refresh();
  }

  Future<void> contribute(SavingsGoal goal) async {
    if (goal.id == null) return;
    final transaction = await recordSavingDialog("Contribute to ${goal.name}",
        includeCategory: false, description: "Goal: ${goal.name}");
    if (transaction == null) return;
    await db.addGoalContributionAndSavings(goal.id!, transaction);
    await refresh();
  }

  Future<void> openGoalEditor([SavingsGoal? goal]) async {
    await Navigator.push<bool>(context,
        MaterialPageRoute(builder: (_) => SavingsGoalEditorScreen(goal: goal)));
    await refresh();
  }
}
