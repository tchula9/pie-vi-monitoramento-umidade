import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import 'core/constants/api_constants.dart';
import 'core/mock/mock_repository.dart';
import 'core/push/push_service.dart';
import 'core/supabase/supabase_repository.dart';
import 'core/theme/app_theme.dart';
import 'features/alerts/domain/repositories/alerts_repository.dart';
import 'features/auth/domain/repositories/auth_repository.dart';
import 'features/auth/presentation/bloc/auth_cubit.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/dashboard/domain/repositories/reading_repository.dart';
import 'features/history/domain/repositories/history_repository.dart';
import 'home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR');

  final AuthRepository authRepo;
  final ReadingRepository readingRepo;
  final HistoryRepository historyRepo;
  final AlertsRepository alertsRepo;
  PushService? push;
  if (ApiConstants.useMock) {
    final mock = MockRepository();
    (authRepo, readingRepo, historyRepo, alertsRepo) = (mock, mock, mock, mock);
  } else {
    await Supabase.initialize(url: ApiConstants.supabaseUrl, publishableKey: ApiConstants.supabaseKey);
    final prefs = await SharedPreferences.getInstance();
    final repo = SupabaseRepository(Supabase.instance.client, prefs);
    (authRepo, readingRepo, historyRepo, alertsRepo) = (repo, repo, repo, repo);
    push = PushService(Supabase.instance.client, prefs);
  }
  final auth = AuthCubit(authRepo)..restore();

  runApp(App(auth: auth, readings: readingRepo, history: historyRepo, alerts: alertsRepo, push: push));
}

class App extends StatelessWidget {
  const App({super.key, required this.auth, required this.readings, required this.history, required this.alerts, this.push});

  final AuthCubit auth;
  final ReadingRepository readings;
  final HistoryRepository history;
  final AlertsRepository alerts;
  final PushService? push;

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: auth,
      child: MaterialApp(
        title: 'Umidade do Armazém',
        theme: AppTheme.light(),
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: BlocBuilder<AuthCubit, AuthState>(
          builder: (context, s) => switch (s) {
            AuthChecking() => const Scaffold(body: Center(child: CircularProgressIndicator.adaptive())),
            AuthLoggedOut() => const LoginScreen(),
            AuthLoggedIn() => HomeShell(readings: readings, history: history, alerts: alerts, push: push),
          },
        ),
      ),
    );
  }
}
