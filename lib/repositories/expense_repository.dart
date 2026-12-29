import 'package:expense_manager/data/expense_data.dart';
import 'package:expense_manager/data/recurring_schedule.dart';

typedef InitialExpenseData = ({
  List<int> years,
  Map<String, bool> categoryTypes,
  List<ExpenseData> expenses,
  List<RecurringSchedule> recurringSchedules,
});

abstract interface class ExpenseRepository {
  Future<InitialExpenseData> loadInitialData();
  Future<List<ExpenseData>> getExpenses();
  Future<String> insertExpense(ExpenseData expense);
  Future<void> updateExpense(ExpenseData expense);
  Future<void> deleteExpense(String id);

  Future<List<String>> getCategories();
  Future<Map<String, bool>> getCategoryTypes();
  Future<void> addCategory(String category);
  Future<void> addCategoryType(String category, bool isIncome);
  Future<List<int>> getYears();

  Future<List<RecurringSchedule>> getRecurringSchedules();
  Future<String> insertRecurringSchedule(RecurringSchedule schedule);
  Future<void> updateRecurringSchedule(RecurringSchedule schedule);
  Future<void> deleteRecurringSchedule(String id);
}
