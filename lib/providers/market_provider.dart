import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/market_data.dart';
import '../services/alpaca_service.dart';
import '../services/notification_service.dart';

class MarketProvider with ChangeNotifier {
  final AlpacaService _alpacaService = AlpacaService();
  final NotificationService _notificationService = NotificationService();

  // State
  final Map<String, double> _prices = {};
  Map<String, double> get prices => _prices;

  List<String> _trackedSymbols = ['BTC/USD', 'ETH/USD']; // Default crypto pairs
  List<String> get trackedSymbols => _trackedSymbols;

  final List<AlertConfig> _alerts = [];
  List<AlertConfig> get alerts => _alerts;

  String? _apiKey;
  String? _apiSecret;
  bool _isConnected = false;
  bool get isConnected => _isConnected;
  bool get hasKeys =>
      _apiKey != null &&
      _apiSecret != null &&
      _apiKey!.isNotEmpty &&
      _apiSecret!.isNotEmpty;

  MarketProvider() {
    _init();
  }

  Future<void> _init() async {
    await _notificationService.init();
    await _loadSettings();

    _alpacaService.tradeStream.listen(_onTradeData);
    _alpacaService.connectionStatusStream.listen((status) {
      _isConnected = status;
      notifyListeners();
      if (status && _trackedSymbols.isNotEmpty) {
        // Re-subscribe after authentication effectively
        // Note: Authentication happens async after connect.
        // A robust impl would wait for auth before sub, but we can retry.
        Future.delayed(const Duration(seconds: 2), () {
          _alpacaService.subscribe(_trackedSymbols);
        });
      }
    });

    if (hasKeys) {
      connect();
    }
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _apiKey = prefs.getString('alpaca_key');
    _apiSecret = prefs.getString('alpaca_secret');

    final symbols = prefs.getStringList('tracked_symbols');
    if (symbols != null) {
      _trackedSymbols = symbols;
    }

    notifyListeners();
  }

  Future<void> saveKeys(String key, String secret) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('alpaca_key', key);
    await prefs.setString('alpaca_secret', secret);
    _apiKey = key;
    _apiSecret = secret;
    notifyListeners();
    connect();
  }

  void connect() {
    if (hasKeys) {
      _alpacaService.connect(_apiKey!, _apiSecret!);
    }
  }

  void disconnect() {
    _alpacaService.disconnect();
  }

  void addSymbol(String symbol) {
    if (!_trackedSymbols.contains(symbol)) {
      _trackedSymbols.add(symbol);
      _saveSymbols();
      notifyListeners();
      if (_isConnected) {
        _alpacaService.subscribe([symbol]);
      }
    }
  }

  void removeSymbol(String symbol) {
    if (_trackedSymbols.contains(symbol)) {
      _trackedSymbols.remove(symbol);
      _saveSymbols();
      notifyListeners();
      if (_isConnected) {
        _alpacaService.unsubscribe([symbol]);
      }
    }
  }

  Future<void> _saveSymbols() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('tracked_symbols', _trackedSymbols);
  }

  void addAlert(AlertConfig alert) {
    _alerts.add(alert);
    notifyListeners();
  }

  void removeAlert(AlertConfig alert) {
    _alerts.remove(alert);
    notifyListeners();
  }

  void _onTradeData(TradeData data) {
    _prices[data.symbol] = data.price;
    notifyListeners();
    _checkAlerts(data);
  }

  void _checkAlerts(TradeData data) {
    for (var alert in _alerts) {
      if (alert.isActive && alert.symbol == data.symbol) {
        bool triggered = false;
        if (alert.isUpperLimit && data.price >= alert.targetPrice) {
          triggered = true;
        } else if (!alert.isUpperLimit && data.price <= alert.targetPrice) {
          triggered = true;
        }

        if (triggered) {
          _notificationService.showPriceAlert(
            symbol: data.symbol,
            price: data.price,
            isUpperLimit: alert.isUpperLimit,
          );
          alert.isActive = false; // Disable after trigger once
          notifyListeners();
        }
      }
    }
  }
}
