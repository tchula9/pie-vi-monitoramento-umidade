import 'package:flutter_test/flutter_test.dart';
import 'package:pie_vi_app/features/dashboard/domain/entities/reading.dart';
import 'package:pie_vi_app/features/history/presentation/widgets/history_chart.dart';

void main() {
  Reading at(int minute) => Reading(timestamp: DateTime(2026, 11, 27).add(Duration(minutes: minute)), humidity: 50, temperature: 20, dewPoint: 9);

  test('lacuna: leituras de 1 em 1 min quebram a linha só acima de 3 min', () {
    final data = [at(0), at(1), at(2), at(3), at(243), at(244)];
    expect(gapThreshold(data), const Duration(minutes: 3));
    expect(const Duration(minutes: 240) > gapThreshold(data), isTrue);
  });

  test('lacuna: dados agrupados de 10 em 10 min não quebram a linha', () {
    expect(gapThreshold([at(0), at(10), at(20), at(30)]), const Duration(minutes: 30));
  });
}
