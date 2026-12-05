import 'package:expense_tracker_app/controllers/expense_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ExpenseListingSection extends StatelessWidget {
  ExpenseListingSection({super.key});

  final controller = Get.find<ExpenseController>();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 450,
      margin: EdgeInsets.all(10),
      padding: EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: const Color.fromARGB(255, 166, 138, 138),
      ),
      child: SingleChildScrollView(
        child: Column(
          children: [
            ListView.builder(
              itemCount: controller.expenses.length,
              physics: NeverScrollableScrollPhysics(),
              shrinkWrap: true,
              itemBuilder: (context, index) {
                final expense = controller.expenses[index];
                return ListTile(
                  leading: Icon(Icons.person),
                  trailing: Text(expense.expenseAmount.toStringAsFixed(2)),
                  title: Text(
                    '${expense.id.toString()} ${expense.expenseName}',
                  ),
                  subtitle: Text(expense.expenseCategory),
                );
              },
            ),
          ],
          //   mainAxisSize: MainAxisSize.min,
          //   children: [

          //   ],
        ),
      ),
    );
  }
}
