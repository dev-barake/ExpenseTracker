import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:flutter/material.dart';
import '../expense.dart';

class DatabaseHelper {
  static Database? _database;

  Future<Database> get database async {
    _database ??= await _initDB();
    return _database!;
  }

  static final DatabaseHelper instance = DatabaseHelper._();

  DatabaseHelper._();

  Future<Database> _initDB() async {
    String path = join(await getDatabasesPath(), 'expense_tracker.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        // Create categories table
        await db.execute('''
          CREATE TABLE categories(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT,
            color INTEGER
          )
        ''');

        // Create expenses table
        await db.execute('''
          CREATE TABLE expenses(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            categoryId INTEGER,
            name TEXT,
            amount REAL,
            date TEXT,
            FOREIGN KEY (categoryId) REFERENCES categories (id)
          )
        ''');

        // Create settings table for total income
        await db.execute('''
          CREATE TABLE settings(
            id INTEGER PRIMARY KEY CHECK (id = 1),
            totalIncome REAL
          )
        ''');

        // Insert initial settings
        await db.insert('settings', {'id': 1, 'totalIncome': 0.0});
      },
    );
  }

  // Category methods
  Future<int> insertCategory(String name, Color color) async {
    final db = await database;
    return await db.insert('categories', {
      'name': name,
      'color': color.value,
    });
  }

  Future<List<ExpenseCategory>> getCategories() async {
    final db = await database;
    final List<Map<String, dynamic>> categoryMaps =
        await db.query('categories');

    List<ExpenseCategory> categories = [];

    for (var categoryMap in categoryMaps) {
      final expenses = await getExpensesForCategory(categoryMap['id']);
      categories.add(ExpenseCategory(
        name: categoryMap['name'],
        color: Color(categoryMap['color']),
        expenses: expenses,
      ));
    }

    return categories;
  }

  Future<void> deleteCategory(String name) async {
    final db = await database;
    await db.delete(
      'categories',
      where: 'name = ?',
      whereArgs: [name],
    );
  }

  // Expense methods
  Future<void> insertExpense(String categoryName, Expense expense) async {
    final db = await database;
    final categoryId = await getCategoryId(categoryName);

    // Ensure expense properties are valid
    if (expense.name.trim().isEmpty ||
        !expense.amount.isFinite ||
        expense.amount <= 0) {
      throw Exception('Invalid expense data');
    }

    await db.insert('expenses', {
      'categoryId': categoryId,
      'name': expense.name,
      'amount': expense.amount,
      'date': expense.date.toIso8601String(),
    });
  }

  Future<List<Expense>> getExpensesForCategory(int categoryId) async {
    final db = await database;
    final List<Map<String, dynamic>> expenseMaps = await db.query(
      'expenses',
      where: 'categoryId = ?',
      whereArgs: [categoryId],
    );

    return expenseMaps
        .map((map) => Expense(
              name: map['name'],
              amount: map['amount'],
              date: DateTime.parse(map['date']),
            ))
        .toList();
  }

  Future<int> getCategoryId(String name) async {
    final db = await database;
    final List<Map<String, dynamic>> result = await db.query(
      'categories',
      columns: ['id'],
      where: 'name = ?',
      whereArgs: [name],
    );
    if (result.isEmpty) {
      throw Exception('Category not found');
    }
    return result.first['id'];
  }

  // Income methods
  Future<void> updateTotalIncome(double amount) async {
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError('Income must be finite and greater than zero.');
    }
    final db = await database;
    await db.update(
      'settings',
      {'totalIncome': amount},
      where: 'id = ?',
      whereArgs: [1],
    );
  }

  Future<double> getTotalIncome() async {
    final db = await database;
    final result = await db.query('settings', where: 'id = ?', whereArgs: [1]);
    if (result.isEmpty) {
      return 0.0;
    }
    return result.first['totalIncome'] as double;
  }
}
