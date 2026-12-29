import 'package:expense_manager/data/expense_data.dart';
import 'package:expense_manager/data/recurring_schedule.dart';
import 'package:expense_manager/providers/expense_provider.dart';
import 'package:expense_manager/repositories/expense_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('initialization loads data and selects the latest year', () async {
    final repository = _FakeExpenseRepository(
      (
        years: [2025, 2024],
        categoryTypes: {'Food': false},
        expenses: [
          ExpenseData(
            id: 'old',
            description: 'Older transaction',
            cost: 10,
            date: DateTime(2024, 6),
            category: 'Food',
          ),
          ExpenseData(
            id: 'new',
            description: 'Recent transaction',
            cost: 20,
            date: DateTime(2025, 6),
            category: 'Food',
          ),
        ],
        recurringSchedules: [],
      ),
    );
    final provider = ExpenseProvider(repository: repository);

    await provider.initialize();

    expect(repository.initialDataLoadCount, 1);
    expect(provider.selectedYear, 2025);
    expect(provider.categoryOptions, ['Food']);
    expect(provider.expenses.map((expense) => expense.id), ['new']);

    provider.dispose();
  });

  test('keeps all expenses current when adding outside selected year',
      () async {
    final provider = ExpenseProvider(
      repository: _FakeExpenseRepository(_initialData()),
    );
    await provider.initialize();

    await provider.addExpense(
      ExpenseData(
        description: 'Older transaction',
        cost: 15,
        date: DateTime(2024, 8),
        category: 'Food',
      ),
    );

    expect(provider.allExpenses.map((expense) => expense.id),
        ['old', 'new', 'new-id']);
    expect(provider.expenses.map((expense) => expense.id), ['new']);
    provider.dispose();
  });

  test('keeps all expenses current when an update changes selected year',
      () async {
    final provider = ExpenseProvider(
      repository: _FakeExpenseRepository(_initialData()),
    );
    await provider.initialize();
    final updatedExpense = provider.expenses.single.copy()
      ..date = DateTime(2024, 7)
      ..description = 'Moved to prior year';

    await provider.updateExpense(updatedExpense);

    expect(
      provider.allExpenses
          .singleWhere((expense) => expense.id == 'new')
          .description,
      'Moved to prior year',
    );
    expect(provider.expenses, isEmpty);
    provider.dispose();
  });

  test('removes deleted transactions from all expenses', () async {
    final provider = ExpenseProvider(
      repository: _FakeExpenseRepository(_initialData()),
    );
    await provider.initialize();

    await provider.deleteExpense(provider.expenses.single);

    expect(provider.allExpenses.map((expense) => expense.id), ['old']);
    expect(provider.expenses, isEmpty);
    provider.dispose();
  });
}

InitialExpenseData _initialData() => (
      years: [2025, 2024],
      categoryTypes: {'Food': false},
      expenses: [
        ExpenseData(
          id: 'old',
          description: 'Older transaction',
          cost: 10,
          date: DateTime(2024, 6),
          category: 'Food',
        ),
        ExpenseData(
          id: 'new',
          description: 'Recent transaction',
          cost: 20,
          date: DateTime(2025, 6),
          category: 'Food',
        ),
      ],
      recurringSchedules: [],
    );

class _FakeExpenseRepository implements ExpenseRepository {
  _FakeExpenseRepository(this._initialData);

  final InitialExpenseData _initialData;
  int initialDataLoadCount = 0;

  @override
  Future<InitialExpenseData> loadInitialData() async {
    initialDataLoadCount++;
    return _initialData;
  }

  @override
  Future<List<ExpenseData>> getExpenses() async => _initialData.expenses;

  @override
  Future<String> insertExpense(ExpenseData expense) async => 'new-id';

  @override
  Future<void> updateExpense(ExpenseData expense) async {}

  @override
  Future<void> deleteExpense(String id) async {}

  @override
  Future<List<String>> getCategories() async => [];

  @override
  Future<Map<String, bool>> getCategoryTypes() async =>
      _initialData.categoryTypes;

  @override
  Future<void> addCategory(String category) async {}

  @override
  Future<void> addCategoryType(String category, bool isIncome) async {}

  @override
  Future<List<int>> getYears() async => _initialData.years;

  @override
  Future<List<RecurringSchedule>> getRecurringSchedules() async =>
      _initialData.recurringSchedules;

  @override
  Future<String> insertRecurringSchedule(RecurringSchedule schedule) async =>
      'new-id';

  @override
  Future<void> updateRecurringSchedule(RecurringSchedule schedule) async {}

  @override
  Future<void> deleteRecurringSchedule(String id) async {}
}
