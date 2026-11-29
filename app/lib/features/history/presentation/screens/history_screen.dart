import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../dashboard/domain/entities/reading.dart';
import '../../data/history_exporter.dart';
import '../../domain/entities/history_period.dart';
import '../bloc/history_cubit.dart';
import '../widgets/history_chart.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key, this.limit});

  final double? limit;

  Future<void> _pick(BuildContext context, HistoryPeriod p) async {
    final cubit = context.read<HistoryCubit>();
    if (p != HistoryPeriod.custom) return cubit.select(p);
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2026, 10, 1),
      lastDate: now,
      initialDateRange: DateTimeRange(start: now.subtract(const Duration(days: 2)), end: now),
      helpText: 'Escolha o período',
    );
    if (range != null) {
      final end = DateTime(range.end.year, range.end.month, range.end.day, 23, 59);
      await cubit.select(p, custom: (range.start, end.isAfter(now) ? now : end));
    }
  }

  Future<void> _export(BuildContext context, bool pdf) async {
    final s = context.read<HistoryCubit>().state;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await HistoryExporter.share(pdf: pdf, data: s.readings, periodLabel: s.label);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Não foi possível exportar: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Histórico'),
        actions: [
          BlocBuilder<HistoryCubit, HistoryState>(
            builder: (context, s) => PopupMenuButton<bool>(
              tooltip: 'Exportar',
              icon: const Icon(Icons.ios_share),
              enabled: s.readings.isNotEmpty,
              onSelected: (pdf) => _export(context, pdf),
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: true,
                  child: ListTile(leading: Icon(Icons.picture_as_pdf), title: Text('Exportar PDF')),
                ),
                PopupMenuItem(
                  value: false,
                  child: ListTile(leading: Icon(Icons.table_view), title: Text('Exportar CSV')),
                ),
              ],
            ),
          ),
        ],
      ),
      body: BlocConsumer<HistoryCubit, HistoryState>(
        listenWhen: (a, b) => b.message != null && a.message != b.message,
        listener: (context, s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.message!))),
        builder: (context, s) => RefreshIndicator.adaptive(
          onRefresh: () => context.read<HistoryCubit>().load(),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final p in HistoryPeriod.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(label: Text(p.label), selected: s.period == p, onSelected: (_) => _pick(context, p)),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              _TimeBar(state: s),
              const SizedBox(height: 8),
              if (s.loading && s.readings.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(48),
                  child: Center(child: CircularProgressIndicator.adaptive(semanticsLabel: 'Carregando histórico')),
                )
              else if (s.readings.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(48),
                  child: Column(
                    children: [
                      Icon(Icons.insert_chart_outlined, size: 48),
                      SizedBox(height: 8),
                      Text('Sem leituras neste período.', textAlign: TextAlign.center),
                    ],
                  ),
                )
              else ...[
                HistoryChart(
                  title: 'Umidade relativa',
                  unit: '%',
                  data: s.readings,
                  series: const [ChartSeries.humidity],
                  thresholds: limit == null ? null : Thresholds(limit! - Reading.attentionMargin, limit!),
                  onZoom: context.read<HistoryCubit>().zoomTo,
                  onZoomOut: context.read<HistoryCubit>().zoomOut,
                ),
                const SizedBox(height: 12),
                HistoryChart(
                  title: 'Temperatura e ponto de orvalho',
                  unit: '°C',
                  data: s.readings,
                  series: const [ChartSeries.temperature, ChartSeries.dewPoint],
                  onZoom: context.read<HistoryCubit>().zoomTo,
                  onZoomOut: context.read<HistoryCubit>().zoomOut,
                ),
                const SizedBox(height: 12),
                _Table(state: s),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TimeBar extends StatelessWidget {
  const _TimeBar({required this.state});
  final HistoryState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<HistoryCubit>();
    return Row(
      children: [
        IconButton(tooltip: 'Voltar no tempo', icon: const Icon(Icons.chevron_left), onPressed: state.loading ? null : () => cubit.shift(-1)),
        Expanded(
          child: Text(state.label, style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
        ),
        IconButton(tooltip: 'Afastar zoom', icon: const Icon(Icons.zoom_out), onPressed: state.loading ? null : cubit.zoomOut),
        IconButton(tooltip: 'Avançar no tempo', icon: const Icon(Icons.chevron_right), onPressed: state.loading || cubit.atNow ? null : () => cubit.shift(1)),
      ],
    );
  }
}

class _Table extends StatelessWidget {
  const _Table({required this.state});
  final HistoryState state;

  String _n(double v) => v.toStringAsFixed(1).replaceAll('.', ',');

  @override
  Widget build(BuildContext context) {
    final f = DateFormat('dd/MM HH:mm');
    final cubit = context.read<HistoryCubit>();
    return Card(
      child: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columnSpacing: 20,
              columns: const [
                DataColumn(label: Text('Data/hora')),
                DataColumn(label: Text('UR (%)'), numeric: true),
                DataColumn(label: Text('T (°C)'), numeric: true),
                DataColumn(label: Text('Td (°C)'), numeric: true),
              ],
              rows: [
                for (final r in state.pageRows)
                  DataRow(cells: [DataCell(Text(f.format(r.timestamp))), DataCell(Text(_n(r.humidity))), DataCell(Text(_n(r.temperature))), DataCell(Text(_n(r.dewPoint)))]),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text('Página ${state.page + 1} de ${state.pageCount}'),
                IconButton(tooltip: 'Página anterior', icon: const Icon(Icons.chevron_left), onPressed: state.page > 0 ? () => cubit.goToPage(state.page - 1) : null),
                IconButton(tooltip: 'Próxima página', icon: const Icon(Icons.chevron_right), onPressed: state.page < state.pageCount - 1 ? () => cubit.goToPage(state.page + 1) : null),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
