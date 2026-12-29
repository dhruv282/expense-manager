import 'package:expense_manager/components/data_table_filter/time_filter_button_group.dart';
import 'package:expense_manager/components/year_selector/year_selector.dart';
import 'package:expense_manager/providers/expense_provider.dart';
import 'package:expense_manager/data/time_period_enums.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('year selector in an app bar has a Material ancestor',
      (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ExpenseProvider(),
        child: MaterialApp(
          home: Scaffold(
            appBar: AppBar(
              title: YearSelector(setLoadingState: (_) {}),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(DropdownButton2<int>));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('time filter dropdown opens from an app bar', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ExpenseProvider(),
        child: MaterialApp(
          home: Scaffold(
            appBar: AppBar(
              title: TimeFilterButtonGroup(setLoadingState: (_) {}),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(DropdownButton2<TimePeriod>));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
