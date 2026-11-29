enum HumidityStatus { normal, attention, critical }

class Reading {
  const Reading({
    required this.timestamp,
    required this.humidity,
    required this.temperature,
    required this.dewPoint,
  });

  final DateTime timestamp;

  final double humidity;

  final double temperature;

  final double dewPoint;

  static const attentionMargin = 4.0;

  HumidityStatus statusFor(double limit) {
    if (humidity >= limit) return HumidityStatus.critical;
    if (humidity >= limit - attentionMargin) return HumidityStatus.attention;
    return HumidityStatus.normal;
  }

  bool isStale(DateTime now) => now.difference(timestamp) > const Duration(minutes: 3);
}
