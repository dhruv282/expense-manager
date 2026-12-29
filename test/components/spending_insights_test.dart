import 'package:expense_manager/components/dashboard_widgets/spending_insights.dart';
import 'package:expense_manager/data/expense_data.dart';
import 'package:expense_manager/providers/currency_provider.dart';
import 'package:expense_manager/providers/expense_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('shows month-to-month spending insights', (tester) async {
    final expenseProvider = _TestExpenseProvider();
    final currencyProvider = CurrencyProvider();
    addTearDown(expenseProvider.dispose);
    addTearDown(currencyProvider.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ExpenseProvider>.value(value: expenseProvider),
          ChangeNotifierProvider<CurrencyProvider>.value(
              value: currencyProvider),
        ],
        child: MaterialApp(
          home: Scaffold(body: SpendingInsights().getWidget()),
        ),
      ),
    );

    expect(find.text('Spending insights'), findsNothing);
    expect(
      find.textContaining('Your largest expense category changed'),
      findsOneWidget,
    );
    expect(find.textContaining('Median purchase size was'), findsOneWidget);
    expect(find.textContaining('higher in February 2025'), findsOneWidget);
  });

  testWidgets('explains when selected period lacks two complete months',
      (tester) async {
    final expenseProvider = _TestExpenseProvider()
      ..rangeStart = DateTime(2025, 2, 10);
    final currencyProvider = CurrencyProvider();
    addTearDown(expenseProvider.dispose);
    addTearDown(currencyProvider.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ExpenseProvider>.value(value: expenseProvider),
          ChangeNotifierProvider<CurrencyProvider>.value(
              value: currencyProvider),
        ],
        child: MaterialApp(
          home: Scaffold(body: SpendingInsights().getWidget()),
        ),
      ),
    );

    expect(
      find.textContaining('Two complete months in the selected period'),
      findsOneWidget,
    );
  });
}

class _TestExpenseProvider extends ExpenseProvider {
  DateTime rangeStart = DateTime(2025, 1);

  @override
  List<ExpenseData> get expenses => [
        _transaction('Groceries', 10, DateTime(2025, 1, 2)),
        _transaction('Groceries', 20, DateTime(2025, 1, 3)),
        _transaction('Groceries', 30, DateTime(2025, 1, 4)),
        _transaction('Transport', 100, DateTime(2025, 1, 5)),
        _transaction('Dining', 40, DateTime(2025, 2, 2)),
        _transaction('Dining', 50, DateTime(2025, 2, 3)),
        _transaction('Dining', 60, DateTime(2025, 2, 4)),
      ];

  @override
  List<ExpenseData> get allExpenses => [
        ...expenses,
        _transaction('Dining', 100, DateTime(2024, 2, 5)),
      ];

  @override
  List<String> get categoryOptions => ['Groceries', 'Transport', 'Dining'];

  @override
  DateTime get selectedRangeStart => rangeStart;

  @override
  DateTime get selectedRangeEnd => DateTime(2025, 3, 15);

  @override
  bool isIncome(String category) => false;
}

ExpenseData _transaction(String category, double cost, DateTime date) {
  return ExpenseData(
    description: 'Test',
    cost: cost,
    date: date,
    category: category,
  );
}
