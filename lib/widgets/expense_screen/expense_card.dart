import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/expense.dart';
import '../../models/database_provider.dart';
import '../../constants/icons.dart';
import './confirmed_box.dart';
import '../app_notification.dart';

class ExpenseCard extends StatelessWidget {
  final Expense exp;

  const ExpenseCard(this.exp, {super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final amount = NumberFormat.currency(
      locale: 'en_IN',
      symbol: 'Ksh ',
      decimalDigits: 0,
    ).format(exp.amount);

    return Dismissible(
      key: ValueKey(exp.id),
      confirmDismiss: (_) => _showDeleteConfirmation(context),
      onDismissed: (_) => _deleteExpense(context),
      background: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.only(right: 24),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Icon(Icons.delete_outline, color: scheme.onErrorContainer),
      ),
      child: Card(
        margin: const EdgeInsets.only(bottom: 10),
        elevation: 0,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => showEditExpenseDialog(context, exp),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: scheme.secondaryContainer,
                  child: Icon(
                    icons[exp.category] ?? Icons.category_outlined,
                    color: scheme.onSecondaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        exp.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        DateFormat('EEE, MMM d, yyyy').format(exp.date),
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      amount,
                      maxLines: 1,
                      style: TextStyle(
                        color: scheme.primary,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Edit expense',
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints.tightFor(
                            width: 30,
                            height: 30,
                          ),
                          padding: EdgeInsets.zero,
                          onPressed: () => showEditExpenseDialog(context, exp),
                          icon: Icon(
                            Icons.edit_outlined,
                            size: 16,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Delete expense',
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints.tightFor(
                            width: 30,
                            height: 30,
                          ),
                          padding: EdgeInsets.zero,
                          onPressed: () => _confirmAndDelete(context),
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: scheme.error,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<bool> _showDeleteConfirmation(BuildContext context) async {
    return await showDialog<bool>(
          context: context,
          builder: (_) => ConfirmedBox(exp: exp),
        ) ??
        false;
  }

  Future<void> _confirmAndDelete(BuildContext context) async {
    if (!await _showDeleteConfirmation(context) || !context.mounted) return;
    await _deleteExpense(context);
  }

  Future<void> _deleteExpense(BuildContext context) async {
    try {
      await context
          .read<DatabaseProvider>()
          .deleteExpense(exp.id, exp.category, exp.amount);
    } catch (error) {
      if (context.mounted) {
        showAppNotification(context, 'Could not delete expense: $error');
      }
    }
  }
}

Future<void> showEditExpenseDialog(
    BuildContext context, Expense expense) async {
  final provider = context.read<DatabaseProvider>();
  final savedCategories = await provider.fetchCategories();
  if (!context.mounted) return;

  final categories = savedCategories.map((category) => category.title).toList();
  if (!categories.contains(expense.category)) {
    categories.insert(0, expense.category);
  }

  final title = TextEditingController(text: expense.title);
  final amount = TextEditingController(text: expense.amount.toString());
  String selectedCategory = expense.category;
  DateTime date = expense.date;
  bool? updated;
  String? updatedTitle;
  double? updatedAmount;
  try {
    updated = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) {
          final scheme = Theme.of(context).colorScheme;
          return AlertDialog(
            title: const Text('Edit expense'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: title,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      prefixIcon: Icon(Icons.edit_note),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: amount,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Amount',
                      prefixText: 'KSh ',
                      prefixIcon: Icon(Icons.payments_outlined),
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    menuMaxHeight: 320,
                    borderRadius: BorderRadius.circular(16),
                    dropdownColor: scheme.surfaceContainerHigh,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded),
                    initialValue: selectedCategory,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: categories
                        .map(
                          (category) => DropdownMenuItem(
                            value: category,
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 16,
                                  backgroundColor: scheme.secondaryContainer,
                                  child: Icon(
                                    icons[category] ?? Icons.category_outlined,
                                    size: 18,
                                    color: scheme.onSecondaryContainer,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    category,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => selectedCategory = value);
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.calendar_today_outlined),
                      title: const Text('Expense date'),
                      subtitle: Text(DateFormat.yMMMd().format(date)),
                      trailing: const Icon(Icons.edit_calendar_outlined),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: date,
                          firstDate: DateTime(2000),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) setState(() => date = picked);
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  final value = double.tryParse(amount.text);
                  if (title.text.trim().isEmpty ||
                      value == null ||
                      value <= 0 ||
                      selectedCategory.trim().isEmpty) {
                    return;
                  }
                  Navigator.pop(dialogContext, true);
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
    if (updated == true) {
      updatedTitle = title.text.trim();
      updatedAmount = double.tryParse(amount.text);
    }
  } finally {
    title.dispose();
    amount.dispose();
  }

  if (updated == true &&
      context.mounted &&
      updatedTitle != null &&
      updatedAmount != null) {
    await context.read<DatabaseProvider>().updateExpense(
        Expense(
            id: expense.id,
            title: updatedTitle,
            amount: updatedAmount,
            date: date,
            category: selectedCategory),
        refreshCategory: expense.category);
  }
}
