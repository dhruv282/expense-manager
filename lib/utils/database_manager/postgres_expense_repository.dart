import 'package:expense_manager/data/expense_data.dart';
import 'package:expense_manager/data/recurring_schedule.dart';
import 'package:expense_manager/repositories/expense_repository.dart';
import 'package:expense_manager/utils/database_manager/database_manager.dart';
import 'package:intl/intl.dart';
import 'package:postgres/postgres.dart';

class PostgresExpenseRepository implements ExpenseRepository {
  PostgresExpenseRepository(this._databaseManager);

  final DatabaseManager _databaseManager;

  @override
  Future<InitialExpenseData> loadInitialData() {
    return _databaseManager.withConnection((connection) async => (
          years: await _getYears(connection),
          categoryTypes: await _getCategoryTypes(connection),
          expenses: await _getExpenses(connection),
          recurringSchedules: await _getRecurringSchedules(connection),
        ));
  }

  @override
  Future<List<ExpenseData>> getExpenses() {
    return _databaseManager.withConnection(_getExpenses);
  }

  Future<List<ExpenseData>> _getExpenses(Connection connection) async {
    final results =
        await connection.execute('SELECT * FROM expenses ORDER BY date DESC');
    return results
        .map((row) => ExpenseData.fromMap(row.toColumnMap()))
        .toList();
  }

  @override
  Future<String> insertExpense(ExpenseData expense) {
    return _databaseManager.withConnection((connection) async {
      final results = await connection.execute(
        r'INSERT INTO expenses (cost, description, date, category) VALUES ($1, $2, $3, $4) RETURNING id',
        parameters: [
          expense.cost,
          expense.description,
          DateFormat('MM/dd/yyyy').format(expense.date),
          expense.category,
        ],
      );
      if (results.isEmpty) {
        throw Exception('Error inserting expense: $expense');
      }
      return results[0][0].toString();
    });
  }

  @override
  Future<void> updateExpense(ExpenseData expense) async {
    await _databaseManager.withConnection((connection) {
      return connection.execute(
        Sql.named(
          'UPDATE expenses SET cost=@cost, description=@description, date=@date, category=@category WHERE id=@id',
        ),
        parameters: {
          'id': expense.id,
          'description': expense.description,
          'date': DateFormat('MM/dd/yyyy').format(expense.date),
          'category': expense.category,
          'cost': expense.cost,
        },
      );
    });
  }

  @override
  Future<void> deleteExpense(String id) async {
    await _databaseManager.withConnection((connection) {
      return connection.execute(
        Sql.named('DELETE FROM expenses WHERE id=@id'),
        parameters: {'id': id},
      );
    });
  }

  @override
  Future<List<String>> getCategories() {
    return _databaseManager.withConnection((connection) async {
      final results = await connection.execute(
        'SELECT unnest(enum_range(NULL::CATEGORY_OPTIONS))',
      );
      return results
          .map<String>((row) => row.toColumnMap()['unnest'].asString)
          .toList();
    });
  }

  @override
  Future<Map<String, bool>> getCategoryTypes() {
    return _databaseManager.withConnection(_getCategoryTypes);
  }

  Future<Map<String, bool>> _getCategoryTypes(Connection connection) async {
    final results = await connection.execute('SELECT * FROM category_type');
    return {
      for (final row in results)
        row.toColumnMap()['category'].asString:
            row.toColumnMap()['is_income'] as bool,
    };
  }

  @override
  Future<void> addCategory(String category) async {
    await _databaseManager.withConnection((connection) {
      return connection
          .execute("ALTER TYPE CATEGORY_OPTIONS ADD VALUE '$category'");
    });
  }

  @override
  Future<void> addCategoryType(String category, bool isIncome) async {
    await _databaseManager.withConnection((connection) {
      return connection.execute(
        r'INSERT INTO category_type (category, is_income) VALUES ($1, $2)',
        parameters: [category, isIncome],
      );
    });
  }

  @override
  Future<List<int>> getYears() {
    return _databaseManager.withConnection(_getYears);
  }

  Future<List<int>> _getYears(Connection connection) async {
    final results = await connection.execute(
      'SELECT DISTINCT EXTRACT(YEAR FROM date) AS year FROM expenses ORDER BY year DESC',
    );
    return results.map((row) => int.parse(row[0] as String)).toList();
  }

  @override
  Future<List<RecurringSchedule>> getRecurringSchedules() {
    return _databaseManager.withConnection(_getRecurringSchedules);
  }

  Future<List<RecurringSchedule>> _getRecurringSchedules(
    Connection connection,
  ) async {
    final results =
        await connection.execute('SELECT * FROM recurring_expenses');
    return results
        .map((row) => RecurringSchedule.fromMap(row.toColumnMap()))
        .toList();
  }

  @override
  Future<String> insertRecurringSchedule(RecurringSchedule schedule) {
    return _databaseManager.withConnection((connection) async {
      final results = await connection.execute(
        r'INSERT INTO recurring_expenses (description, cost, category, auto_confirm, recurrence_rule, last_executed) VALUES ($1, $2, $3, $4, $5, $6) RETURNING id',
        parameters: [
          schedule.description,
          schedule.cost,
          schedule.category,
          schedule.autoConfirm,
          schedule.recurrenceRule,
          DateFormat('MM/dd/yyyy').format(schedule.lastExecuted),
        ],
      );
      if (results.isEmpty) {
        throw Exception('Error inserting recurring schedule: $schedule');
      }
      return results[0][0].toString();
    });
  }

  @override
  Future<void> updateRecurringSchedule(RecurringSchedule schedule) async {
    await _databaseManager.withConnection((connection) {
      return connection.execute(
        Sql.named(
          'UPDATE recurring_expenses SET description=@description, cost=@cost, category=@category, auto_confirm=@auto_confirm, recurrence_rule=@recurrence_rule, last_executed=@last_executed WHERE id=@id',
        ),
        parameters: {
          'id': schedule.id,
          'description': schedule.description,
          'cost': schedule.cost,
          'category': schedule.category,
          'auto_confirm': schedule.autoConfirm,
          'recurrence_rule': schedule.recurrenceRule,
          'last_executed':
              DateFormat('MM/dd/yyyy').format(schedule.lastExecuted),
        },
      );
    });
  }

  @override
  Future<void> deleteRecurringSchedule(String id) async {
    await _databaseManager.withConnection((connection) {
      return connection.execute(
        Sql.named('DELETE FROM recurring_expenses WHERE id=@id'),
        parameters: {'id': id},
      );
    });
  }
}
