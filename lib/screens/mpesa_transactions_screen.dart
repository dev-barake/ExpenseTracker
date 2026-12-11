import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/database_provider.dart';
import '../models/money_plan_models.dart';
import '../services/mpesa_sms_service.dart';
import '../widgets/app_notification.dart';
import '../models/mpesa_inbox_transaction.dart';
import 'category_screen.dart';
import '../constants/icons.dart';

class MpesaTransactionsScreen extends StatefulWidget {
  const MpesaTransactionsScreen({super.key});
  static const name = '/mpesa_transactions';
  @override
  State<MpesaTransactionsScreen> createState() =>
      _MpesaTransactionsScreenState();
}

class _MpesaTransactionsScreenState extends State<MpesaTransactionsScreen>
    with WidgetsBindingObserver {
  List<MpesaPendingTransaction> transactions = [];
  bool supported = true;
  bool loading = true;
  bool readingInbox = false;
  final processingReferences = <String>{};
  String? loadError;
  bool permissionGranted = false;
  List<String> categoryOptions = [];
  int historyMonths = 3;
  bool syncingHistory = false;
  Timer? inboxTimer;
  final selectedCategories = <String, String>{};
  final selectedActions = <String, String>{};
  final selectedSavingsBuckets = <String, MoneyPlanBucket>{};
  DatabaseProvider get db => context.read<DatabaseProvider>();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    load();
    inboxTimer = Timer.periodic(const Duration(seconds: 5), (_) => load());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    inboxTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) load();
  }

  Future<void> load() async {
    if (readingInbox) return;
    readingInbox = true;
    try {
      final categories =
          await db.fetchCategories().timeout(const Duration(seconds: 8));
      categoryOptions = categories.map((category) => category.title).toList();
      supported =
          await MpesaSmsService.isSupported.timeout(const Duration(seconds: 8));
      permissionGranted = supported &&
          await MpesaSmsService.hasPermission
              .timeout(const Duration(seconds: 8));
      if (supported) {
        final nativeTransactions =
            await MpesaSmsService.pending().timeout(const Duration(seconds: 8));
        for (final transaction in nativeTransactions
            .where((item) => item.isRelevantTransactionMessage)) {
          await db.saveMpesaPending(transaction);
        }
      }
      transactions = (await db.getMpesaTransactions())
          .where((transaction) => transaction.isRelevantTransactionMessage)
          .toList();
      loadError = null;
    } catch (error) {
      loadError = "Could not load the M-Pesa inbox: $error";
    } finally {
      readingInbox = false;
      if (mounted) setState(() => loading = false);
    }
  }

  Widget loadErrorView() => Scaffold(
        appBar: AppBar(title: const Text("M-Pesa transactions")),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.sms_failed_outlined, size: 56),
                const SizedBox(height: 16),
                Text(loadError ?? "Unable to load M-Pesa transactions",
                    textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    setState(() {
                      loading = true;
                      loadError = null;
                    });
                    load();
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text("Try again"),
                ),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (loadError != null) {
      return loadErrorView();
    }
    return Scaffold(
        appBar: AppBar(title: const Text('M-Pesa transactions')),
        body: !supported
            ? const Center(
                child: Text('M-Pesa SMS import is available on Android only.'))
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                children: [
                    if (!permissionGranted) permissionBanner(),
                    historySyncCard(),
                    const SizedBox(height: 18),
                    Text(
                        'Transaction messages from the selected history range and new messages appear here. Review unallocated transactions before they are added.',
                        style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant)),
                    const SizedBox(height: 20),
                    if (transactions.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 36),
                        child: Center(
                          child: Text('No M-Pesa transaction messages yet.'),
                        ),
                      ),
                    ...transactions.map((transaction) => Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: transactionCard(transaction)))
                  ]));
  }

  Widget historySyncCard() {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sync message history',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              'Import M-Pesa transaction messages from the last selected number of months. Balance inquiries are excluded.',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: historyMonths,
                    isExpanded: true,
                    menuMaxHeight: 320,
                    borderRadius: BorderRadius.circular(16),
                    dropdownColor: scheme.surfaceContainerHigh,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded),
                    decoration: const InputDecoration(
                      labelText: 'Look back',
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    items: List<int>.generate(60, (index) => index + 1)
                        .map(
                          (months) => DropdownMenuItem(
                            value: months,
                            child: Text(
                                '$months ${months == 1 ? 'month' : 'months'}'),
                          ),
                        )
                        .toList(),
                    onChanged: syncingHistory
                        ? null
                        : (value) {
                            if (value != null) {
                              setState(() => historyMonths = value);
                            }
                          },
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: syncingHistory
                      ? null
                      : permissionGranted
                          ? syncHistory
                          : requestSmsAccess,
                  icon: syncingHistory
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(permissionGranted
                          ? Icons.sync_rounded
                          : Icons.lock_open_rounded),
                  label: Text(syncingHistory
                      ? 'Syncing'
                      : permissionGranted
                          ? 'Sync'
                          : 'Allow access'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget permissionBanner() => Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.sms_outlined,
                color: Theme.of(context).colorScheme.onPrimaryContainer),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text("M-Pesa listening is off",
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context)
                              .colorScheme
                              .onPrimaryContainer)),
                  const SizedBox(height: 4),
                  Text(
                      "Allow SMS access so new M-Pesa messages stay here until you review them.",
                      style: TextStyle(
                          color: Theme.of(context)
                              .colorScheme
                              .onPrimaryContainer)),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                      onPressed: requestSmsAccess,
                      icon: const Icon(Icons.lock_open),
                      label: const Text("Enable listening"))
                ]))
          ])));

  Future<void> requestSmsAccess() async {
    final granted = await MpesaSmsService.requestPermission();
    if (granted) {
      await load();
      if (mounted) await syncHistory();
    }
  }

  Future<void> syncHistory() async {
    if (syncingHistory) return;
    setState(() => syncingHistory = true);
    try {
      final history = await MpesaSmsService.history(historyMonths);
      var imported = 0;
      for (final transaction in history) {
        if (await db.saveMpesaPending(transaction)) imported++;
      }
      final refreshedTransactions = (await db.getMpesaTransactions())
          .where((transaction) => transaction.isRelevantTransactionMessage)
          .toList();
      if (mounted) {
        setState(() => transactions = refreshedTransactions);
        showAppNotification(
          context,
          imported == 0
              ? 'History is up to date; no new transactions were found.'
              : 'Synced $imported M-Pesa transaction${imported == 1 ? '' : 's'}.',
          error: false,
        );
      }
    } catch (error) {
      if (mounted) {
        showAppNotification(context, 'Could not sync M-Pesa history: $error');
      }
    } finally {
      if (mounted) setState(() => syncingHistory = false);
    }
  }

  Widget transactionCard(MpesaPendingTransaction transaction) {
    final isPending = transaction.status == 'pending';
    final received = transaction.direction == 'received';
    final sent = transaction.direction == 'sent';
    final action = selectedActions[transaction.reference] ??
        (received
            ? 'income'
            : sent
                ? 'expense'
                : 'ignore');
    return Card(
        child: Padding(
            padding: const EdgeInsets.all(18),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                '${transaction.sender} • ${transaction.reference}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              if (transaction.message.isNotEmpty) ...[
                Text(
                  transaction.message,
                  maxLines: isPending ? 4 : 6,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Text(
                  'KSh ${transaction.amount.toStringAsFixed(2)} • ${transaction.direction}'),
              const SizedBox(height: 4),
              Text(transaction.date.toLocal().toString().split('.').first),
              if (!isPending) ...[
                const SizedBox(height: 12),
                Chip(
                  avatar: Icon(
                    transaction.status == 'ignore'
                        ? Icons.do_not_disturb_on_outlined
                        : Icons.check_circle_outline_rounded,
                    size: 18,
                  ),
                  label: Text(_allocationLabel(transaction)),
                ),
              ],
              if (isPending) ...[
                const SizedBox(height: 18),
                DropdownButtonFormField<String>(
                  initialValue: action,
                  isExpanded: true,
                  menuMaxHeight: 320,
                  borderRadius: BorderRadius.circular(16),
                  dropdownColor:
                      Theme.of(context).colorScheme.surfaceContainerHigh,
                  icon: const Icon(Icons.keyboard_arrow_down_rounded),
                  decoration: const InputDecoration(
                    labelText: "How should this be allocated?",
                  ),
                  items: [
                    if (received)
                      const DropdownMenuItem(
                        value: "income",
                        child: Text("Add as income"),
                      ),
                    if (sent)
                      const DropdownMenuItem(
                        value: "expense",
                        child: Text("Add as expense"),
                      ),
                    DropdownMenuItem(
                      value: "ignore",
                      child: Text(received || sent
                          ? "Ignore / mark reviewed"
                          : "Unknown direction — ignore"),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(
                          () => selectedActions[transaction.reference] = value);
                    }
                  },
                ),
                const SizedBox(height: 14),
                if (action == "expense")
                  Column(
                    children: [
                      DropdownButtonFormField<String>(
                          initialValue: categoryOptions.contains(
                                  selectedCategories[transaction.reference])
                              ? selectedCategories[transaction.reference]
                              : (categoryOptions.isNotEmpty
                                  ? categoryOptions.first
                                  : null),
                          isExpanded: true,
                          menuMaxHeight: 320,
                          borderRadius: BorderRadius.circular(16),
                          dropdownColor: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHigh,
                          icon: const Icon(Icons.keyboard_arrow_down_rounded),
                          decoration: const InputDecoration(
                              labelText: "Expense category"),
                          items: categoryOptions
                              .map((category) => DropdownMenuItem(
                                    value: category,
                                    child: Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 15,
                                          backgroundColor: Theme.of(context)
                                              .colorScheme
                                              .secondaryContainer,
                                          child: Icon(
                                            icons[category] ??
                                                Icons.category_outlined,
                                            size: 17,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSecondaryContainer,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            category,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ))
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() =>
                                  selectedCategories[transaction.reference] =
                                      value);
                            }
                          }),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () async {
                            final added = await showAddCategoryDialog(context);
                            if (added == true) await load();
                          },
                          icon: const Icon(Icons.add, size: 17),
                          label: const Text("Add another category"),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed:
                        processingReferences.contains(transaction.reference)
                            ? null
                            : () => process(transaction, action),
                    child: Text(
                      processingReferences.contains(transaction.reference)
                          ? 'Processing...'
                          : 'Confirm transaction',
                    ),
                  ),
                ),
              ],
            ])));
  }

  String _allocationLabel(MpesaPendingTransaction transaction) {
    final allocation = transaction.allocation ?? transaction.status;
    return switch (allocation) {
      'income' => 'Allocated as income',
      'expense' => 'Allocated as expense',
      'saving' => 'Allocated as savings',
      'ignore' => 'Marked as ignored',
      _ => 'Status: $allocation',
    };
  }

  Future<void> process(
      MpesaPendingTransaction transaction, String action) async {
    if (!processingReferences.add(transaction.reference)) return;
    if (mounted) setState(() {});
    try {
      final processed = await db.processMpesaTransaction(
          transaction: transaction,
          action: action,
          category: selectedCategories[transaction.reference],
          bucket: selectedSavingsBuckets[transaction.reference]);
      if (!processed) {
        if (mounted) {
          showAppNotification(
              context, "This transaction was already processed.");
        }
        return;
      }

      // The database is committed before native cleanup. The reviewed row
      // prevents a retry from creating a duplicate transaction.
      try {
        await MpesaSmsService.markProcessed(transaction.reference);
      } catch (error) {
        if (mounted) {
          showAppNotification(
              context, "Saved, but SMS cleanup will retry: $error");
        }
      }
      if (mounted) {
        final refreshedTransactions = (await db.getMpesaTransactions())
            .where((item) => item.isRelevantTransactionMessage)
            .toList();
        if (!mounted) return;
        setState(() => transactions = refreshedTransactions);
        showAppNotification(context, "Transaction processed", error: false);
      }
    } catch (error) {
      if (mounted) {
        showAppNotification(context, "Could not process transaction: $error");
      }
    } finally {
      processingReferences.remove(transaction.reference);
      if (mounted) setState(() {});
    }
  }
}
