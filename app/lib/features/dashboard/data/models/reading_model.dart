import '../../domain/entities/reading.dart';

class ReadingModel extends Reading {
  const ReadingModel({
    required super.timestamp,
    required super.humidity,
    required super.temperature,
    required super.dewPoint,
  });

  factory ReadingModel.fromJson(Map<String, dynamic> json) => ReadingModel(
        timestamp: DateTime.parse((json['ts'] ?? json['timestamp']) as String).toLocal(),
        humidity: (json['humidity'] as num).toDouble(),
        temperature: (json['temperature'] as num).toDouble(),
        dewPoint: (json['dew_point'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'timestamp': timestamp.toUtc().toIso8601String(),
        'humidity': humidity,
        'temperature': temperature,
        'dew_point': dewPoint,
      };
}
