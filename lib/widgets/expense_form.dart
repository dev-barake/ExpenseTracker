import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/database_provider.dart';
import '../models/expense.dart';
import 'package:intl/intl.dart';

class ExpenseForm extends StatefulWidget {
  const ExpenseForm({super.key});

  @override
  State<ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<ExpenseForm> {
  final categories = <String>[];
  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final provider = context.read<DatabaseProvider>();
    final values = await provider.fetchCategories();
    if (mounted)
      setState(() {
        categories
          ..clear()
          ..addAll(values.map((category) => category.title));
        if (!categories.contains(_initialValue) && categories.isNotEmpty) {
          _initialValue = categories.first;
        }
      });
  }

  final _title = TextEditingController();
  final _amount = TextEditingController();
  DateTime? _date;
  String _initialValue = 'Other';
  bool _saving = false;

  _pickDate() async {
    DateTime? pickedDate = await showDatePicker(
        context: context,
        initialDate: DateTime.now(),
        firstDate: DateTime(2022),
        lastDate: DateTime.now());

    if (pickedDate != null && mounted) {
      setState(() {
        _date = pickedDate;
      });
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<DatabaseProvider>(context, listen: false);
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      padding: const EdgeInsets.all(20.0),
      child: SingleChildScrollView(
        child: Column(
          children: [
            //title
            TextField(
              controller: _title,
              decoration: const InputDecoration(
                labelText: 'Title of Expense',
              ),
            ),
            const SizedBox(
              height: 20.0,
            ),
            //amount
            TextField(
              controller: _amount,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Amount Spent'),
            ),
            const SizedBox(
              height: 20.0,
            ),

            //date picker
            Row(
              children: [
                Expanded(
                    child: Text(_date != null
                        ? DateFormat('MMMM dd,yyyy').format(_date!)
                        : 'Select Date')
                    //child:Text(_date != null? DateFormat('MMMM dd,yyyy').format(_date!): 'Select Date'),
                    ),
                IconButton(
                  onPressed: () => _pickDate(),
                  icon: const Icon(Icons.calendar_month),
                )
              ],
            ),

            const SizedBox(height: 20.0),

            Row(
              children: [
                const Expanded(child: Text('Category')),
                Expanded(
                  child: DropdownButton(
                    items: (categories.isEmpty ? <String>['Other'] : categories)
                        .map(
                          (e) => DropdownMenuItem(
                            value: e,
                            child: Text(e),
                          ),
                        )
                        .toList(),
                    value: _initialValue,
                    onChanged: (newValue) {
                      setState(() {
                        _initialValue = newValue!;
                      });
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(
              height: 20.0,
            ),
            ElevatedButton.icon(
              onPressed: _saving
                  ? null
                  : () async {
                      final title = _title.text.trim();
                      final amount = double.tryParse(_amount.text.trim());
                      if (title.isEmpty ||
                          amount == null ||
                          !amount.isFinite ||
                          amount <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text(
                                  'Enter a title and a finite amount greater than zero.')),
                        );
                        return;
                      }

                      setState(() => _saving = true);
                      try {
                        await provider.addExpense(Expense(
                          id: 0,
                          title: title,
                          amount: amount,
                          date: _date ?? DateTime.now(),
                          category: _initialValue.trim().isEmpty
                              ? 'Other'
                              : _initialValue,
                        ));
                        if (mounted) Navigator.of(context).pop();
                      } catch (error) {
                        if (mounted) {
                          setState(() => _saving = false);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content:
                                    Text('Could not save expense: $error')),
                          );
                        }
                      }
                    },
              icon: const Icon(Icons.add),
              label: Text(_saving ? 'Saving...' : 'Add Expense'),
              //style:  const ButtonStyle(foregroundColor: Colors.black38),
              //backgroundColor: Colors.black,
              //foregroundColor: Colors.blue,
            ),
          ],
        ),
      ),
    );
  }
}
