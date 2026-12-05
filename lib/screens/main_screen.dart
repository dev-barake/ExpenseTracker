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
      backgroundColor: const Color.fromARGB(255, 1, 127, 108),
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
              backgroundColor: const Color.fromARGB(255, 1, 125, 167),
              foregroundColor: const Color.fromARGB(255, 0, 255, 119),
            ),
            onPressed: () {
              showExpenseDialogBox(context);
            },
            child: Text('Add Expense'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: Colors.black87,
              foregroundColor: Colors.orange,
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
