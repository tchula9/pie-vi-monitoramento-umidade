import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/alert.dart';
import '../bloc/alerts_cubit.dart';

String _n(double v) => v.toStringAsFixed(1).replaceAll('.', ',');

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Alertas')),
      body: BlocConsumer<AlertsCubit, AlertsState>(
        listenWhen: (a, b) => b.message != null && a.message != b.message,
        listener: (context, s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.message!))),
        builder: (context, s) => RefreshIndicator.adaptive(
          onRefresh: () => context.read<AlertsCubit>().load(),
          child: s.loading && s.alerts.isEmpty
              ? const Center(child: CircularProgressIndicator.adaptive(semanticsLabel: 'Carregando alertas'))
              : s.alerts.isEmpty
                  ? ListView(children: const [
                      SizedBox(height: 120),
                      Icon(Icons.notifications_none, size: 48),
                      SizedBox(height: 8),
                      Text('Nenhum alerta até agora.', textAlign: TextAlign.center),
                    ])
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: s.alerts.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) => _AlertCard(alert: s.alerts[i]),
                    ),
        ),
      ),
    );
  }
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({required this.alert});
  final Alert alert;

  @override
  Widget build(BuildContext context) {
    final f = DateFormat('dd/MM/yyyy HH:mm');
    final t = Theme.of(context).textTheme;
    const red = Color(0xFFC62828);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.warning_amber_rounded, color: red),
            const SizedBox(width: 8),
            Expanded(child: Text('UR ${_n(alert.humidity)} % (limite ${alert.limit.toStringAsFixed(0)} %)', style: t.titleMedium)),
          ]),
          const SizedBox(height: 4),
          Text(f.format(alert.createdAt), style: t.bodySmall),
          const SizedBox(height: 8),
          if (alert.registered)
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.check_circle, size: 18, color: Color(0xFF2E7D32)),
              const SizedBox(width: 6),
              Expanded(
                child: Text([
                  alert.action ?? 'Visto (sem ação informada)',
                  if (alert.useful != null) 'Alerta útil: ${alert.useful! ? 'sim' : 'não'}',
                  if (alert.notes != null) '"${alert.notes}"',
                  if (alert.actedAt != null) 'em ${f.format(alert.actedAt!)}',
                ].join(' · ')),
              ),
            ])
          else
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.edit_note),
                label: const Text('Registrar ação (opcional)'),
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  useSafeArea: true,
                  showDragHandle: true,
                  builder: (_) => BlocProvider.value(value: context.read<AlertsCubit>(), child: _ActionSheet(alert: alert)),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

class _ActionSheet extends StatefulWidget {
  const _ActionSheet({required this.alert});
  final Alert alert;

  @override
  State<_ActionSheet> createState() => _ActionSheetState();
}

class _ActionSheetState extends State<_ActionSheet> {
  String? _action;
  bool? _useful;
  final _notes = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final ok = await context.read<AlertsCubit>().register(widget.alert.id, action: _action, notes: _notes.text, useful: _useful);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom + MediaQuery.paddingOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text('Registrar ação', style: t.titleLarge),
          Text('Todos os campos são opcionais.', style: t.bodySmall),
          const SizedBox(height: 12),
          Text('O que foi feito?', style: t.titleSmall),
          RadioGroup<String>(
            groupValue: _action,
            onChanged: (v) => setState(() => _action = v),
            child: Column(children: [
              for (final a in Alert.actions)
                RadioListTile<String>.adaptive(
                  value: a,
                  title: Text(a),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  useCupertinoCheckmarkStyle: true,
                  activeColor: Theme.of(context).colorScheme.primary,
                ),
            ]),
          ),
          const SizedBox(height: 8),
          TextField(controller: _notes, maxLength: 500, maxLines: 2, decoration: const InputDecoration(labelText: 'Observações', border: OutlineInputBorder())),
          Text('O alerta foi útil?', style: t.titleSmall),
          const SizedBox(height: 6),
          SegmentedButton<bool>(
            emptySelectionAllowed: true,
            segments: const [ButtonSegment(value: true, label: Text('Sim')), ButtonSegment(value: false, label: Text('Não'))],
            selected: {?_useful},
            onSelectionChanged: (s) => setState(() => _useful = s.isEmpty ? null : s.first),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Salvando...' : 'Salvar registro')),
          ),
        ]),
      ),
    );
  }
}
