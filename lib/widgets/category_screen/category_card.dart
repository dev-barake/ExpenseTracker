import 'package:flutter/material.dart';
import '../../models/ex_category.dart';
import '../../screens/expense_screen.dart';
import 'package:intl/intl.dart';
import '../../constants/icons.dart';
import '../../models/database_provider.dart';
import '../app_notification.dart';
import 'package:provider/provider.dart';

class Categorycard extends StatelessWidget {
  final ExpenseCategory category;
  const Categorycard(this.category, {super.key});

  Future<void> _deleteCategory(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text("Delete ${category.title}?"),
        content: const Text(
          "This permanently deletes the category, every expense in it, and its Money Plan mapping.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text("Cancel"),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            child: const Text("Delete everything"),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await context.read<DatabaseProvider>().deleteCategory(category.title);
      if (context.mounted) {
        showAppNotification(
            context, "Category and associated expenses deleted.",
            error: false);
      }
    } on ArgumentError catch (error) {
      if (context.mounted) {
        showAppNotification(
            context, error.message?.toString() ?? "Unable to delete category.");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final canDelete = !icons.containsKey(category.title);
    final palette = <Color>[
      scheme.primary,
      scheme.secondary,
      scheme.tertiary,
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xffb2e66f)
          : const Color(0xff4d8f18),
    ];
    final paletteIndex = category.title.codeUnits.fold<int>(
          0,
          (sum, unit) => sum + unit,
        ) %
        palette.length;
    final accent = palette[paletteIndex];
    final amount = NumberFormat.currency(locale: "en_IN", symbol: "Ksh ")
        .format(category.totalAmount);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        onTap: () {
          Navigator.of(context).pushNamed(
            ExpenseScreen.name,
            arguments: category.title,
          );
        },
        leading: CircleAvatar(
          backgroundColor: accent.withAlpha(
            Theme.of(context).brightness == Brightness.dark ? 55 : 32,
          ),
          child: Icon(category.icon, color: accent),
        ),
        title: Text(category.title),
        subtitle: Text("${category.entries} entries • $amount"),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (canDelete)
              PopupMenuButton<String>(
                tooltip: "Category options",
                onSelected: (value) {
                  if (value == "delete") _deleteCategory(context);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: "delete",
                    child: Text("Delete category and expenses"),
                  ),
                ],
              ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}
