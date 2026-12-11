import 'package:expense_tracker_app/app_sections/amountInitSection.dart';
import 'package:expense_tracker_app/app_sections/expenseListingSection.dart';
import 'package:expense_tracker_app/dialogs/add_category_dialogbox.dart';
import 'package:expense_tracker_app/dialogs/add_expense_dialogbox.dart';
import 'package:flutter/material.dart';

class MainScreen extends StatelessWidget {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Parrot Code'), centerTitle: true),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [AmountInitSection(), ExpenseListingSection()],
        ),
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
            ),
            onPressed: () {
              showExpenseDialogBox(context);
            },
            child: Text('Add Expense'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor:
                  Theme.of(context).colorScheme.surfaceContainerHigh,
              foregroundColor: Theme.of(context).colorScheme.onSurface,
            ),
            onPressed: () {
              showCategoryDialogBox(context);
            },
            child: Text('Add Category'),
          ),
        ],
      ),
    );
  }
}
