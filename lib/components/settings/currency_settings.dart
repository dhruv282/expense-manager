import 'package:expense_manager/providers/currency_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class CurrencySettings extends StatelessWidget {
  const CurrencySettings({super.key});

  @override
  Widget build(BuildContext context) {
    final currencyProvider = Provider.of<CurrencyProvider>(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Currency Settings')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              initialValue: currencyProvider.currency.code,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Currency',
              ),
              items: CurrencyProvider.supportedCurrencies
                  .map(
                    (currency) => DropdownMenuItem(
                      value: currency.code,
                      child: Text(currency.label),
                    ),
                  )
                  .toList(),
              onChanged: (code) {
                if (code != null) {
                  currencyProvider.updateCurrency(code);
                }
              },
            ),
            const SizedBox(height: 12),
            Text(
              'This changes how amounts are displayed. It does not convert '
              'existing amounts or apply exchange rates.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
