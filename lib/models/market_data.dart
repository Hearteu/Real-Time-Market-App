class TradeData {
  final String symbol;
  final double price;
  final DateTime timestamp;

  TradeData({
    required this.symbol,
    required this.price,
    required this.timestamp,
  });

  factory TradeData.fromJson(Map<String, dynamic> json) {
    // Alpaca generic format often uses 'S' for symbol, 'p' for price, 't' for timestamp
    // Adjust based on actual payload (Crypto/Stock usually similar)
    return TradeData(
      symbol: json['S'] ?? '',
      price: (json['p'] ?? 0).toDouble(),
      timestamp: DateTime.parse(json['t']),
    );
  }
}

class AlertConfig {
  final String symbol;
  final double targetPrice;
  final bool
  isUpperLimit; // true if alert when price > target, false if < target
  bool isActive;

  AlertConfig({
    required this.symbol,
    required this.targetPrice,
    required this.isUpperLimit,
    this.isActive = true,
  });
}
