import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pie_vi_app/core/error/failure.dart';
import 'package:pie_vi_app/core/mock/mock_repository.dart';
import 'package:pie_vi_app/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:pie_vi_app/features/dashboard/domain/entities/reading.dart';
import 'package:pie_vi_app/features/dashboard/domain/repositories/reading_repository.dart';
import 'package:pie_vi_app/features/dashboard/presentation/bloc/dashboard_cubit.dart';
import 'package:pie_vi_app/main.dart';

class _OfflineRepo implements ReadingRepository {
  final cachedReading = Reading(timestamp: DateTime(2026, 11, 1, 8), humidity: 63, temperature: 18, dewPoint: 10.9);
  @override
  Future<Reading> latest() => throw const Failure('Sem conexão com o servidor.', offline: true);
  @override
  Future<Reading?> cached() async => cachedReading;
  @override
  Future<double> humidityLimit() => throw const Failure('Sem conexão com o servidor.', offline: true);
  @override
  Future<void> setHumidityLimit(double limit) => throw const Failure('Sem conexão com o servidor.', offline: true);
}

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  group('dados simulados', () {
    test('ficam numa faixa realista e o orvalho fica abaixo da temperatura', () {
      for (var h = 0; h < 24; h++) {
        final r = MockRepository.readingAt(DateTime(2026, 11, 1, h, 30));
        expect(r.humidity, inInclusiveRange(35, 60));
        expect(r.temperature, inInclusiveRange(14, 26));
        expect(r.dewPoint, lessThan(r.temperature));
      }
    });
  });

  group('AuthCubit', () {
    blocTest<AuthCubit, AuthState>('senha errada mostra erro',
        build: () => AuthCubit(MockRepository()),
        act: (c) => c.login('op@megapaper.com', 'errada'),
        expect: () => [isA<AuthLoggedOut>().having((s) => s.loading, 'loading', true), isA<AuthLoggedOut>().having((s) => s.error, 'error', isNotNull)]);

    blocTest<AuthCubit, AuthState>('senha de teste entra',
        build: () => AuthCubit(MockRepository()),
        act: (c) => c.login(' op@megapaper.com ', 'megapaper'),
        expect: () => [isA<AuthLoggedOut>(), isA<AuthLoggedIn>().having((s) => s.user.email, 'email', 'op@megapaper.com')]);
  });

  group('DashboardCubit', () {
    blocTest<DashboardCubit, DashboardState>('carrega leitura e limite',
        build: () => DashboardCubit(MockRepository(clock: () => DateTime(2026, 11, 1, 5))),
        act: (c) => c.refresh(),
        expect: () => [
              isA<DashboardState>().having((s) => s.loading, 'loading', true),
              isA<DashboardState>().having((s) => s.reading, 'reading', isNotNull).having((s) => s.limit, 'limit', 55),
            ]);

    blocTest<DashboardCubit, DashboardState>('sem rede: mostra o cache e avisa',
        build: () => DashboardCubit(_OfflineRepo()),
        act: (c) => c.refresh(),
        skip: 1,
        expect: () => [
              isA<DashboardState>()
                  .having((s) => s.reading?.humidity, 'cache', 63)
                  .having((s) => s.offline, 'offline', true)
                  .having((s) => s.message, 'message', contains('Sem conexão')),
            ]);
  });

  testWidgets('fluxo: login com dados simulados abre o painel com status', (tester) async {
    final auth = AuthCubit(MockRepository())..restore();
    final data = MockRepository(clock: () => DateTime.now());
    await tester.pumpWidget(App(auth: auth, readings: data, history: data, alerts: data));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'E-mail'), 'op@megapaper.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'Senha'), 'megapaper');
    await tester.tap(find.text('Entrar'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();

    expect(find.text('Umidade relativa'), findsOneWidget);
    expect(find.text('Ponto de orvalho'), findsOneWidget);
    expect(find.textContaining('Limite configurado: 55'), findsOneWidget);
    await auth.close();
  });

  testWidgets('iPhone de 375 pt com texto grande: painel sem estouro de layout', variant: TargetPlatformVariant.only(TargetPlatform.iOS), (tester) async {
    tester.view.physicalSize = const Size(375 * 3, 667 * 3);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    final auth = AuthCubit(MockRepository())..restore();
    final data = MockRepository(clock: () => DateTime.now());
    await tester.pumpWidget(App(auth: auth, readings: data, history: data, alerts: data));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'E-mail'), 'op@megapaper.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'Senha'), 'megapaper');
    await tester.tap(find.text('Entrar'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();

    expect(find.text('Ponto de orvalho'), findsOneWidget);
    await auth.close();
  });
}
