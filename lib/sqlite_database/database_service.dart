import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._constructor();
  static Database? _db;
  DatabaseService._constructor();
  final String expenseId = 'id';
  final String expenseTableName = 'ExpenseTable';
  final String expenseColumnName = 'ExpenseName';
  final String expenseColumnAmount = 'ExpenseAmount';
  final String expenseColumnCategory = 'ExpenseCategory';
  final String categoryId = 'id';
  final String categoryTableName = 'CategoryTable';
  final String categoryColumnName = 'CategoryName';

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await getDatabase();
    return _db!;
  }

  Future<Database> getDatabase() async {
    final databaseDirectory = await getDatabasesPath();
    final databasePath = join(databaseDirectory, 'MasterApp.db');
    print(databasePath);
    final database = await openDatabase(
      version: 1,
      databasePath,
      onCreate: (db, version) {
        db.execute('''
            CREATE TABLE $expenseTableName(
            $expenseId INTEGER PRIMARY KEY AUTOINCREMENT,
            $expenseColumnName TEXT NOT NULL,
            $expenseColumnAmount REAL NOT NULL,
            $expenseColumnCategory TEXT NOT NULL
        )
        ''');
        db.execute('''
            CREATE TABLE $categoryTableName(
            $categoryId INTEGER PRIMARY KEY AUTOINCREMENT,
            $categoryColumnName TEXT NOT NULL)''');
      },
    );
    return database;
  }

  ///Below method fetches data from the expense table.
  Future<List<Map<String, dynamic>>> fetchExpenses() async {
    final db = await database;
    return await db.query(expenseTableName);
  }

  //Below methos is responsible for entering data into the expense table

  Future<int> insertExpense(Map<String, dynamic> data) async {
    final db = await database;
    return await db.insert(expenseTableName, data);
  }

  //Below method will be responsible for deleting records from the expense table by id
  Future<int> deleteExpense(int id) async {
    final db = await database;
    return await db.delete(expenseTableName, where: 'id=?', whereArgs: [id]);
  }

  // below method is for fetching categories from the category table
  Future<List<Map<String, dynamic>>> fetchCategories() async {
    final db = await database;
    return await db.query(categoryTableName);
  }

  //this method will be for inserting category into the category table
  Future<int> insertCategory(Map<String, dynamic> data) async {
    final db = await database;
    return await db.insert(categoryTableName, data);
  }

  //Below method will be deleting category from the category table based on the id from
  Future<int> deleteCategory(int id) async {
    final db = await database;
    return await db.delete(categoryTableName, where: 'id=?', whereArgs: [id]);
  }
}
