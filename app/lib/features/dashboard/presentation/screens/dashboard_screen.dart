import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/bloc/auth_cubit.dart';
import '../../domain/entities/reading.dart';
import '../bloc/dashboard_cubit.dart';
import '../widgets/metric_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  String _fmt(double v) => v.toStringAsFixed(1).replaceAll('.', ',');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Armazém · Ponto 1'),
        actions: [
          IconButton(tooltip: 'Sair', icon: const Icon(Icons.logout), onPressed: () => context.read<AuthCubit>().logout()),
        ],
      ),
      body: BlocConsumer<DashboardCubit, DashboardState>(
        listenWhen: (a, b) => b.message != null && a.message != b.message,
        listener: (context, s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.message!))),
        builder: (context, s) {
          final r = s.reading;
          if (r == null) {
            return s.loading
                ? const Center(child: CircularProgressIndicator.adaptive(semanticsLabel: 'Carregando leitura'))
                : _Empty(onRetry: () => context.read<DashboardCubit>().refresh());
          }
          return RefreshIndicator.adaptive(
            onRefresh: () => context.read<DashboardCubit>().refresh(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (s.limit != null) _StatusBanner(status: r.statusFor(s.limit!), limit: s.limit!),
                const SizedBox(height: 12),
                MetricCard(label: 'Umidade relativa', value: _fmt(r.humidity), unit: '%', icon: Icons.water_drop, large: true),
                IntrinsicHeight(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Expanded(child: MetricCard(label: 'Temperatura', value: _fmt(r.temperature), unit: '°C', icon: Icons.thermostat)),
                  Expanded(
                    child: MetricCard(
                      label: 'Ponto de orvalho',
                      value: _fmt(r.dewPoint),
                      unit: '°C',
                      icon: Icons.ac_unit,
                      hint: 'Superfícies abaixo disso podem molhar',
                    ),
                  ),
                  ]),
                ),
                const SizedBox(height: 12),
                _LastUpdate(reading: r, offline: s.offline),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.status, required this.limit});
  final HumidityStatus status;
  final double limit;

  Future<void> _editLimit(BuildContext context) async {
    final cubit = context.read<DashboardCubit>();
    final ctrl = TextEditingController(text: limit.toStringAsFixed(0));
    final value = await showDialog<double>(
      context: context,
      builder: (ctx) {
        String? error;
        return StatefulBuilder(
          builder: (ctx, setState) => AlertDialog(
            title: const Text('Limite de UR'),
            content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextField(
                controller: ctrl,
                autofocus: true,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(suffixText: '%', errorText: error, border: const OutlineInputBorder()),
              ),
              const SizedBox(height: 8),
              Text('O aviso começa ${Reading.attentionMargin.toStringAsFixed(0)} pontos abaixo. Vale para todos os usuários.', style: Theme.of(ctx).textTheme.bodySmall),
            ]),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              FilledButton(
                onPressed: () {
                  final v = double.tryParse(ctrl.text.replaceAll(',', '.'));
                  if (v == null || v < 20 || v > 95) return setState(() => error = 'Informe um valor entre 20 e 95.');
                  Navigator.pop(ctx, v);
                },
                child: const Text('Salvar'),
              ),
            ],
          ),
        );
      },
    );
    ctrl.dispose();
    if (value != null) await cubit.setLimit(value);
  }

  @override
  Widget build(BuildContext context) {
    final st = AppTheme.status(status);
    final limitTxt = limit.toStringAsFixed(0);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: st.color.withValues(alpha: 0.12), border: Border.all(color: st.color), borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Icon(st.icon, color: st.color, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(st.label, style: Theme.of(context).textTheme.titleLarge?.copyWith(color: st.color, fontWeight: FontWeight.w700)),
              Text('Limite configurado: $limitTxt % de UR'),
            ]),
          ),
          IconButton(tooltip: 'Alterar limite', icon: const Icon(Icons.tune), onPressed: () => _editLimit(context)),
        ]),
      ),
    );
  }
}

class _LastUpdate extends StatelessWidget {
  const _LastUpdate({required this.reading, required this.offline});
  final Reading reading;
  final bool offline;

  @override
  Widget build(BuildContext context) {
    final when = DateFormat('dd/MM/yyyy HH:mm').format(reading.timestamp);
    final stale = reading.isStale(DateTime.now());
    return Row(children: [
      Icon(offline || stale ? Icons.cloud_off : Icons.schedule, size: 18),
      const SizedBox(width: 8),
      Expanded(
        child: Text(offline
            ? 'Sem conexão. Última leitura salva: $when'
            : stale
                ? 'Leitura atrasada (sensor sem enviar). Última: $when'
                : 'Última medição: $when · atualiza a cada 60 s'),
      ),
    ]);
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.sensors_off, size: 48),
          const SizedBox(height: 8),
          const Text('Nenhuma leitura disponível ainda.'),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onRetry, child: const Text('Tentar de novo')),
        ]),
      );
}
