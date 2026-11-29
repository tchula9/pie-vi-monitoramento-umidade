import 'dart:math' as math;

import '../../features/alerts/domain/entities/alert.dart';
import '../../features/alerts/domain/repositories/alerts_repository.dart';
import '../../features/auth/domain/entities/user.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/dashboard/domain/entities/reading.dart';
import '../../features/dashboard/domain/repositories/reading_repository.dart';
import '../../features/history/domain/repositories/history_repository.dart';
import '../error/failure.dart';
import '../utils/dew_point.dart';

class MockRepository implements AuthRepository, ReadingRepository, HistoryRepository, AlertsRepository {
  MockRepository({DateTime Function()? clock}) : _now = clock ?? DateTime.now;

  final DateTime Function() _now;
  User? _user;
  Reading? _last;

  double limit = 55;

  static Reading readingAt(DateTime t) {
    final minute = DateTime(t.year, t.month, t.day, t.hour, t.minute);
    final h = minute.hour + minute.minute / 60;
    final dayWave = math.cos((h - 5) / 24 * 2 * math.pi);
    final noise = math.sin(minute.millisecondsSinceEpoch / 2.7e6) * 1.5;
    final temp = 20 - 4 * dayWave + noise / 3;
    final ur = (50 + 6 * dayWave + noise).clamp(20, 99).toDouble();
    return Reading(
      timestamp: minute,
      humidity: double.parse(ur.toStringAsFixed(1)),
      temperature: double.parse(temp.toStringAsFixed(1)),
      dewPoint: double.parse(dewPoint(temp, ur).toStringAsFixed(1)),
    );
  }

  @override
  Future<User> login(String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 400));
    if (password != 'megapaper') throw const Failure('E-mail ou senha incorretos.');
    return _user = User(name: 'Usuário de teste', email: email);
  }

  @override
  Future<User?> currentUser() async => _user;

  @override
  Future<void> logout() async => _user = null;

  @override
  Future<Reading> latest() async => _last = readingAt(_now());

  @override
  Future<Reading?> cached() async => _last;

  @override
  Future<double> humidityLimit() async => limit;

  @override
  Future<void> setHumidityLimit(double value) async => limit = value;

  late final List<Alert> _alerts = [
    Alert(id: 2, createdAt: _now().subtract(const Duration(hours: 3)), humidity: 56.4, limit: limit),
    Alert(
      id: 1,
      createdAt: _now().subtract(const Duration(hours: 27)),
      humidity: 55.8,
      limit: limit,
      registered: true,
      action: Alert.actions.first,
      useful: true,
      actedAt: _now().subtract(const Duration(hours: 26, minutes: 40)),
    ),
  ];

  @override
  Future<List<Alert>> alerts() async => List.of(_alerts);

  @override
  Future<void> registerAction(int alertId, {String? action, String? notes, bool? useful}) async {
    final i = _alerts.indexWhere((a) => a.id == alertId && !a.registered);
    if (i < 0) throw const Failure('Este alerta já foi registrado.');
    final a = _alerts[i];
    _alerts[i] = Alert(id: a.id, createdAt: a.createdAt, humidity: a.humidity, limit: a.limit, registered: true, action: action, notes: notes, useful: useful, actedAt: _now());
  }

  @override
  Future<List<Reading>> readings(DateTime from, DateTime to, Duration every) async {
    final end = to.isAfter(_now()) ? _now() : to;
    return [for (var t = from; !t.isAfter(end); t = t.add(every)) readingAt(t)];
  }
}
