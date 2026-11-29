import 'package:flutter_test/flutter_test.dart';
import 'package:pie_vi_app/core/utils/dew_point.dart';
import 'package:pie_vi_app/features/dashboard/data/models/reading_model.dart';
import 'package:pie_vi_app/features/dashboard/domain/entities/reading.dart';

void main() {
  test('ponto de orvalho: 20 °C e 60 % dá 12,0 °C (exemplo do relatório)', () {
    expect(dewPoint(20, 60), closeTo(12.0, 0.05));
  });

  test('JSON da API vira Reading e volta igual', () {
    final json = {'timestamp': '2026-11-01T10:00:00.000Z', 'humidity': 61.2, 'temperature': 20.4, 'dew_point': 12.6};
    final r = ReadingModel.fromJson(json);
    expect(r.humidity, 61.2);
    expect(r.dewPoint, 12.6);
    expect(r.toJson(), json);
  });

  test('status pela UR em relação ao limite de 50 % (aviso a partir de 46 %)', () {
    Reading at(double ur) => Reading(timestamp: DateTime(2026), humidity: ur, temperature: 20, dewPoint: 10);
    expect(at(45.9).statusFor(50), HumidityStatus.normal);
    expect(at(46).statusFor(50), HumidityStatus.attention);
    expect(at(50).statusFor(50), HumidityStatus.critical);
  });

  test('leitura com mais de 3 min é considerada atrasada', () {
    final r = Reading(timestamp: DateTime(2026, 11, 1, 10), humidity: 50, temperature: 20, dewPoint: 9);
    expect(r.isStale(DateTime(2026, 11, 1, 10, 2)), isFalse);
    expect(r.isStale(DateTime(2026, 11, 1, 10, 4)), isTrue);
  });
}
