import '../entities/reading.dart';

abstract interface class ReadingRepository {
  Future<Reading> latest();

  Future<Reading?> cached();

  Future<double> humidityLimit();

  Future<void> setHumidityLimit(double limit);
}
