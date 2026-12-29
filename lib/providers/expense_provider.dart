import 'package:expense_manager/data/expense_data.dart';
import 'package:expense_manager/data/recurring_schedule.dart';
import 'package:expense_manager/data/time_period_enums.dart';
import 'package:expense_manager/repositories/expense_repository.dart';
import 'package:expense_manager/utils/database_manager/database_manager.dart';
import 'package:expense_manager/utils/database_manager/postgres_expense_repository.dart';
import 'package:expense_manager/utils/logger/logger.dart';
import 'package:flutter/material.dart';
import 'package:rrule/rrule.dart';

class ExpenseProvider extends ChangeNotifier {
  ExpenseProvider({ExpenseRepository? repository})
      : _repository =
            repository ?? PostgresExpenseRepository(DatabaseManager());

  final ExpenseRepository _repository;

  List<ExpenseData> _expenses = [];
  List<ExpenseData> _databaseExpenses = []; // All expenses from DB (unfiltered)
  Map<String, bool> _categoryOptions = {};
  List<int> _yearOptions = [];
  int? _selectedYear;
  List<RecurringSchedule> _recurringSchedules = [];
  Map<RecurringSchedule, List<ExpenseData>> _pendingTransactions = {};

  // Time period filter state
  bool _timePeriodMode = false;
  TimePeriod _selectedTimePeriod = TimePeriod.thirtyDays;
  DateTime? _earliestExpenseDate;

  Color incomeColor = Color.fromARGB(255, 0, 190, 0);
  Color expenseColor = Color.fromARGB(255, 190, 0, 0);
  List<ExpenseData> get expenses => _expenses;
  List<ExpenseData> get allExpenses => List.unmodifiable(_databaseExpenses);
  List<String> get categoryOptions => _categoryOptions.keys.toList();
  List<int> get yearOptions => _yearOptions;
  int? get selectedYear => _selectedYear;
  List<RecurringSchedule> get recurringSchedules => _recurringSchedules;
  Map<RecurringSchedule, List<ExpenseData>> get pendingTransactions =>
      _pendingTransactions;

  // Time period getters
  bool get timePeriodMode => _timePeriodMode;
  TimePeriod get selectedTimePeriod => _selectedTimePeriod;
  DateTime? get earliestExpenseDate => _earliestExpenseDate;
  DateTime get selectedRangeStart => _timePeriodMode
      ? _getDateRangeStart()
      : _selectedYear == null
          ? DateTime(1900)
          : DateTime(_selectedYear!, 1);
  DateTime get selectedRangeEnd => _timePeriodMode || _selectedYear == null
      ? DateTime.now()
      : DateTime(_selectedYear! + 1);

  late RruleL10n _l10n;

  Future<void> initialize() async {
    try {
      _l10n = await RruleL10nEn.create();
      final initialData = await _repository.loadInitialData();
      _yearOptions = initialData.years;
      _categoryOptions = initialData.categoryTypes;
      _databaseExpenses = initialData.expenses;
      _recurringSchedules = initialData.recurringSchedules;
      _selectedYear = _yearOptions.isEmpty ? null : _yearOptions.first;
      _updateExpensesWithYearFilter();
      await loadPendingTransactions();
    } catch (error) {
      logger.e(error);
      rethrow;
    } finally {
      notifyListeners();
    }
  }

  Future loadExpenseData({int? year, bool autoLoadLatestYear = false}) async {
    _selectedYear = year;
    if (autoLoadLatestYear && _selectedYear == null && yearOptions.isNotEmpty) {
      _selectedYear = yearOptions.first;
    }
    // Load all expenses from database (no year filter)
    return _repository.getExpenses().then((allEntries) {
      _databaseExpenses = allEntries;
      if (autoLoadLatestYear || !timePeriodMode) {
        // Filter by year if selected
        _updateExpensesWithYearFilter();
      } else {
        // Apply time period filter
        _updateExpensesWithTimePeriodFilter();
      }
    }).whenComplete(() => notifyListeners());
  }

  /// Apply year filter to database expenses
  void _updateExpensesWithYearFilter() {
    if (_selectedYear == null) {
      _expenses = _databaseExpenses;
      return;
    }
    _expenses = _databaseExpenses
        .where((expense) => expense.date.year == _selectedYear)
        .toList();
  }

  void _applyCurrentExpenseFilter() {
    if (_timePeriodMode) {
      _updateExpensesWithTimePeriodFilter();
    } else {
      _updateExpensesWithYearFilter();
    }
  }

  /// Apply time period filter to _databaseExpenses
  void _updateExpensesWithTimePeriodFilter() {
    if (!_timePeriodMode) {
      _expenses = _databaseExpenses;
      return;
    }

    final dateRangeStart = _getDateRangeStart();
    _expenses = _databaseExpenses
        .where((expense) =>
            expense.date.isAfter(dateRangeStart) ||
            expense.date.isAtSameMomentAs(dateRangeStart))
        .toList();
  }

  /// Get the date range start based on selected time period
  DateTime _getDateRangeStart() {
    switch (_selectedTimePeriod) {
      case TimePeriod.thirtyDays:
        return DateTime.now().subtract(const Duration(days: 30));
      case TimePeriod.sixMonths:
        return DateTime.now().subtract(const Duration(days: 180));
      case TimePeriod.oneYear:
        return DateTime.now().subtract(const Duration(days: 365));
      case TimePeriod.fiveYears:
        return DateTime.now().subtract(const Duration(days: 1825));
      case TimePeriod.all:
        return DateTime(1900); // Far in the past
    }
  }

  /// Check if there is data available for a specific time period.
  bool isTimePeriodAvailable(TimePeriod period) {
    final sourceData = _databaseExpenses;
    if (sourceData.isEmpty) return false;

    final dateRangeStart = switch (period) {
      TimePeriod.thirtyDays =>
        DateTime.now().subtract(const Duration(days: 30)),
      TimePeriod.sixMonths =>
        DateTime.now().subtract(const Duration(days: 180)),
      TimePeriod.oneYear => DateTime.now().subtract(const Duration(days: 365)),
      TimePeriod.fiveYears =>
        DateTime.now().subtract(const Duration(days: 1825)),
      TimePeriod.all => DateTime(1900),
    };

    return sourceData.any((expense) =>
        expense.date.isAfter(dateRangeStart) ||
        expense.date.isAtSameMomentAs(dateRangeStart));
  }

  /// Set the active time period and apply filter
  Future setTimePeriod(TimePeriod period) async {
    _selectedTimePeriod = period;
    _updateExpensesWithTimePeriodFilter();
    notifyListeners();
    return Future.value();
  }

  /// Enable/disable time period mode
  Future setTimePeriodMode(bool enabled) async {
    _timePeriodMode = enabled;
    if (_timePeriodMode) {
      _selectedTimePeriod = TimePeriod.thirtyDays;
      _updateExpensesWithTimePeriodFilter();
    } else {
      _updateExpensesWithYearFilter();
    }
    notifyListeners();
    return Future.value();
  }

  Future loadCategoryOptions() async {
    return _repository.getCategoryTypes().then((options) {
      _categoryOptions = options;
    });
  }

  Future loadYearOptions() async {
    return _repository.getYears().then((options) {
      _yearOptions = options;
    });
  }

  Future updateExpense(ExpenseData e) {
    if (!_categoryOptions.containsKey(e.category)) {
      return Future.error(
          'Invalid value for category in expense: ${e.category}');
    }

    return _repository.updateExpense(e).then((_) {
      final index =
          _databaseExpenses.indexWhere((expense) => expense.id == e.id);
      if (index == -1) {
        throw Exception('Unable to find expense with ID: ${e.id}');
      }
      _databaseExpenses[index] = e.copy();
      _applyCurrentExpenseFilter();
    }).whenComplete(() => notifyListeners());
  }

  Future addExpense(ExpenseData e) {
    if (!_categoryOptions.containsKey(e.category)) {
      return Future.error(
          'Invalid value for category in expense: ${e.category}');
    }

    return _repository.insertExpense(e).then((id) {
      // Populate the ID value of the object.
      e.id = id;
      _databaseExpenses.add(e.copy());
      _applyCurrentExpenseFilter();
    }).whenComplete(() => notifyListeners());
  }

  Future deleteExpense(ExpenseData e) {
    return _repository.deleteExpense(e.id).then((_) {
      _databaseExpenses.removeWhere((expense) => expense.id == e.id);
      _applyCurrentExpenseFilter();
    }).whenComplete(() => notifyListeners());
  }

  void sort<T>(
    Comparable<T> Function(ExpenseData d) getField,
    bool ascending,
  ) {
    expenses.sort((a, b) {
      final aValue = getField(a);
      final bValue = getField(b);
      return ascending
          ? Comparable.compare(aValue, bValue)
          : Comparable.compare(bValue, aValue);
    });
    notifyListeners();
  }

  Future addCategory(String category, bool isIncome) {
    return _repository
        .addCategory(category)
        .then((_) => _repository.addCategoryType(category, isIncome))
        .then((res) {
      _categoryOptions[category] = isIncome;
    }).whenComplete(() => notifyListeners());
  }

  bool isIncome(String category) {
    return _categoryOptions[category]!;
  }

  Color getCategoryColor(String category) {
    return isIncome(category) ? incomeColor : expenseColor;
  }

  Future loadRecurringSchedules() async {
    return _repository.getRecurringSchedules().then((recurring) {
      _recurringSchedules = recurring;
    }).whenComplete(() => notifyListeners());
  }

  Future loadPendingTransactions() async {
    Map<RecurringSchedule, List<ExpenseData>> temp = {};
    for (var s in _recurringSchedules) {
      var recurringEntries = getRecurringEntries(s);
      if (recurringEntries.isNotEmpty) {
        if (s.autoConfirm) {
          // The recursive nature of notifyListeners will take care of draining the auto-confirm queue.
          await triggerRecurringScheduleRule(s, recurringEntries.first, false);
        } else {
          temp[s] = getRecurringEntries(s);
        }
      }
    }
    _pendingTransactions = temp;
    return Future.value().whenComplete(() => notifyListeners());
  }

  Future addRecurringSchedule(RecurringSchedule e) {
    return _repository
        .insertRecurringSchedule(e)
        .then((id) {
          // Populate the ID value of the object.
          e.id = id;
          _recurringSchedules.add(e);
        })
        .then((_) => loadPendingTransactions())
        .whenComplete(() => notifyListeners());
  }

  Future updateRecurringSchedule(RecurringSchedule s) {
    return _repository
        .updateRecurringSchedule(s)
        .then((_) {
          var updated = false;
          for (var i = 0; i < _recurringSchedules.length; i++) {
            if (_recurringSchedules[i].id == s.id) {
              _recurringSchedules[i] = s.copy();
              updated = true;
              break;
            }
          }
          if (!updated) {
            throw Exception(
                'Unable to find recurring schedule with ID: ${s.id}');
          }
        })
        .then((_) => loadPendingTransactions())
        .whenComplete(() => notifyListeners());
  }

  Future triggerRecurringScheduleRule(
      RecurringSchedule s, ExpenseData e, bool skip) async {
    var updated = s.copy();
    updated.lastExecuted = e.date;
    if (!skip) {
      await addExpense(e);
    }
    return updateRecurringSchedule(updated)
        .then((_) => loadPendingTransactions())
        .whenComplete(() => notifyListeners());
  }

  Future deleteRecurringSchedule(RecurringSchedule e) {
    return _repository.deleteRecurringSchedule(e.id).then((_) {
      _recurringSchedules.removeWhere((expense) => expense.id == e.id);
    }).whenComplete(() => notifyListeners());
  }

  String recurrenceRuleToText(String rule) {
    return RecurrenceRule.fromString(rule).toText(l10n: _l10n);
  }

  String recurrenceJsonToText(Map<String, dynamic> rule) {
    return RecurrenceRule.fromJson(rule).toText(l10n: _l10n);
  }

  List<ExpenseData> getRecurringEntries(RecurringSchedule schedule) {
    final recurrenceRule = RecurrenceRule.fromString(schedule.recurrenceRule);
    return recurrenceRule
        .getInstances(
          start: schedule.lastExecuted.toUtc(),
          before: DateTime.now().toUtc(),
          includeBefore: true,
          after: schedule.lastExecuted.toUtc(),
          includeAfter: false,
        )
        .map((d) => ExpenseData(
            date: d,
            description: schedule.description,
            cost: schedule.cost,
            category: schedule.category))
        .toList();
  }
}
