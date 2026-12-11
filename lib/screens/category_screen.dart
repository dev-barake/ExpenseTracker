import 'package:flutter/material.dart';
import '../widgets/category_screen/category_fetcher.dart';
import '../widgets/expense_form.dart';
import 'package:provider/provider.dart';
import '../models/database_provider.dart';
import '../widgets/app_notification.dart';
import 'money_plan_screen.dart';

class CategoryScreen extends StatelessWidget {
  const CategoryScreen({super.key});
  static const name = '/category_screen';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Expenses'), actions: [
        IconButton(
          tooltip: 'My Money Plan',
          icon: const Icon(Icons.account_balance_wallet_outlined),
          onPressed: () =>
              Navigator.of(context).pushNamed(MoneyPlanScreen.name),
        ),
      ]),
      body: const CategoryFetcher(),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final choice = await showModalBottomSheet<String>(
            context: context,
            builder: (sheetContext) => SafeArea(
              child: Wrap(
                children: [
                  ListTile(
                    leading: const Icon(Icons.receipt_long),
                    title: const Text("Add expense"),
                    subtitle:
                        const Text("Record a cash or other manual expense"),
                    onTap: () => Navigator.pop(sheetContext, "expense"),
                  ),
                  ListTile(
                    leading: const Icon(Icons.category_outlined),
                    title: const Text("Add category"),
                    subtitle: const Text("Create a custom spending category"),
                    onTap: () => Navigator.pop(sheetContext, "category"),
                  ),
                ],
              ),
            ),
          );
          if (!context.mounted) return;
          if (choice == "expense") {
            await showDialog<void>(
              context: context,
              builder: (_) => const ExpenseForm(dialogPresentation: true),
            );
          } else if (choice == "category") {
            final added = await showAddCategoryDialog(context);
            if (added == true && context.mounted) {
              Navigator.of(context).pushReplacementNamed(CategoryScreen.name);
            }
          }
        },
        backgroundColor: Theme.of(context).colorScheme.tertiary,
        foregroundColor: Theme.of(context).colorScheme.onTertiary,
        child: const Icon(Icons.add),
      ),
    );
  }
}

Future<bool?> showAddCategoryDialog(BuildContext context) async {
  final controller = TextEditingController();
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Add custom category'),
      content: TextField(
        controller: controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          labelText: 'Category name',
          hintText: 'e.g. School fees',
        ),
        onSubmitted: (_) async {
          final added = await _saveCategory(context, controller.text);
          if (added && dialogContext.mounted) {
            Navigator.pop(dialogContext, true);
          }
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            final added = await _saveCategory(context, controller.text);
            if (added && dialogContext.mounted) {
              Navigator.pop(dialogContext, true);
            }
          },
          child: const Text('Add category'),
        ),
      ],
    ),
  );
}

Future<bool> _saveCategory(BuildContext context, String title) async {
  try {
    await context.read<DatabaseProvider>().addCategory(title);
    return true;
  } on ArgumentError catch (error) {
    showAppNotification(
        context, error.message?.toString() ?? "Invalid category");
    return false;
  }
}
