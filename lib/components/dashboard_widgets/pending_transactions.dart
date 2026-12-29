import 'package:expense_manager/components/dashboard_widgets/dashboard_widget.dart';
import 'package:expense_manager/components/expense/expense_list_tile.dart';
import 'package:expense_manager/components/form_helpers/numeric_field.dart';
import 'package:expense_manager/data/expense_data.dart';
import 'package:expense_manager/data/recurring_schedule.dart';
import 'package:expense_manager/providers/currency_provider.dart';
import 'package:expense_manager/providers/expense_provider.dart';
import 'package:expense_manager/utils/logger/logger.dart';
import 'package:expense_manager/utils/snackbar/snackbar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class PendingTransactions extends DashboardWidget {
  @override
  Widget getWidget() {
    return PendingTransactionsWidget();
  }
}

class PendingTransactionsWidget extends StatefulWidget {
  const PendingTransactionsWidget({super.key});

  @override
  State<PendingTransactionsWidget> createState() =>
      _PendingTransactionsWidgetState();
}

class _PendingTransactionsWidgetState extends State<PendingTransactionsWidget> {
  @override
  Widget build(BuildContext context) {
    final expenseProvider = Provider.of<ExpenseProvider>(context);
    final currencyProvider = Provider.of<CurrencyProvider>(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: EdgeInsets.only(top: 5, left: 10, right: 10, bottom: 5),
            child: Row(spacing: 5, children: [
              Icon(Icons.schedule,
                  color: Theme.of(context).colorScheme.primary),
              Text(
                'Pending Transactions',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    ),
              )
            ]),
          ),
          Column(
            children: expenseProvider.pendingTransactions.entries
                .map((m) => m.value.map((e) {
                      final amountController =
                          TextEditingController(text: e.cost.toString());
                      return ExpenseListTile(
                        expense: e,
                        onTap: () {
                          var isSubmitting = false;
                          showDialog(
                            context: context,
                            barrierDismissible: false,
                            builder: (dialogContext) => StatefulBuilder(
                              builder: (context, setDialogState) => PopScope(
                                canPop: !isSubmitting,
                                child: AlertDialog(
                                  title: const Text('Pending Transaction'),
                                  content: isSubmitting
                                      ? const SizedBox(
                                          height: 80,
                                          child: Center(
                                            child: CircularProgressIndicator(),
                                          ),
                                        )
                                      : Wrap(
                                          children: [
                                            Column(
                                              children: [
                                                const Text(
                                                  'Add this transaction to your records?',
                                                ),
                                                const SizedBox(height: 20),
                                                NumericField(
                                                  controller: amountController,
                                                ),
                                              ],
                                            )
                                          ],
                                        ),
                                  actions: isSubmitting
                                      ? null
                                      : [
                                          TextButton(
                                            onPressed: () => _processPending(
                                              context,
                                              (value) => setDialogState(
                                                () => isSubmitting = value,
                                              ),
                                              () => isSubmitting,
                                              expenseProvider,
                                              m.key,
                                              e,
                                              skip: true,
                                            ),
                                            child: const Text('Skip'),
                                          ),
                                          FilledButton(
                                            onPressed: () => _processPending(
                                              context,
                                              (value) => setDialogState(
                                                () => isSubmitting = value,
                                              ),
                                              () => isSubmitting,
                                              expenseProvider,
                                              m.key,
                                              e,
                                              currencyProvider:
                                                  currencyProvider,
                                              amountText: amountController.text,
                                            ),
                                            child: const Text('Add'),
                                          ),
                                        ],
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    }))
                .expand((w) => w)
                .toList(),
          )
        ]),
      ),
    );
  }

  Future<void> _processPending(
    BuildContext context,
    void Function(bool) setSubmitting,
    bool Function() isSubmitting,
    ExpenseProvider expenseProvider,
    RecurringSchedule schedule,
    ExpenseData expense, {
    bool skip = false,
    CurrencyProvider? currencyProvider,
    String? amountText,
  }) async {
    if (isSubmitting()) return;
    setSubmitting(true);
    try {
      if (!skip) {
        expense.cost = currencyProvider!.parseAmount(amountText!);
      }
      await expenseProvider.triggerRecurringScheduleRule(
        schedule,
        expense,
        skip,
      );
      if (!context.mounted) return;
      Navigator.of(context).pop();
      if (!skip) {
        showSnackBar(
          context,
          'Transaction added successfully!',
          SnackBarColor.success,
        );
      }
    } catch (error) {
      logger.e(error);
      if (!context.mounted) return;
      if (!skip) {
        showSnackBar(
          context,
          'Failed to add transaction',
          SnackBarColor.error,
        );
      } else {
        showSnackBar(
          context,
          'Failed to skip transaction',
          SnackBarColor.error,
        );
      }
    } finally {
      if (context.mounted) {
        setSubmitting(false);
      }
    }
  }
}
