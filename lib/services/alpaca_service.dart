import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../models/market_data.dart';

class AlpacaService {
  WebSocketChannel? _channel;
  final StreamController<TradeData> _tradeController =
      StreamController<TradeData>.broadcast();

  // Public stream for the UI to listen to
  Stream<TradeData> get tradeStream => _tradeController.stream;

  bool _isAuthenticated = false;

  // Connection status stream
  final StreamController<bool> _connectionStatusController =
      StreamController<bool>.broadcast();
  Stream<bool> get connectionStatusStream => _connectionStatusController.stream;

  Future<void> connect(
    String apiKey,
    String apiSecret, {
    bool isCrypto = true,
  }) async {
    if (_channel != null) {
      await _channel!.sink.close();
    }

    // Using Crypto stream by default as it is 24/7.
    // US Stock stream: wss://stream.data.alpaca.markets/v2/iex (or sip for paid)
    // Crypto stream: wss://stream.data.alpaca.markets/v1beta3/crypto/us
    final url = isCrypto
        ? 'wss://stream.data.alpaca.markets/v1beta3/crypto/us'
        : 'wss://stream.data.alpaca.markets/v2/iex';

    debugPrint('Connecting to $url');

    try {
      _channel = WebSocketChannel.connect(Uri.parse(url));
      _connectionStatusController.add(true);

      _channel!.stream.listen(
        (message) {
          _handleMessage(message, apiKey, apiSecret);
        },
        onDone: () {
          debugPrint('Alpaca WebSocket closed');
          _isAuthenticated = false;
          _connectionStatusController.add(false);
        },
        onError: (error) {
          debugPrint('Alpaca WebSocket error: $error');
          _isAuthenticated = false;
          _connectionStatusController.add(false);
        },
      );
    } catch (e) {
      debugPrint('Connection error: $e');
      _connectionStatusController.add(false);
    }
  }

  void _handleMessage(dynamic message, String apiKey, String apiSecret) {
    if (message is String) {
      final decoded = jsonDecode(message);

      if (decoded is List) {
        for (var item in decoded) {
          _processMsgItem(item, apiKey, apiSecret);
        }
      } else if (decoded is Map<String, dynamic>) {
        _processMsgItem(decoded, apiKey, apiSecret);
      }
    }
  }

  void _processMsgItem(
    Map<String, dynamic> item,
    String apiKey,
    String apiSecret,
  ) {
    final type = item['T'];

    if (type == 'success') {
      if (item['msg'] == 'connected') {
        // Authenticate immediately after connection
        _authenticate(apiKey, apiSecret);
      } else if (item['msg'] == 'authenticated') {
        _isAuthenticated = true;
        debugPrint('Alpaca Authenticated');
        // Re-subscribe to any saved symbols if implementing persistence later
      }
    } else if (type == 't') {
      // Trade
      try {
        final trade = TradeData.fromJson(item);
        _tradeController.add(trade);
      } catch (e) {
        debugPrint('Error parsing trade: $e');
      }
    } else if (type == 'error') {
      debugPrint('Alpaca Error: ${item['msg']} code: ${item['code']}');
    } else if (type == 'subscription') {
      debugPrint('Subscription confirmed: $item');
    }
  }

  void _authenticate(String apiKey, String apiSecret) {
    final authMsg = {"action": "auth", "key": apiKey, "secret": apiSecret};
    _send(jsonEncode(authMsg));
  }

  void subscribe(List<String> symbols) {
    if (!_isAuthenticated) {
      debugPrint('Not authenticated yet. Cannot subscribe.');
      // Ideally queue this or wait, but for now just log
      return;
    }

    final subMsg = {
      "action": "subscribe",
      "trades": symbols,
      //"quotes": symbols, // Can also subscribe to quotes
      //"bars": symbols,
    };
    _send(jsonEncode(subMsg));
    debugPrint('Sent subscription for $symbols');
  }

  void unsubscribe(List<String> symbols) {
    if (!_isAuthenticated) return;
    final subMsg = {"action": "unsubscribe", "trades": symbols};
    _send(jsonEncode(subMsg));
  }

  void _send(String data) {
    if (_channel != null) {
      _channel!.sink.add(data);
    }
  }

  void disconnect() {
    _channel?.sink.close();
    _isAuthenticated = false;
  }
}
