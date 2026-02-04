import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/market_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _apiKeyController = TextEditingController(
    text: 'PKHNFNO3CP2JCYE4UM7SM5WLLX',
  );
  final _apiSecretController = TextEditingController(
    text: 'AcBSuZLYywuJNGc2dzjbifSAxFuUzcqUtJj6jYTiEhV8',
  );

  @override
  void initState() {
    super.initState();
    // Load existing keys if they exist (handled in build via provider typically,
    // but here we just leave empty for security or populate if desired)
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const Text(
              'Enter your Alpaca.markets API Keys.\n'
              'Use Paper Trading keys for testing.',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _apiKeyController,
              decoration: const InputDecoration(
                labelText: 'API Key ID',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _apiSecretController,
              decoration: const InputDecoration(
                labelText: 'Secret Key',
                border: OutlineInputBorder(),
              ),
              obscureText: true,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                final key = _apiKeyController.text.trim();
                final secret = _apiSecretController.text.trim();

                if (key.isNotEmpty && secret.isNotEmpty) {
                  context.read<MarketProvider>().saveKeys(key, secret);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Keys saved! Connecting...')),
                  );
                  Navigator.pop(context);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please enter both keys')),
                  );
                }
              },
              child: const Text('Save & Connect'),
            ),
          ],
        ),
      ),
    );
  }
}
