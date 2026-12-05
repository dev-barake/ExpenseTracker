import 'package:expense_tracker_app/models/expense_model.dart';
import 'package:expense_tracker_app/sqlite_database/database_service.dart';

class ExpenseRepository {
  final DatabaseService _dbService = DatabaseService.instance;

  Future<List<Expense>> getExpenses() async {
    final data = await _dbService.fetchExpenses();
    return data.map((e) => Expense.fromMap(e)).toList();
  }

  Future<void> addExpense(Expense expense) async {
    await _dbService.insertExpense(expense.toMap());
  }

  Future<void> deleteExpense(int id) async {
    await _dbService.deleteExpense(id);
  }
}
