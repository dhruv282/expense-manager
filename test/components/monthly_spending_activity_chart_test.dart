import 'package:expense_manager/components/dashboard_widgets/monthly_spending_activity_chart.dart';
import 'package:expense_manager/data/expense_data.dart';
import 'package:expense_manager/providers/currency_provider.dart';
import 'package:expense_manager/providers/expense_provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('plots monthly transaction counts and median expense amounts',
      (tester) async {
    final expenseProvider = _TestExpenseProvider();
    final currencyProvider = CurrencyProvider();
    addTearDown(expenseProvider.dispose);
    addTearDown(currencyProvider.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ExpenseProvider>.value(
            value: expenseProvider,
          ),
          ChangeNotifierProvider<CurrencyProvider>.value(
            value: currencyProvider,
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: MonthlySpendingActivityChart().getWidget(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Expense transactions'), findsOneWidget);
    expect(find.text('Median purchase size'), findsOneWidget);
    final charts = tester.widgetList<BarChart>(find.byType(BarChart)).toList();
    expect(charts, hasLength(2));
    expect(
      charts.first.data.barGroups.map((group) => group.barRods.single.toY),
      [2, 0, 1],
    );
    expect(
      charts.last.data.barGroups.map((group) => group.barRods.single.toY),
      [15, 0, 8],
    );
  });
}

class _TestExpenseProvider extends ExpenseProvider {
  @override
  List<ExpenseData> get expenses => [
        _transaction('Salary', 1000, DateTime(2025, 1, 1)),
        _transaction('Food', 10, DateTime(2025, 1, 2)),
        _transaction('Food', 20, DateTime(2025, 1, 3)),
        _transaction('Food', 8, DateTime(2025, 3, 2)),
      ];

  @override
  List<String> get categoryOptions => ['Salary', 'Food'];

  @override
  bool isIncome(String category) => category == 'Salary';
}

ExpenseData _transaction(String category, double cost, DateTime date) {
  return ExpenseData(
    description: 'Test',
    cost: cost,
    date: date,
    category: category,
  );
}
