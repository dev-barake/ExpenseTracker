import 'package:expense_tracker_app/models/category_model.dart';
import 'package:expense_tracker_app/sqlite_database/database_service.dart';

class CategoryRepository {
  final DatabaseService _dbService = DatabaseService.instance;

  Future<List<Category>> getCategories() async {
    final data = await _dbService.fetchCategories();
    return data.map((e) => Category.fromMap(e)).toList();
  }

  Future<void> addCategory(Category category) async {
    await _dbService.insertCategory(category.toMap());
  }

  Future<void> deleteCategory(int id) async {
    await _dbService.deleteCategory(id);
  }
}
