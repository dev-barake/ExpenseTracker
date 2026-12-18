import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../constants/icons.dart';
import './ex_category.dart';
import './expense.dart';
import './money_plan_models.dart';
import './mpesa_inbox_transaction.dart';
import './income_transaction.dart';

class DatabaseProvider with ChangeNotifier {
  String _searchText = '';
  String get searchText => _searchText;
  set searchText(String value) {
    _searchText = value;
    notifyListeners();
  }

  List<ExpenseCategory> _categories = [];
  List<ExpenseCategory> get categories => _categories;
  List<Expense> _expense = [];
  List<Expense> get expenses => _searchText.isNotEmpty
      ? _expense
          .where(
              (e) => e.title.toLowerCase().contains(_searchText.toLowerCase()))
          .toList()
      : _expense;

  Database? _database;
  Future<Database> get database async {
    if (_database != null) return _database!;
    final path = join(await getDatabasesPath(), 'expense_tc.db');
    _database = await openDatabase(path,
        version: 10, onCreate: _createDb, onUpgrade: _upgradeDb);
    return _database!;
  }

  static const cTable = 'categoryTable';
  static const eTable = 'expenseTable';
  static const moneyPlanTable = 'moneyPlanSettings';
  static const mappingTable = 'moneyPlanMappings';
  static const savingsTable = 'savingsTransactions';
  static const goalsTable = 'savingsGoals';
  static const goalContributionsTable = 'goalContributions';
  static const mpesaInboxTable = 'mpesaInbox';
  static const incomeTable = 'incomeTransactions';
  static const customAllocationsTable = 'moneyPlanAllocations';
  static const allocationLabelsTable = 'moneyPlanAllocationLabels';

  Future<void> _createDb(Database db, int version) async {
    await db.transaction((txn) async {
      await txn.execute(
          'CREATE TABLE $cTable(title TEXT, entries INTEGER, totalAmount TEXT)');
      await txn.execute(
          'CREATE TABLE $eTable(id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT, amount TEXT, date TEXT, category TEXT)');
      for (final title in icons.keys) {
        await txn.insert(
            cTable, {'title': title, 'entries': 0, 'totalAmount': '0.0'});
      }
      await _createMoneyPlanTables(txn);
    });
  }

  Future<void> _upgradeDb(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) await _createMoneyPlanTables(db);
    if (oldVersion < 3) await _createMpesaInboxTable(db);
    if (oldVersion >= 2 &&
        oldVersion < 4 &&
        await _columnExists(db, savingsTable, 'goalId') == false) {
      await db.execute("ALTER TABLE $savingsTable ADD COLUMN goalId INTEGER");
    }
    if (oldVersion < 5) await _createIncomeTable(db);
    if (oldVersion < 7) await _createCustomAllocationsTable(db);
    if (oldVersion < 8) await _createAllocationLabelsTable(db);
    if (oldVersion < 9 && !await _columnExists(db, moneyPlanTable, 'health')) {
      await db.execute(
          "ALTER TABLE $moneyPlanTable ADD COLUMN health REAL NOT NULL DEFAULT 0");
    }
    if (oldVersion < 10) await _migrateMoneyPlansToMonthly(db);
    if (oldVersion < 6 &&
        !await _columnExists(db, mpesaInboxTable, 'message')) {
      await db.execute(
          "ALTER TABLE $mpesaInboxTable ADD COLUMN message TEXT NOT NULL DEFAULT ''");
    }
  }

  Future<bool> _columnExists(
      DatabaseExecutor db, String table, String column) async {
    final rows = await db.rawQuery('PRAGMA table_info($table)');
    return rows.any((row) => row['name'] == column);
  }

  Future<void> _createMoneyPlanTables(DatabaseExecutor db) async {
    await db.execute(
        'CREATE TABLE IF NOT EXISTS $moneyPlanTable(month TEXT PRIMARY KEY, income REAL NOT NULL, frequency TEXT NOT NULL, mustHaves REAL NOT NULL, retirement REAL NOT NULL, emergency REAL NOT NULL, lifestyle REAL NOT NULL, health REAL NOT NULL DEFAULT 0, rollover TEXT NOT NULL DEFAULT \'leave\')');
    await db.execute(
        'CREATE TABLE IF NOT EXISTS $mappingTable(category TEXT PRIMARY KEY, bucket TEXT NOT NULL)');
    await db.execute(
        'CREATE TABLE IF NOT EXISTS savingsTransactions(id INTEGER PRIMARY KEY AUTOINCREMENT, amount REAL NOT NULL, bucket TEXT NOT NULL, date TEXT NOT NULL, description TEXT NOT NULL, goalId INTEGER)');
    await db.execute(
        'CREATE TABLE IF NOT EXISTS $goalsTable(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, targetAmount REAL NOT NULL, targetDate TEXT NOT NULL, description TEXT NOT NULL DEFAULT \'\')');
    await db.execute(
        'CREATE TABLE IF NOT EXISTS $goalContributionsTable(id INTEGER PRIMARY KEY AUTOINCREMENT, goalId INTEGER NOT NULL, amount REAL NOT NULL, date TEXT NOT NULL, description TEXT NOT NULL DEFAULT \'\', FOREIGN KEY(goalId) REFERENCES $goalsTable(id) ON DELETE CASCADE)');
    await _createMpesaInboxTable(db);
    await _createIncomeTable(db);
    await _createCustomAllocationsTable(db);
    await _createAllocationLabelsTable(db);
  }

  Future<void> _migrateMoneyPlansToMonthly(Database db) async {
    final columns = await db.rawQuery("PRAGMA table_info($moneyPlanTable)");
    if (!columns.any((row) => row['name'] == 'id')) return;
    final legacyTable = "${moneyPlanTable}_legacy";
    await db.execute("ALTER TABLE $moneyPlanTable RENAME TO $legacyTable");
    await db.execute(
        "CREATE TABLE $moneyPlanTable(month TEXT PRIMARY KEY, income REAL NOT NULL, frequency TEXT NOT NULL, mustHaves REAL NOT NULL, retirement REAL NOT NULL, emergency REAL NOT NULL, lifestyle REAL NOT NULL, health REAL NOT NULL DEFAULT 0, rollover TEXT NOT NULL DEFAULT 'leave')");
    final currentMonth = _monthKey(DateTime.now());
    await db.execute(
        "INSERT INTO $moneyPlanTable(month, income, frequency, mustHaves, retirement, emergency, lifestyle, health, rollover) SELECT ?, income, frequency, mustHaves, retirement, emergency, lifestyle, health, rollover FROM $legacyTable",
        [currentMonth]);
    await db.execute("DROP TABLE $legacyTable");
  }

  String _monthKey(DateTime month) =>
      "${month.year.toString().padLeft(4, '0')}-${month.month.toString().padLeft(2, '0')}";

  Future<void> _createCustomAllocationsTable(DatabaseExecutor db) async {
    await db.execute(
        'CREATE TABLE IF NOT EXISTS $customAllocationsTable(name TEXT PRIMARY KEY, percentage REAL NOT NULL)');
  }

  Future<void> _createAllocationLabelsTable(DatabaseExecutor db) async {
    await db.execute(
        'CREATE TABLE IF NOT EXISTS $allocationLabelsTable(bucket TEXT PRIMARY KEY, name TEXT NOT NULL)');
  }

  Future<void> _createIncomeTable(DatabaseExecutor db) async {
    await db.execute(
        'CREATE TABLE IF NOT EXISTS $incomeTable(id INTEGER PRIMARY KEY AUTOINCREMENT, amount REAL NOT NULL, date TEXT NOT NULL, description TEXT NOT NULL, reference TEXT UNIQUE)');
  }

  Future<void> _createMpesaInboxTable(DatabaseExecutor db) async {
    await db.execute(
        "CREATE TABLE IF NOT EXISTS mpesaInbox(reference TEXT PRIMARY KEY, amount REAL NOT NULL, date TEXT NOT NULL, direction TEXT NOT NULL, sender TEXT NOT NULL, status TEXT NOT NULL DEFAULT 'pending', reviewedAt TEXT, allocation TEXT, message TEXT NOT NULL DEFAULT '')");
  }

  Future<List<ExpenseCategory>> fetchCategories() async {
    final db = await database;
    final data = await db.query(cTable);
    _categories = data
        .map(
            (row) => ExpenseCategory.fromString(Map<String, dynamic>.from(row)))
        .toList();
    return _categories;
  }

  Future<void> addCategory(String title) async {
    final name = title.trim();
    if (name.isEmpty) throw ArgumentError("Category name cannot be empty.");
    await fetchCategories();
    if (_categories.any(
        (category) => category.title.toLowerCase() == name.toLowerCase())) {
      throw ArgumentError("A category with this name already exists.");
    }
    final db = await database;
    await db
        .insert(cTable, {"title": name, "entries": 0, "totalAmount": "0.0"});
    await fetchCategories();
    notifyListeners();
  }

  Future<void> deleteCategory(String title) async {
    final name = title.trim();
    if (icons.containsKey(name)) {
      throw ArgumentError("Built-in categories cannot be deleted.");
    }
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(eTable, where: "category = ?", whereArgs: [name]);
      await txn.delete(mappingTable, where: "category = ?", whereArgs: [name]);
      await txn.delete(cTable, where: "title = ?", whereArgs: [name]);
    });
    await fetchCategories();
    await fetchAllExpenses();
    notifyListeners();
  }

  Future<void> updateCategory(
      String category, int entries, double totalAmount) async {
    final db = await database;
    await db.update(
        cTable, {'entries': entries, 'totalAmount': totalAmount.toString()},
        where: 'title = ?', whereArgs: [category]);
    final index = _categories.indexWhere((e) => e.title == category);
    if (index >= 0) {
      _categories[index].entries = entries;
      _categories[index].totalAmount = totalAmount;
    }
    notifyListeners();
  }

  Future<int> addExpense(Expense exp) async {
    if (!exp.amount.isFinite ||
        exp.amount <= 0 ||
        exp.title.trim().isEmpty ||
        exp.category.trim().isEmpty) {
      throw ArgumentError(
          'Expense must have a finite positive amount, title, and category.');
    }

    final db = await database;
    var id = 0;
    await db.transaction((txn) async {
      final categoryRows = await txn.query(cTable,
          where: 'title = ?', whereArgs: [exp.category], limit: 1);
      if (categoryRows.isEmpty) {
        await txn.insert(cTable,
            {'title': exp.category, 'entries': 0, 'totalAmount': '0.0'});
      }

      id = await txn.insert(eTable, exp.toMap());
      final expenseRows = await txn.query(eTable,
          columns: ['amount'],
          where: 'category = ?',
          whereArgs: [exp.category]);
      var total = 0.0;
      for (final row in expenseRows) {
        final amount = double.tryParse(row['amount']?.toString() ?? '');
        if (amount != null && amount.isFinite) total += amount;
      }
      await txn.update(cTable,
          {'entries': expenseRows.length, 'totalAmount': total.toString()},
          where: 'title = ?', whereArgs: [exp.category]);
    });

    await fetchCategories();
    await fetchAllExpenses();
    notifyListeners();
    return id;
  }

  Future<void> updateExpense(Expense exp, {String? refreshCategory}) async {
    if (!exp.amount.isFinite ||
        exp.amount <= 0 ||
        exp.title.trim().isEmpty ||
        exp.category.trim().isEmpty) {
      throw ArgumentError('Invalid expense.');
    }
    final db = await database;
    final rows = await db.query(eTable, where: 'id = ?', whereArgs: [exp.id]);
    if (rows.isEmpty) throw StateError('Expense no longer exists.');
    final old = Expense.fromString(Map<String, dynamic>.from(rows.first));

    await fetchCategories();
    if (!_categories.any((category) => category.title == exp.category)) {
      await addCategory(exp.category);
    }
    await db.update(eTable, exp.toMap(), where: 'id = ?', whereArgs: [exp.id]);
    await _recalculateCategory(old.category);
    await _recalculateCategory(exp.category);
    if (refreshCategory == null) {
      await fetchAllExpenses();
    } else {
      await fetchExpenses(refreshCategory);
    }
    notifyListeners();
  }

  Future<void> deleteExpense(int expId, String category, double amount) async {
    final db = await database;
    await db.transaction((txn) async {
      final rows = await txn.query(eTable, where: 'id = ?', whereArgs: [expId]);
      if (rows.isEmpty) throw StateError('Expense no longer exists.');
      final storedCategory = rows.first['category']?.toString() ?? category;
      await txn.delete(eTable, where: 'id = ?', whereArgs: [expId]);
      final remaining = await txn.query(eTable,
          columns: ['amount'],
          where: 'category = ?',
          whereArgs: [storedCategory]);
      var total = 0.0;
      for (final row in remaining) {
        final value = double.tryParse(row['amount']?.toString() ?? '');
        if (value != null && value.isFinite) total += value;
      }
      await txn.update(cTable,
          {'entries': remaining.length, 'totalAmount': total.toString()},
          where: 'title = ?', whereArgs: [storedCategory]);
    });
    await fetchCategories();
    await fetchAllExpenses();
    notifyListeners();
  }

  Future<void> _recalculateCategory(String category) async {
    final db = await database;
    final rows = await db.query(eTable,
        columns: ['amount'], where: 'category = ?', whereArgs: [category]);
    final total = rows.fold<double>(
        0, (sum, row) => sum + (double.tryParse('${row['amount']}') ?? 0));
    await db.update(
        cTable, {'entries': rows.length, 'totalAmount': total.toString()},
        where: 'title = ?', whereArgs: [category]);
    final index = _categories.indexWhere((e) => e.title == category);
    if (index >= 0) {
      _categories[index].entries = rows.length;
      _categories[index].totalAmount = total;
    }
  }

  Future<List<Expense>> fetchExpenses(String category) async {
    final db = await database;
    final data =
        await db.query(eTable, where: 'category = ?', whereArgs: [category]);
    _expense = data
        .map((row) => Expense.fromString(Map<String, dynamic>.from(row)))
        .toList();
    return _expense;
  }

  Future<List<Expense>> fetchAllExpenses() async {
    final db = await database;
    final data = await db.query(eTable, orderBy: 'date DESC');
    _expense = data
        .map((row) => Expense.fromString(Map<String, dynamic>.from(row)))
        .toList();
    return _expense;
  }

  ExpenseCategory findCategory(String title) =>
      _categories.firstWhere((e) => e.title == title);
  double calculateTotalExpenses() =>
      _categories.fold(0, (sum, e) => sum + e.totalAmount);
  Map<String, dynamic> calculateEntriesAndAmount(String category) {
    final list = _expense.where((e) => e.category == category);
    return {
      "entries": list.length,
      "totalAmount": list.fold<double>(0, (s, e) => s + e.amount)
    };
  }

  List<Map<String, dynamic>> calculateWeekExpense() => List.generate(7, (i) {
        final day = DateTime.now().subtract(Duration(days: i));
        final amount = _expense
            .where((e) =>
                e.date.year == day.year &&
                e.date.month == day.month &&
                e.date.day == day.day)
            .fold<double>(0, (s, e) => s + e.amount);
        return {'day': day, 'amount': amount};
      });

  static const defaultPercentages = <MoneyPlanBucket, double>{
    MoneyPlanBucket.mustHaves: 45,
    MoneyPlanBucket.retirement: 15,
    MoneyPlanBucket.emergency: 10,
    MoneyPlanBucket.lifestyle: 20,
    MoneyPlanBucket.health: 10
  };

  Future<MoneyPlanSettings?> getMoneyPlanSettings(DateTime month) async {
    final db = await database;
    final rows = await db.query(moneyPlanTable,
        where: 'month = ?', whereArgs: [_monthKey(month)]);
    if (rows.isEmpty) return null;
    final r = rows.first;
    double value(Object? raw) {
      final parsed = raw is num ? raw.toDouble() : double.tryParse('$raw');
      return parsed != null && parsed.isFinite ? parsed : 0;
    }

    final labelRows = await db.query(allocationLabelsTable);
    final allocationLabels = <MoneyPlanBucket, String>{};
    for (final row in labelRows) {
      final bucketName = row['bucket']?.toString();
      final label = row['name']?.toString().trim() ?? '';
      final matches =
          MoneyPlanBucket.values.where((bucket) => bucket.name == bucketName);
      if (matches.isNotEmpty && label.isNotEmpty) {
        allocationLabels[matches.first] = label;
      }
    }

    final customRows = await db.query(customAllocationsTable);
    final customAllocations = <String, double>{};
    for (final row in customRows) {
      final name = row['name']?.toString().trim() ?? '';
      final percentage = value(row['percentage']);
      if (name.isNotEmpty) customAllocations[name] = percentage;
    }
    return MoneyPlanSettings(
        income: value(r['income']),
        frequency: IncomeFrequencyLabel.fromValue(r['frequency']?.toString()),
        percentages: {
          MoneyPlanBucket.mustHaves: value(r['mustHaves']),
          MoneyPlanBucket.retirement: value(r['retirement']),
          MoneyPlanBucket.emergency: value(r['emergency']),
          MoneyPlanBucket.lifestyle: value(r['lifestyle']),
          MoneyPlanBucket.health: value(r['health'])
        },
        rollover: r['rollover']?.toString() ?? 'leave',
        customAllocations: customAllocations,
        allocationLabels: allocationLabels);
  }

  Future<void> saveMoneyPlanSettings(
      MoneyPlanSettings settings, DateTime month) async {
    final allPercentages = [
      ...settings.percentages.values,
      ...settings.customAllocations.values,
    ];
    final total = allPercentages.fold<double>(0, (a, b) => a + b);
    final percentagesAreFinite =
        allPercentages.every((value) => value.isFinite);
    if (!settings.income.isFinite ||
        settings.income <= 0 ||
        !percentagesAreFinite ||
        (total - 100).abs() > .001 ||
        settings.percentages.values.any((value) => value < 0)) {
      throw ArgumentError(
          'Allocations must total 100% and income must be finite and greater than zero.');
    }
    final db = await database;
    await db.insert(
        moneyPlanTable,
        {
          'month': _monthKey(month),
          'income': settings.income,
          'frequency': settings.frequency.value,
          'mustHaves': settings.percentages[MoneyPlanBucket.mustHaves],
          'retirement': settings.percentages[MoneyPlanBucket.retirement],
          'emergency': settings.percentages[MoneyPlanBucket.emergency],
          'lifestyle': settings.percentages[MoneyPlanBucket.lifestyle],
          'health': settings.percentages[MoneyPlanBucket.health],
          'rollover': settings.rollover
        },
        conflictAlgorithm: ConflictAlgorithm.replace);
    await db.delete(allocationLabelsTable);
    for (final entry in settings.allocationLabels.entries) {
      final label = entry.value.trim();
      if (label.isNotEmpty) {
        await db.insert(allocationLabelsTable, {
          'bucket': entry.key.name,
          'name': label,
        });
      }
    }
    await db.delete(customAllocationsTable);
    for (final entry in settings.customAllocations.entries) {
      await db.insert(customAllocationsTable, {
        'name': entry.key.trim(),
        'percentage': entry.value,
      });
    }
  }

  Future<Map<String, String>> getCategoryMappings() async {
    final db = await database;
    final rows = await db.query(mappingTable);
    final mappings = <String, String>{};
    for (final row in rows) {
      final category = row['category'];
      final allocation = row['bucket'];
      if (category is String && allocation is String && allocation.isNotEmpty) {
        mappings[category] = allocation;
      }
    }
    return mappings;
  }

  Future<void> saveCategoryMapping(String category, String allocation) async {
    final name = allocation.trim();
    if (category.trim().isEmpty || name.isEmpty) {
      throw ArgumentError('Category and allocation are required.');
    }
    final db = await database;
    await db.insert(
      mappingTable,
      {'category': category.trim(), 'bucket': name},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteCategoryMapping(String category) async {
    final db = await database;
    await db.delete(mappingTable, where: 'category = ?', whereArgs: [category]);
  }

  Future<List<SavingsTransaction>> getSavingsTransactions(
      DateTime month) async {
    final db = await database;
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1);
    final rows = await db.query(savingsTable,
        where: 'date >= ? AND date < ?',
        whereArgs: [start.toIso8601String(), end.toIso8601String()],
        orderBy: 'date DESC');
    final result = <SavingsTransaction>[];
    for (final r in rows) {
      final bucketName = r['bucket'];
      final dateValue = r['date'];
      final amountValue = r['amount'];
      final matches = bucketName is String
          ? MoneyPlanBucket.values.where((bucket) => bucket.name == bucketName)
          : const <MoneyPlanBucket>[];
      final date = dateValue is String ? DateTime.tryParse(dateValue) : null;
      if (r['id'] is! int ||
          amountValue is! num ||
          date == null ||
          r['description'] is! String ||
          matches.isEmpty) {
        continue;
      }
      result.add(SavingsTransaction(
          id: r['id'] as int,
          amount: amountValue.toDouble(),
          bucket: matches.first,
          date: date,
          description: r['description'] as String,
          goalId: r['goalId'] as int?));
    }
    return result;
  }

  Future<void> addSavingsTransaction(SavingsTransaction t) async {
    final db = await database;
    if (!t.amount.isFinite || t.amount <= 0) {
      throw ArgumentError(
          'Savings amount must be finite and greater than zero.');
    }
    await db.insert(savingsTable, {
      "amount": t.amount,
      "bucket": t.bucket.name,
      "date": t.date.toIso8601String(),
      "description": t.description,
      "goalId": t.goalId
    });
  }

  Future<bool> saveMpesaPending(MpesaPendingTransaction transaction) async {
    final db = await database;
    return db.transaction((txn) async {
      final existing = await txn.query(
        mpesaInboxTable,
        columns: ['reference', 'message'],
        where: 'reference = ?',
        whereArgs: [transaction.reference],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        final storedMessage = existing.first['message']?.toString() ?? '';
        if (storedMessage.isEmpty && transaction.message.isNotEmpty) {
          await txn.update(
            mpesaInboxTable,
            {'message': transaction.message},
            where: 'reference = ?',
            whereArgs: [transaction.reference],
          );
        }
        return false;
      }

      final reference = transaction.reference;
      final incomeRows = await txn.query(
        incomeTable,
        columns: ['reference'],
        where: 'reference = ?',
        whereArgs: [reference],
        limit: 1,
      );
      final expenseRows = await txn.query(
        eTable,
        columns: ['id'],
        where: 'title = ?',
        whereArgs: ['M-Pesa $reference'],
        limit: 1,
      );
      final savingsRows = await txn.query(
        savingsTable,
        columns: ['id'],
        where: 'description = ?',
        whereArgs: ['M-Pesa $reference'],
        limit: 1,
      );
      final allocation = incomeRows.isNotEmpty
          ? 'income'
          : expenseRows.isNotEmpty
              ? 'expense'
              : savingsRows.isNotEmpty
                  ? 'saving'
                  : null;
      final status = allocation ?? 'pending';
      final rowId = await txn.insert(
        mpesaInboxTable,
        {
          ...transaction.toMap(),
          'status': status,
          'allocation': allocation,
          if (allocation != null)
            'reviewedAt': DateTime.now().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
      return rowId > 0;
    });
  }

  Future<List<MpesaPendingTransaction>> getMpesaTransactions() async {
    final db = await database;
    final rows = await db.query(mpesaInboxTable, orderBy: 'date DESC');
    return rows.map(MpesaPendingTransaction.fromMap).toList();
  }

  Future<List<MpesaPendingTransaction>> getPendingMpesaTransactions() async {
    final db = await database;
    final rows = await db.query(mpesaInboxTable,
        where: 'status = ?', whereArgs: ['pending'], orderBy: 'date DESC');
    return rows.map(MpesaPendingTransaction.fromMap).toList();
  }

  Future<void> markMpesaTransactionReviewed(
      String reference, String allocation) async {
    final db = await database;
    await db.update(
        mpesaInboxTable,
        {
          'status': allocation,
          'allocation': allocation,
          'reviewedAt': DateTime.now().toIso8601String()
        },
        where: 'reference = ?',
        whereArgs: [reference]);
  }

  Future<bool> processMpesaTransaction({
    required MpesaPendingTransaction transaction,
    required String action,
    String? category,
    MoneyPlanBucket? bucket,
  }) async {
    if (!transaction.amount.isFinite || transaction.amount <= 0) {
      throw ArgumentError(
          'M-Pesa amount must be finite and greater than zero.');
    }
    if (transaction.direction == 'received' &&
        action != 'income' &&
        action != 'ignore') {
      throw ArgumentError(
          'Received M-Pesa transactions must be recorded as income or ignored.');
    }
    if (transaction.direction == 'sent' &&
        action != 'expense' &&
        action != 'ignore') {
      throw ArgumentError(
          'Sent M-Pesa transactions must be recorded as an expense or ignored.');
    }

    final db = await database;
    var processed = false;
    await db.transaction((txn) async {
      final inboxRows = await txn.query(mpesaInboxTable,
          columns: ['status'],
          where: 'reference = ?',
          whereArgs: [transaction.reference],
          limit: 1);
      if (inboxRows.isEmpty || inboxRows.first['status'] != 'pending') return;

      if (action == 'income') {
        await txn.insert(incomeTable, {
          'amount': transaction.amount,
          'date': transaction.date.toIso8601String(),
          'description': 'M-Pesa ${transaction.reference}',
          'reference': transaction.reference
        });
      } else if (action == 'expense') {
        final expenseCategory = category == null || category.trim().isEmpty
            ? 'Other expenses'
            : category.trim();
        final categoryRows = await txn.query(cTable,
            where: 'title = ?', whereArgs: [expenseCategory], limit: 1);
        if (categoryRows.isEmpty) {
          await txn.insert(cTable,
              {'title': expenseCategory, 'entries': 0, 'totalAmount': '0.0'});
        }
        await txn.insert(eTable, {
          'title': 'M-Pesa ${transaction.reference}',
          'amount': transaction.amount.toString(),
          'date': transaction.date.toIso8601String(),
          'category': expenseCategory
        });
        final expenseRows = await txn.query(eTable,
            columns: ['amount'],
            where: 'category = ?',
            whereArgs: [expenseCategory]);
        var total = 0.0;
        for (final row in expenseRows) {
          final amount = double.tryParse(row['amount']?.toString() ?? '');
          if (amount != null && amount.isFinite) total += amount;
        }
        await txn.update(cTable,
            {'entries': expenseRows.length, 'totalAmount': total.toString()},
            where: 'title = ?', whereArgs: [expenseCategory]);
      } else if (action == 'saving') {
        await txn.insert(savingsTable, {
          'amount': transaction.amount,
          'bucket': (bucket ?? MoneyPlanBucket.emergency).name,
          'date': transaction.date.toIso8601String(),
          'description': 'M-Pesa ${transaction.reference}'
        });
      } else if (action != 'ignore') {
        throw ArgumentError('Unknown M-Pesa allocation: $action');
      }

      await txn.update(
          mpesaInboxTable,
          {
            'status': action,
            'allocation': action,
            'reviewedAt': DateTime.now().toIso8601String()
          },
          where: 'reference = ?',
          whereArgs: [transaction.reference]);
      processed = true;
    });

    if (processed) {
      await fetchCategories();
      await fetchAllExpenses();
      notifyListeners();
    }
    return processed;
  }

  Future<List<IncomeTransaction>> getIncomeTransactions(DateTime month) async {
    final db = await database;
    final rows = await db.query(incomeTable, orderBy: 'date DESC');
    final result = <IncomeTransaction>[];
    for (final row in rows) {
      final amount = row['amount'] is num
          ? (row['amount'] as num).toDouble()
          : double.tryParse('${row['amount']}');
      final date = DateTime.tryParse('${row['date']}');
      if (amount == null || !amount.isFinite || date == null) continue;
      if (date.year == month.year && date.month == month.month) {
        result.add(IncomeTransaction(
          id: row['id'] is int ? row['id'] as int : null,
          amount: amount,
          date: date,
          description: row['description']?.toString() ?? 'Income',
          reference: row['reference']?.toString(),
        ));
      }
    }
    return result;
  }

  Future<double> getMonthlyIncomeTotal(DateTime month) async {
    final transactions = await getIncomeTransactions(month);
    return transactions.fold<double>(0, (sum, item) => sum + item.amount);
  }

  Future<List<SavingsGoal>> getSavingsGoals() async {
    final db = await database;
    final rows = await db.query(goalsTable, orderBy: 'targetDate ASC');
    final result = <SavingsGoal>[];
    for (final r in rows) {
      final id = r['id'];
      final targetAmount = r['targetAmount'];
      final targetDate = DateTime.tryParse(r['targetDate']?.toString() ?? '');
      final parsedTarget = targetAmount is num
          ? targetAmount.toDouble()
          : double.tryParse('$targetAmount');
      if (id is! int ||
          targetDate == null ||
          parsedTarget == null ||
          !parsedTarget.isFinite ||
          parsedTarget <= 0) {
        continue;
      }
      final sums = await db.rawQuery(
          'SELECT SUM(amount) AS total FROM $goalContributionsTable WHERE goalId = ?',
          [id]);
      final rawSaved = sums.first['total'];
      final saved =
          rawSaved is num && rawSaved.isFinite ? rawSaved.toDouble() : 0.0;
      result.add(SavingsGoal(
          id: id,
          name: r['name']?.toString() ?? 'Unnamed goal',
          targetAmount: parsedTarget,
          targetDate: targetDate,
          description: r['description']?.toString() ?? '',
          savedAmount: saved));
    }
    return result;
  }

  Future<void> addSavingsGoal(SavingsGoal goal) async {
    if (goal.name.trim().isEmpty ||
        !goal.targetAmount.isFinite ||
        goal.targetAmount <= 0) {
      throw ArgumentError(
          'Savings goal needs a name and finite positive target amount.');
    }
    final db = await database;
    await db.insert(goalsTable, {
      'name': goal.name.trim(),
      'targetAmount': goal.targetAmount,
      'targetDate': goal.targetDate.toIso8601String(),
      'description': goal.description
    });
  }

  Future<void> updateSavingsGoal(SavingsGoal goal) async {
    if (goal.id == null ||
        goal.name.trim().isEmpty ||
        !goal.targetAmount.isFinite ||
        goal.targetAmount <= 0) {
      throw ArgumentError("Invalid savings goal.");
    }
    final db = await database;
    await db.update(
        goalsTable,
        {
          "name": goal.name,
          "targetAmount": goal.targetAmount,
          "targetDate": goal.targetDate.toIso8601String(),
          "description": goal.description
        },
        where: "id = ?",
        whereArgs: [goal.id]);
  }

  Future<void> deleteSavingsGoal(int id) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(savingsTable, where: "goalId = ?", whereArgs: [id]);
      await txn
          .delete(goalContributionsTable, where: "goalId = ?", whereArgs: [id]);
      await txn.delete(goalsTable, where: "id = ?", whereArgs: [id]);
    });
  }

  Future<void> addGoalContribution(int goalId, double amount,
      {String description = ''}) async {
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError('Contribution must be finite and greater than zero.');
    }
    final db = await database;
    await db.insert(goalContributionsTable, {
      'goalId': goalId,
      'amount': amount,
      'date': DateTime.now().toIso8601String(),
      'description': description
    });
  }

  Future<void> addGoalContributionAndSavings(
      int goalId, SavingsTransaction transaction) async {
    if (transaction.amount <= 0 || !transaction.amount.isFinite) {
      throw ArgumentError("Contribution must be greater than zero.");
    }
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert(savingsTable, {
        "amount": transaction.amount,
        "goalId": goalId,
        "bucket": transaction.bucket.name,
        "date": transaction.date.toIso8601String(),
        "description": transaction.description
      });
      await txn.insert(goalContributionsTable, {
        "goalId": goalId,
        "amount": transaction.amount,
        "date": transaction.date.toIso8601String(),
        "description": transaction.description
      });
    });
  }

  Future<double> getMonthlyExpenseTotal(DateTime month) async {
    final db = await database;
    final rows = await db.query(eTable, columns: ['amount', 'date']);
    var total = 0.0;
    for (final row in rows) {
      final date = DateTime.tryParse(row['date']?.toString() ?? '');
      final amount = double.tryParse(row['amount']?.toString() ?? '');
      if (date != null &&
          amount != null &&
          amount.isFinite &&
          date.year == month.year &&
          date.month == month.month) {
        total += amount;
      }
    }
    return total;
  }
}
