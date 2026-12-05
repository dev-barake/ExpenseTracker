import 'package:expense_tracker_app/models/expense_model.dart';
import 'package:expense_tracker_app/repositories/expense_repo.dart';
import 'package:get/get.dart';

class ExpenseController extends GetxController {
  final ExpenseRepository _repo = ExpenseRepository();

  var expenses = <Expense>[].obs;
  var isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadExpenses();
  }

  Future<void> loadExpenses() async {
    isLoading.value = true;
    final data = await _repo.getExpenses();
    expenses.assignAll(data);
    isLoading.value = false;
  }

  Future<void> addExpense(Expense expense) async {
    await _repo.addExpense(expense);
    //after adding data load the expesnes again
    await loadExpenses();
  }

  Future<void> deleteExpense(int id) async {
    await _repo.deleteExpense(id);
    //after deleting load he expenses again
    await loadExpenses();
  }
}
