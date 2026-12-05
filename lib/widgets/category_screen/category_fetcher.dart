//import 'package:expense_tracker/models/database_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/mpesa_sms_service.dart';
import '../../screens/mpesa_transactions_screen.dart';
import '../../models/database_provider.dart';
import '../../models/mpesa_inbox_transaction.dart';
import './total_chart.dart';
import './category_list.dart';

class CategoryFetcher extends StatefulWidget {
  const CategoryFetcher({super.key});

  @override
  State<CategoryFetcher> createState() => _CategoryFetcherState();
}

class _CategoryFetcherState extends State<CategoryFetcher> {
  late Future _categoryList;
  List<MpesaPendingTransaction> pendingTransactions = [];

  Future _getCategoryList() async {
    final provider = Provider.of<DatabaseProvider>(context, listen: false);
    return provider.fetchCategories();
  }

  @override
  void initState() {
    super.initState();
    _categoryList = _getCategoryList();
    _loadPendingTransactions();
  }

  Future<void> _loadPendingTransactions() async {
    final provider = Provider.of<DatabaseProvider>(context, listen: false);
    try {
      if (await MpesaSmsService.isSupported) {
        final values = await MpesaSmsService.pending();
        for (final transaction in values) {
          await provider.saveMpesaPending(transaction);
        }
      }
      final values = await provider.getPendingMpesaTransactions();
      if (mounted) setState(() => pendingTransactions = values);
    } catch (_) {
      final values = await provider.getPendingMpesaTransactions();
      if (mounted) setState(() => pendingTransactions = values);
    }
  }

  Widget _pendingSection(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (pendingTransactions.isEmpty) {
      return Card(
        child: ListTile(
          leading: Icon(Icons.check_circle_outline, color: colors.tertiary),
          title: const Text("No pending M-Pesa allocations"),
          subtitle:
              const Text("New supported messages will appear here for review."),
          trailing: IconButton(
              onPressed: _loadPendingTransactions,
              icon: const Icon(Icons.refresh)),
        ),
      );
    }
    return Card(
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Pending allocations",
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                Text("${pendingTransactions.length} to review",
                    style: TextStyle(color: colors.onPrimaryContainer)),
              ],
            ),
            const SizedBox(height: 4),
            Text(
                "Review M-Pesa activity and choose expense, category, or savings.",
                style: TextStyle(color: colors.onPrimaryContainer)),
            const SizedBox(height: 8),
            ...pendingTransactions.take(3).map((transaction) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(child: Icon(Icons.sms_outlined)),
                  title: Text(
                      "KSh ${transaction.amount.toStringAsFixed(2)} • ${transaction.reference}"),
                  subtitle: Text("${transaction.direction} • Tap to allocate"),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    await Navigator.pushNamed(
                        context, MpesaTransactionsScreen.name);
                    _loadPendingTransactions();
                  },
                )),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () async {
                  await Navigator.pushNamed(
                      context, MpesaTransactionsScreen.name);
                  _loadPendingTransactions();
                },
                icon: const Icon(Icons.open_in_new, size: 17),
                label: const Text("Review all transactions"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _categoryList,
      builder: (_, snapshot) {
        if (snapshot.connectionState == ConnectionState.done) {
          //if connection is done then check for errors or return the result
          if (snapshot.hasError) {
            return Center(
              child: Text(snapshot.error.toString()),
            );
          } else {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: ListView(
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text("Your spending cockpit",
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(height: 6),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text("Understand every shilling",
                        style: TextStyle(
                            fontSize: 28, fontWeight: FontWeight.w900)),
                  ),
                  const SizedBox(height: 20),
                  _pendingSection(context),
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text("Spending breakdown",
                              style: TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w800)),
                          SizedBox(height: 8),
                          SizedBox(height: 330, child: TotalChart()),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Categories',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color.fromARGB(255, 96, 19, 185),
                        ),
                      ),
                      TextButton.icon(
                          onPressed: () {
                            showModalBottomSheet(
                              context: context,
                              builder: (_) => SizedBox(
                                height:
                                    MediaQuery.of(context).size.height * .72,
                                child: Column(
                                  children: [
                                    const Padding(
                                      padding: EdgeInsets.all(20),
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: Text("All categories",
                                            style: TextStyle(
                                                fontSize: 20,
                                                fontWeight: FontWeight.w800)),
                                      ),
                                    ),
                                    const Expanded(
                                        child: CategoryList(scrollable: true)),
                                  ],
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.expand_more, size: 18),
                          label: const Text("View all")),
                    ],
                  ),
                  const CategoryList(limit: 4),
                ],
              ),
            );
          }
        } else {
          return const Center(child: CircularProgressIndicator());
        }
      },
    );
  }
}
