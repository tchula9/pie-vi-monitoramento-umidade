import '../entities/alert.dart';

abstract interface class AlertsRepository {
  Future<List<Alert>> alerts();

  Future<void> registerAction(int alertId, {String? action, String? notes, bool? useful});
}
