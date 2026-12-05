import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:flutter/services.dart';

import 'database/database_helper.dart';

class Expense {
  final String name;
  final double amount;
  final DateTime date;

  Expense({required this.name, required this.amount, DateTime? date})
      : date = date ?? DateTime.now();
}

class ExpenseCategory {
  final String name;
  final Color color;
  List<Expense> expenses;

  ExpenseCategory({
    required this.name,
    required this.color,
    List<Expense>? expenses,
  }) : expenses = expenses ?? [];

  double get amount => expenses.fold(0, (sum, expense) => sum + expense.amount);
}

class ExpensePage extends StatefulWidget {
  const ExpensePage({super.key});

  @override
  _ExpensePageState createState() => _ExpensePageState();
}

class _ExpensePageState extends State<ExpensePage> {
  final TextEditingController _incomeController = TextEditingController();
  final TextEditingController categoryController = TextEditingController();
  final TextEditingController _expenseNameController = TextEditingController();
  final TextEditingController _expenseAmountController =
      TextEditingController();

  List<ExpenseCategory> categories = [];
  ExpenseCategory? _selectedCategory;
  double _totalIncome = 0.0;
  double _expenses = 0.0;
  double _remaining = 0.0;
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      // Load categories and their expenses
      categories = await _dbHelper.getCategories();

      // Load total income
      _totalIncome = await _dbHelper.getTotalIncome();

      // Calculate totals
      _calculateTotalExpenses();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading data: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _calculateTotalExpenses() {
    _expenses = categories.fold(0, (sum, category) => sum + category.amount);
    _remaining = _totalIncome - _expenses;
    setState(() {});
  }

  Future<void> _addIncome() async {
    final amount = double.tryParse(_incomeController.text.trim());
    if (amount == null || !amount.isFinite || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Enter an income amount greater than zero.')),
      );
      return;
    }

    final updatedIncome = _totalIncome + amount;
    try {
      await _dbHelper.updateTotalIncome(updatedIncome);
      if (!mounted) return;
      setState(() {
        _totalIncome = updatedIncome;
        _incomeController.clear();
      });
      _calculateTotalExpenses();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Income added successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save income: $error')),
        );
      }
    }
  }

  void _showAddCategoryDialog() {
    // Move this inside the StatefulBuilder to make it mutable
    late Color selectedColor = Colors.blue; // Default color

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.grey[800],
              title: const Text(
                'Add New Category',
                style: TextStyle(color: Colors.white),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: categoryController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Category Name',
                      labelStyle: const TextStyle(color: Colors.white),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Colors.white),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Colors.orange),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Select Color',
                    style: TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildColorOption(Colors.red, selectedColor, (color) {
                        setDialogState(() => selectedColor = color);
                      }),
                      _buildColorOption(Colors.pink, selectedColor, (color) {
                        setDialogState(() => selectedColor = color);
                      }),
                      _buildColorOption(Colors.purple, selectedColor, (color) {
                        setDialogState(() => selectedColor = color);
                      }),
                      _buildColorOption(Colors.deepPurple, selectedColor,
                          (color) {
                        setDialogState(() => selectedColor = color);
                      }),
                      _buildColorOption(Colors.indigo, selectedColor, (color) {
                        setDialogState(() => selectedColor = color);
                      }),
                      _buildColorOption(Colors.blue, selectedColor, (color) {
                        setDialogState(() => selectedColor = color);
                      }),
                      _buildColorOption(Colors.cyan, selectedColor, (color) {
                        setDialogState(() => selectedColor = color);
                      }),
                      _buildColorOption(Colors.teal, selectedColor, (color) {
                        setDialogState(() => selectedColor = color);
                      }),
                      _buildColorOption(Colors.green, selectedColor, (color) {
                        setDialogState(() => selectedColor = color);
                      }),
                      _buildColorOption(Colors.amber, selectedColor, (color) {
                        setDialogState(() => selectedColor = color);
                      }),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    categoryController.clear();
                  },
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    if (categoryController.text.isEmpty) {
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        const SnackBar(
                          content: Text('Please enter a category name'),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }

                    // Check for duplicate category names
                    if (categories.any((cat) =>
                        cat.name.toLowerCase() ==
                        categoryController.text.toLowerCase())) {
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        const SnackBar(
                          content:
                              Text('A category with this name already exists'),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }

                    final newCategory = ExpenseCategory(
                      name: categoryController.text,
                      color: selectedColor,
                    );
                    await _dbHelper.insertCategory(
                        newCategory.name, newCategory.color);
                    if (!mounted) return;
                    setState(() => categories.add(newCategory));
                    if (!dialogContext.mounted) return;
                    Navigator.pop(dialogContext);
                    categoryController.clear();
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      const SnackBar(
                        content: Text('Category added successfully'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  },
                  child: const Text(
                    'Add',
                    style: TextStyle(color: Colors.orange),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildColorOption(
      Color color, Color selectedColor, Function(Color) onColorSelected) {
    return GestureDetector(
      onTap: () => onColorSelected(color),
      child: Container(
        width: 40,
        height: 40,
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selectedColor == color ? Colors.white : Colors.transparent,
            width: 2,
          ),
        ),
      ),
    );
  }

  // Add this to your existing build method, where you want the add category button
  Widget _buildAddCategoryButton() {
    return FloatingActionButton(
      onPressed: _showAddCategoryDialog,
      backgroundColor: Colors.orange,
      child: const Icon(Icons.add),
    );
  }

  // Add this to display the categories
  Widget _buildCategoriesList() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Categories',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          if (categories.isEmpty)
            const Text(
              'No categories added yet',
              style: TextStyle(color: Colors.white70),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: categories.map((category) {
                return GestureDetector(
                  onTap: () => _showCategoryExpenses(category),
                  child: Chip(
                    label: Text(
                      '${category.name} (Ksh ${category.amount.toStringAsFixed(2)})',
                      style: const TextStyle(color: Colors.white),
                    ),
                    backgroundColor: category.color,
                    deleteIcon: const Icon(Icons.close, size: 18),
                    onDeleted: () async {
                      setState(() {
                        _dbHelper.deleteCategory(category.name);
                        categories.remove(category);
                        _calculateTotalExpenses();
                      });
                    },
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  void _showAddExpenseDialog() {
    _selectedCategory = null;

    if (categories.isEmpty) {
      // Show message if no categories exist
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add a category first'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          backgroundColor: Colors.grey[800],
          title: const Text(
            'Add New Expense',
            style: TextStyle(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _expenseNameController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Expense Name',
                  labelStyle: const TextStyle(color: Colors.white),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Colors.white),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Colors.orange),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _expenseAmountController,
                style: const TextStyle(color: Colors.white),
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Amount',
                  labelStyle: const TextStyle(color: Colors.white),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Colors.white),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Colors.orange),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              DropdownButtonFormField<ExpenseCategory>(
                value: _selectedCategory,
                dropdownColor: Colors.grey[800],
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Select Category',
                  labelStyle: const TextStyle(color: Colors.white),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Colors.white),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Colors.orange),
                  ),
                ),
                items: categories.map((ExpenseCategory category) {
                  return DropdownMenuItem<ExpenseCategory>(
                    value: category,
                    child: Row(
                      children: [
                        Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: category.color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          category.name,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (ExpenseCategory? newValue) {
                  setState(() {
                    _selectedCategory = newValue;
                  });
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _expenseNameController.clear();
                _expenseAmountController.clear();
                _selectedCategory = null;
              },
              child: const Text(
                'Cancel',
                style: TextStyle(color: Colors.white),
              ),
            ),
            TextButton(
              onPressed: () async {
                final amount =
                    double.tryParse(_expenseAmountController.text.trim());
                if (_expenseNameController.text.trim().isNotEmpty &&
                    amount != null &&
                    amount.isFinite &&
                    amount > 0 &&
                    _selectedCategory != null) {
                  final newExpense = Expense(
                    name: _expenseNameController.text.trim(),
                    amount: amount,
                  );

                  await _dbHelper.insertExpense(
                      _selectedCategory!.name, newExpense);
                  if (!mounted) return;
                  final categoryIndex = categories
                      .indexWhere((c) => c.name == _selectedCategory!.name);
                  if (categoryIndex != -1) {
                    setState(() =>
                        categories[categoryIndex].expenses.add(newExpense));
                    _calculateTotalExpenses();
                  }

                  Navigator.pop(context);
                  _expenseNameController.clear();
                  _expenseAmountController.clear();
                  _selectedCategory = null;

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Expense added successfully'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please fill all fields'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: const Text(
                'Add',
                style: TextStyle(color: Colors.orange),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showCategoryExpenses(ExpenseCategory category) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.grey[800],
          title: Row(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: category.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                category.name,
                style: const TextStyle(color: Colors.white),
              ),
            ],
          ),
          content: Container(
            width: double.maxFinite,
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.5,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total: Ksh ${category.amount.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: category.expenses.isEmpty
                      ? const Center(
                          child: Text(
                            'No expenses in this category',
                            style: TextStyle(color: Colors.white70),
                          ),
                        )
                      : ListView.builder(
                          itemCount: category.expenses.length,
                          itemBuilder: (context, index) {
                            final expense = category.expenses[index];
                            return ListTile(
                              title: Text(
                                expense.name,
                                style: const TextStyle(color: Colors.white),
                              ),
                              subtitle: Text(
                                '${expense.date.day}/${expense.date.month}/${expense.date.year}',
                                style: const TextStyle(color: Colors.white70),
                              ),
                              trailing: Text(
                                'Ksh ${expense.amount.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Close',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  // Add this method to handle logout confirmation
  Future<bool> _onWillPop() async {
    return await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: Colors.grey[800],
            title: const Text(
              'Exit App',
              style: TextStyle(color: Colors.white),
            ),
            content: const Text(
              'Are you sure you want to exit?',
              style: TextStyle(color: Colors.white),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop(false);
                },
                child: const Text(
                  'No',
                  style: TextStyle(color: Colors.white),
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop(true);
                  SystemNavigator.pop(); // This will exit the app
                },
                child: const Text(
                  'Yes',
                  style: TextStyle(color: Colors.orange),
                ),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: Colors.grey[900],
        appBar: AppBar(
          title: const Text(
            'Budget Tracker',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.exit_to_app,
                color: Colors.white), // Changed to exit icon
            onPressed: () {
              _onWillPop(); // Show exit dialog when icon is pressed
            },
          ),
        ),
        body: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                // Income Section
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey[800],
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Add Income',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _incomeController,
                              keyboardType: TextInputType.number,
                              style: const TextStyle(color: Colors.white),
                              decoration: InputDecoration(
                                hintText: 'Enter income amount',
                                hintStyle: TextStyle(color: Colors.grey[400]),
                                filled: true,
                                fillColor: Colors.grey[700],
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(20),
                                  borderSide: BorderSide.none,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 15,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton(
                            onPressed: _addIncome,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 15,
                              ),
                            ),
                            child: const Text('Add Income'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                // Summary Cards
                Row(
                  children: [
                    // Income Card
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.green[700],
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Total Income',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              'Ksh ${_totalIncome.toStringAsFixed(2)}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Expenses Card
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.red[700],
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Total Expenses',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              'Ksh ${_expenses.toStringAsFixed(2)}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Remaining Balance Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue[700],
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Text(
                        'Remaining Balance:',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Ksh ${_remaining.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),

                // Pie Chart Section
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey[800],
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Expense Categories',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (categories.isEmpty ||
                          !categories.any((cat) => cat.amount > 0))
                        const Center(
                          child: Text(
                            'No expenses recorded yet',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 16,
                            ),
                          ),
                        )
                      else
                        SizedBox(
                          height: 300,
                          child: SfCircularChart(
                            backgroundColor: Colors.grey[800],
                            margin: const EdgeInsets.all(0),
                            legend: const Legend(
                              isVisible: true,
                              position: LegendPosition.bottom,
                              textStyle: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                              iconHeight: 12,
                              iconWidth: 12,
                            ),
                            series: <CircularSeries>[
                              PieSeries<ExpenseCategory, String>(
                                dataSource: categories
                                    .where((cat) => cat.amount > 0)
                                    .toList(),
                                pointColorMapper: (ExpenseCategory data, _) =>
                                    data.color,
                                xValueMapper: (ExpenseCategory data, _) =>
                                    data.name,
                                yValueMapper: (ExpenseCategory data, _) =>
                                    data.amount,
                                dataLabelSettings: const DataLabelSettings(
                                  isVisible: true,
                                  textStyle: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                  ),
                                  labelPosition: ChartDataLabelPosition.outside,
                                ),
                                radius: '80%',
                              )
                            ],
                          ),
                        ),
                      const SizedBox(height: 20),
                      _buildCategoriesList(),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Add padding at the bottom to prevent floating button overlap
                const SizedBox(height: 100), // Increased bottom padding
              ],
            ),
          ),
        ),
        floatingActionButton: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              child: FloatingActionButton.extended(
                onPressed: _showAddExpenseDialog,
                backgroundColor: Colors.red,
                heroTag: 'addExpense',
                icon: const Icon(Icons.add_shopping_cart),
                label: const Text(
                  'Add Expense',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            FloatingActionButton.extended(
              onPressed: _showAddCategoryDialog,
              backgroundColor: Colors.orange,
              heroTag: 'addCategory',
              icon: const Icon(Icons.category),
              label: const Text(
                'Add Category',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _incomeController.dispose();
    categoryController.dispose();
    _expenseNameController.dispose();
    _expenseAmountController.dispose();
    super.dispose();
  }
}
