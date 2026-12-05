import 'package:expense_tracker_app/controllers/expense_controller.dart';
import 'package:expense_tracker_app/models/expense_model.dart';
import 'package:flutter/material.dart';

import 'package:get/get.dart';

void showExpenseDialogBox(BuildContext context) {
  final ExpenseController controller = ExpenseController();
  final TextEditingController expenseNameController = TextEditingController();
  final TextEditingController expenseAmountController = TextEditingController();
  final TextEditingController expenseCategoryController =
      TextEditingController();
  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      title: Center(child: Text('Add Expense')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: expenseNameController,
            decoration: InputDecoration(
              labelText: 'Expense Name',
              labelStyle: TextStyle(color: Colors.black),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.black, width: 1),
                borderRadius: BorderRadius.circular(20),
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.black, width: 1),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          SizedBox(height: 10),
          TextField(
            controller: expenseAmountController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Expense Amount',
              labelStyle: TextStyle(color: Colors.black),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.black, width: 1),
                borderRadius: BorderRadius.circular(20),
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.black, width: 1),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          SizedBox(height: 10),
          TextField(
            controller: expenseCategoryController,
            decoration: InputDecoration(
              labelText: 'Expense Category',
              labelStyle: TextStyle(color: Colors.black),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.black, width: 1),
                borderRadius: BorderRadius.circular(20),
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.black, width: 1),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          SizedBox(height: 10),
        ],
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: TextButton(
                style: TextButton.styleFrom(
                  backgroundColor: Color.fromARGB(255, 79, 79, 78),
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  expenseNameController.clear();
                  expenseAmountController.clear();
                  expenseCategoryController.clear();
                  Navigator.pop(context);
                },
                child: Text('Cancel'),
              ),
            ),
            SizedBox(width: 7),
            Expanded(
              child: TextButton(
                style: TextButton.styleFrom(
                  backgroundColor: Color.fromARGB(255, 4, 179, 138),
                  foregroundColor: Colors.black,
                ),
                onPressed: () {
                  if (expenseNameController.text.trim().isEmpty) {
                    Get.snackbar(
                      'error',
                      'Please Enter Expense Name',
                      snackPosition: SnackPosition.BOTTOM,
                      backgroundColor: Colors.blueGrey,
                      colorText: Colors.white,
                      icon: Icon(Icons.check_circle, color: Colors.white),
                      shouldIconPulse: true,
                    );
                    return;
                  }
                  final String expenseName = expenseNameController.text;

                  final double expenseAmount = double.tryParse(
                        expenseAmountController.text.trim(),
                      ) ??
                      0.00;
                  final String expenseCategory = expenseCategoryController.text;
                  if (expenseCategoryController.text.trim().isEmpty) {
                    Get.snackbar(
                      'Error',
                      'Pleae enter Expense Category',
                      snackPosition: SnackPosition.BOTTOM,
                      snackStyle: SnackStyle.FLOATING,
                      backgroundColor: Colors.blueGrey,
                      colorText: Colors.white,
                      icon: Icon(Icons.check_circle, color: Colors.white),
                      shouldIconPulse: true,
                    );
                    return;
                  }
                  controller.addExpense(
                    Expense(
                      expenseName: expenseName,
                      expenseAmount: expenseAmount,
                      expenseCategory: expenseCategory,
                    ),
                  );

                  print(
                    'The following has been saved to the expense list $expenseName , $expenseAmount and $expenseCategory',
                  );
                  expenseNameController.clear();
                  expenseAmountController.clear();
                  expenseCategoryController.clear();
                  Navigator.pop(context);
                  Get.snackbar(
                    'Expense added',
                    'You have added $expenseName costing $expenseAmount for category $expenseCategory',
                    // titleText: Text('Expense Added'),
                    // messageText:Text(''),
                    duration: Duration(seconds: 2),
                    snackPosition: SnackPosition.BOTTOM,
                    icon: Icon(Icons.check_circle, color: Colors.green),
                    shouldIconPulse: true,
                    backgroundColor: Colors.green,
                    colorText: Colors.black,
                  );

                  // Get.defaultDialog(
                  //   title: 'Expense Added',
                  //   middleText:
                  //       'You have added $expenseName costing $expenseAmount for category $expenseCategory',
                  //   textCancel: 'Cancel',
                  //   textConfirm: 'Ok',
                  //   confirmTextColor: Colors.white,
                  //   onConfirm: () => Get.back(),
                  //   onCancel: () => Get.back(),
                  // );
                },
                child: Text('Add'),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
