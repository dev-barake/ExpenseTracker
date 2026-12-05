import 'package:expense_tracker_app/models/category_model.dart';
import 'package:expense_tracker_app/repositories/category_repo.dart';
import 'package:get/get.dart';

class CategoryController extends GetxController {
  final CategoryRepository _repo = CategoryRepository();

  var categories = <Category>[].obs;
  var isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadCategories();
  }

  Future<void> loadCategories() async {
    isLoading.value = true;
    final data = await _repo.getCategories();
    categories.assignAll(data);
    isLoading.value = false;
  }

  Future<void> addCategory(Category category) async {
    await _repo.addCategory(category);
    //after adding data load the expesnes again
    await loadCategories();
  }

  Future<void> deleteCategory(int id) async {
    await _repo.deleteCategory(id);
    //after deleting load he expenses again
    await loadCategories();
  }
}
