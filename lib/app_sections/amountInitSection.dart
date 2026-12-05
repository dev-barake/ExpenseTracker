// ignore_for_file: must_be_immutable

import 'package:expense_tracker_app/controllers/expense_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';

class AmountInitSection extends StatelessWidget {
  AmountInitSection({super.key});

  final controller = Get.find<ExpenseController>();
  final incomeValue = TextEditingController();
  double income = 0.00;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.all(10),
      padding: EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: Colors.grey.shade300,
      ),
      child: Column(
        children: [
          //const SizedBox(height: 15,),
          Row(
            children: [
              SizedBox(width: 5),
              Expanded(
                child: TextField(
                  controller: incomeValue,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Add Income',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 10),
              TextButton(
                style: TextButton.styleFrom(
                  backgroundColor: Colors.amber,
                  foregroundColor: Colors.black,
                ),
                onPressed: () {
                  income = double.tryParse(incomeValue.text) ?? 0.00;
                  if (income >= 0) {
                    income += incomeValue.value as double;
                  }
                },
                child: Text('Add Income'),
              ),
              SizedBox(width: 5),
            ],
          ),
          SizedBox(height: 15),
          Row(
            children: [
              Expanded(
                child: Card(
                  child: Column(
                    children: [
                      SizedBox(height: 5),
                      Text('Total Income'),
                      Text('Ksh $income'),
                      SizedBox(height: 5),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Card(
                  child: Column(
                    children: [
                      SizedBox(height: 5),
                      Text('Total Expense'),
                      Obx(() => Text('Ksh 0.00')),
                      SizedBox(height: 5),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Card(
                  child: Column(
                    children: [
                      SizedBox(height: 5),
                      Text('Remaining Income'),
                      Text('Ksh 0.00'),
                      SizedBox(height: 5),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
