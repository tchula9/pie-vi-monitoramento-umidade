import '../../../dashboard/domain/entities/reading.dart';

abstract interface class HistoryRepository {
  Future<List<Reading>> readings(DateTime from, DateTime to, Duration every);
}
