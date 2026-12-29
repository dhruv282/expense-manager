import 'package:expense_manager/components/dashboard_widgets/monthly_net_cash_flow_chart.dart';
import 'package:expense_manager/data/expense_data.dart';
import 'package:expense_manager/providers/currency_provider.dart';
import 'package:expense_manager/providers/expense_provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('plots monthly net cash flow on both sides of zero',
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
            body: MonthlyNetCashFlowChart().getWidget(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final chart = tester.widget<LineChart>(find.byType(LineChart));
    final spots = chart.data.lineBarsData.single.spots;

    expect(spots.map((spot) => spot.y), [150, -100]);
    expect(chart.data.minY, lessThan(0));
    expect(chart.data.maxY, greaterThan(0));
    expect(chart.data.extraLinesData.horizontalLines.single.y, 0);
  });
}

class _TestExpenseProvider extends ExpenseProvider {
  @override
  List<ExpenseData> get expenses => [
        _transaction('Salary', 200, DateTime(2025, 1, 1)),
        _transaction('Food', 50, DateTime(2025, 1, 2)),
        _transaction('Food', 100, DateTime(2025, 2, 2)),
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
