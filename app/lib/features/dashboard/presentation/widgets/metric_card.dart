import 'package:flutter/material.dart';

class MetricCard extends StatelessWidget {
  const MetricCard({super.key, required this.label, required this.value, required this.unit, required this.icon, this.hint, this.large = false});

  final String label;
  final String value;
  final String unit;
  final IconData icon;
  final String? hint;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Semantics(
        label: '$label: $value $unit',
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [Icon(icon, size: 20), const SizedBox(width: 8), Flexible(child: Text(label, style: text.titleSmall))]),
              const SizedBox(height: 8),
              Text.rich(TextSpan(children: [
                TextSpan(text: value, style: (large ? text.displayMedium : text.headlineMedium)?.copyWith(fontWeight: FontWeight.w600)),
                TextSpan(text: ' $unit', style: text.titleMedium),
              ])),
              if (hint != null) ...[const SizedBox(height: 4), Text(hint!, style: text.bodySmall)],
            ],
          ),
        ),
      ),
    );
  }
}
