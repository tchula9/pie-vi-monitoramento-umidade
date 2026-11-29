import 'dart:convert';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pie_vi_app/core/mock/mock_repository.dart';
import 'package:pie_vi_app/features/dashboard/domain/entities/reading.dart';
import 'package:pie_vi_app/features/history/data/history_exporter.dart';
import 'package:pie_vi_app/features/history/domain/entities/history_period.dart';
import 'package:pie_vi_app/features/history/presentation/bloc/history_cubit.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));
  final now = DateTime(2026, 11, 8, 12);

  test('agrupamento: ~300 pontos por consulta, mínimo 1 min', () {
    expect(stepFor(now.subtract(const Duration(hours: 24)), now), const Duration(minutes: 5));
    expect(stepFor(now.subtract(const Duration(days: 7)), now), const Duration(minutes: 34));
    expect(stepFor(now.subtract(const Duration(minutes: 30)), now), const Duration(minutes: 1));
  });

  test('períodos rápidos terminam no agora', () {
    final (from, to) = HistoryPeriod.last6h.range(now);
    expect(to, now);
    expect(to.difference(from), const Duration(hours: 6));
  });

  blocTest<HistoryCubit, HistoryState>('zoom por arraste, afastar e andar no tempo (nunca passa do agora)',
      build: () => HistoryCubit(MockRepository(clock: () => now), clock: () => now),
      act: (c) async {
        await c.zoomTo(DateTime(2026, 11, 8, 6), DateTime(2026, 11, 8, 8));
        expect((c.state.period, c.state.from, c.state.to), (HistoryPeriod.custom, DateTime(2026, 11, 8, 6), DateTime(2026, 11, 8, 8)));
        await c.zoomOut();
        expect((c.state.from, c.state.to), (DateTime(2026, 11, 8, 5), DateTime(2026, 11, 8, 9)));
        await c.shift(1);
        expect((c.state.from, c.state.to), (DateTime(2026, 11, 8, 7), DateTime(2026, 11, 8, 11)));
        await c.shift(1);
        expect((c.state.from, c.state.to), (DateTime(2026, 11, 8, 8), now));
        expect(c.atNow, isTrue);
        await c.zoomTo(DateTime(2026, 11, 8, 10), DateTime(2026, 11, 8, 10, 1));
        expect(c.state.to.difference(c.state.from), const Duration(minutes: 5));
      },
      verify: (c) => expect(c.state.readings, isNotEmpty));

  test('dados simulados do histórico nunca passam do agora', () async {
    final mock = MockRepository(clock: () => now);
    final data = await mock.readings(now.subtract(const Duration(hours: 1)), now.add(const Duration(hours: 5)), const Duration(minutes: 10));
    expect(data.length, 7);
    expect(data.last.timestamp.isAfter(now), isFalse);
  });

  blocTest<HistoryCubit, HistoryState>('7 dias carrega e pagina a tabela (20 por página, mais recentes primeiro)',
      build: () => HistoryCubit(MockRepository(clock: () => now), clock: () => now),
      act: (c) async {
        await c.select(HistoryPeriod.last7d);
        c.goToPage(1);
      },
      verify: (c) {
        final s = c.state;
        expect(s.readings.length, greaterThan(250));
        expect(s.page, 1);
        expect(s.pageRows.length, HistoryState.pageSize);
        expect(s.pageRows.first.timestamp.isBefore(s.readings.last.timestamp), isTrue);
      });

  test('CSV abre no Excel em português: ; como separador e vírgula decimal', () {
    final csv = HistoryExporter.csvText([Reading(timestamp: DateTime(2026, 11, 1, 8, 5), humidity: 47.5, temperature: 18.2, dewPoint: 6.9)]);
    final lines = csv.replaceFirst('﻿', '').trim().split('\r\n');
    expect(csv.startsWith('﻿'), isTrue);
    expect(lines.first, 'Data/hora;UR (%);Temperatura (°C);Ponto de orvalho (°C)');
    expect(lines[1], '01/11/2026 08:05;47,5;18,2;6,9');
  });

  test('PDF é gerado', () async {
    final bytes = await HistoryExporter.pdfBytes([MockRepository.readingAt(now)], 'teste');
    expect(ascii.decode(bytes.sublist(0, 4)), '%PDF');
  });
}
