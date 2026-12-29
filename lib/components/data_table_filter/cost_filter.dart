import 'package:expense_manager/components/form_helpers/form_field.dart';
import 'package:expense_manager/providers/currency_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:tuple/tuple.dart';

class CostFilter extends StatelessWidget {
  final Tuple2<TextEditingController, TextEditingController> costRangeFilter;
  const CostFilter({super.key, required this.costRangeFilter});

  @override
  Widget build(BuildContext context) {
    final currencyProvider = Provider.of<CurrencyProvider>(context);
    return Column(children: [
      Text(
        "Cost",
        style: Theme.of(context).textTheme.bodyLarge,
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
              child: CustomFormField(
            labelText: "From",
            hintText: "Cost Filter Range Low",
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatter:
                currencyProvider.inputFormatter(enableNegative: false),
            controller: costRangeFilter.item1,
          )),
          const SizedBox(width: 20),
          Expanded(
              child: CustomFormField(
            labelText: "To",
            hintText: "Cost Filter Range High",
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatter:
                currencyProvider.inputFormatter(enableNegative: false),
            controller: costRangeFilter.item2,
          )),
        ],
      )
    ]);
  }
}
