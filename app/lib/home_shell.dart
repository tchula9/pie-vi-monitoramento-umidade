import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/push/push_service.dart';
import 'features/alerts/domain/repositories/alerts_repository.dart';
import 'features/alerts/presentation/bloc/alerts_cubit.dart';
import 'features/alerts/presentation/screens/alerts_screen.dart';
import 'features/dashboard/domain/repositories/reading_repository.dart';
import 'features/dashboard/presentation/bloc/dashboard_cubit.dart';
import 'features/dashboard/presentation/screens/dashboard_screen.dart';
import 'features/history/domain/repositories/history_repository.dart';
import 'features/history/presentation/bloc/history_cubit.dart';
import 'features/history/presentation/screens/history_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.readings, required this.history, required this.alerts, this.push});

  final ReadingRepository readings;
  final HistoryRepository history;
  final AlertsRepository alerts;
  final PushService? push;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  final _alertsCubit = GlobalKey();

  @override
  void initState() {
    super.initState();
    widget.push?.openAlerts.addListener(_openAlerts);
    widget.push?.start();
  }

  @override
  void dispose() {
    widget.push?.openAlerts.removeListener(_openAlerts);
    super.dispose();
  }

  void _openAlerts() {
    setState(() => _tab = 2);
    _alertsCubit.currentContext?.read<AlertsCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => DashboardCubit(widget.readings)..start()),
        BlocProvider(create: (_) => HistoryCubit(widget.history)..load()),
        BlocProvider(create: (_) => AlertsCubit(widget.alerts)..load()),
      ],
      child: Builder(
        key: _alertsCubit,
        builder: (context) => Scaffold(
          body: IndexedStack(index: _tab, children: [
            const DashboardScreen(),
            HistoryScreen(limit: context.select((DashboardCubit c) => c.state.limit)),
            const AlertsScreen(),
          ]),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) {
              setState(() => _tab = i);
              if (i == 2) context.read<AlertsCubit>().load();
            },
            destinations: [
              const NavigationDestination(icon: Icon(Icons.speed_outlined), selectedIcon: Icon(Icons.speed), label: 'Painel'),
              const NavigationDestination(icon: Icon(Icons.show_chart), label: 'Histórico'),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: context.select((AlertsCubit c) => c.state.pending) > 0,
                  label: Text('${context.select((AlertsCubit c) => c.state.pending)}'),
                  child: const Icon(Icons.notifications_outlined),
                ),
                selectedIcon: const Icon(Icons.notifications),
                label: 'Alertas',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
