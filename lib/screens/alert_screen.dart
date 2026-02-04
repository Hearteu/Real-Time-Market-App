import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/market_data.dart';
import '../providers/market_provider.dart';

class AlertScreen extends StatefulWidget {
  const AlertScreen({super.key});

  @override
  State<AlertScreen> createState() => _AlertScreenState();
}

class _AlertScreenState extends State<AlertScreen> {
  String? _selectedSymbol;
  final _priceController = TextEditingController();
  bool _isUpperLimit = true;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MarketProvider>();
    final symbols = provider.trackedSymbols;

    // Default to first symbol if available and none selected
    if (_selectedSymbol == null && symbols.isNotEmpty) {
      _selectedSymbol = symbols.first;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Set Price Alert')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            if (symbols.isEmpty)
              const Text(
                'No tracked symbols. Add some in the Home screen first.',
              )
            else ...[
              InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Symbol',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedSymbol,
                    isDense: true,
                    items: symbols.map((s) {
                      return DropdownMenuItem(value: s, child: Text(s));
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedSymbol = value;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _priceController,
                decoration: const InputDecoration(
                  labelText: 'Target Price',
                  border: OutlineInputBorder(),
                  prefixText: '\$ ',
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text('Alert when price is: '),
                  const SizedBox(width: 8),
                  ToggleButtons(
                    isSelected: [_isUpperLimit, !_isUpperLimit],
                    onPressed: (index) {
                      setState(() {
                        _isUpperLimit = index == 0;
                      });
                    },
                    children: const [
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Text('ABOVE'),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Text('BELOW'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  if (_selectedSymbol != null &&
                      _priceController.text.isNotEmpty) {
                    final price = double.tryParse(_priceController.text);
                    if (price != null) {
                      final alert = AlertConfig(
                        symbol: _selectedSymbol!,
                        targetPrice: price,
                        isUpperLimit: _isUpperLimit,
                      );
                      context.read<MarketProvider>().addAlert(alert);
                      Navigator.pop(context);
                    }
                  }
                },
                child: const Text('Create Alert'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
