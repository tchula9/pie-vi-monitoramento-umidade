import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../dashboard/domain/entities/reading.dart';

class ChartSeries {
  const ChartSeries(this.label, this.color, this.value, {this.dashed = false});
  final String label;
  final Color color;
  final double Function(Reading) value;
  final bool dashed;

  static const humidity = ChartSeries('UR', Color(0xFF5794F2), _ur);
  static const temperature = ChartSeries('Temperatura', Color(0xFFD9732F), _t);
  static const dewPoint = ChartSeries('Ponto de orvalho', Color(0xFFA36BD1), _td, dashed: true);
  static double _ur(Reading r) => r.humidity;
  static double _t(Reading r) => r.temperature;
  static double _td(Reading r) => r.dewPoint;
}

class Thresholds {
  const Thresholds(this.warning, this.limit);
  final double warning;
  final double limit;
}

class _Panel {
  static const bg = Color(0xFF181B1F);
  static const border = Color(0xFF2C3235);
  static const text = Color(0xFFCCCCDC);
  static const muted = Color(0xFF8E8E9C);
  static const tooltip = Color(0xFF22252B);
  static const ok = Color(0xFF73BF69);
  static const warn = Color(0xFFFADE2A);
  static const bad = Color(0xFFF2495C);
}

double _xInterval(double spanH) {
  const h = 3.6e6;
  if (spanH <= 2) return 0.25 * h;
  if (spanH <= 8) return h;
  if (spanH <= 30) return 6 * h;
  if (spanH <= 24 * 8) return 24 * h;
  return 48 * h;
}

String _n(double v) => v.toStringAsFixed(1).replaceAll('.', ',');

Duration gapThreshold(List<Reading> data) {
  if (data.length < 3) return const Duration(days: 3650);
  final d = [for (var i = 1; i < data.length; i++) data[i].timestamp.difference(data[i - 1].timestamp)]..sort();
  return d[d.length ~/ 2] * 3;
}

class HistoryChart extends StatefulWidget {
  const HistoryChart({super.key, required this.title, required this.unit, required this.data, required this.series, this.thresholds, this.onZoom, this.onZoomOut});

  final String title;
  final String unit;
  final List<Reading> data;
  final List<ChartSeries> series;
  final Thresholds? thresholds;
  final void Function(DateTime from, DateTime to)? onZoom;
  final VoidCallback? onZoomOut;

  @override
  State<HistoryChart> createState() => _HistoryChartState();
}

class _HistoryChartState extends State<HistoryChart> {
  static const _leftAxis = 34.0;
  double? _dragStart, _dragEnd;
  double _plotW = 1;
  double? _downPx;
  DateTime? _lastTap;

  void _onDrag(FlTouchEvent e, double x0, double x1) {
    final px = e.localPosition == null ? null : e.localPosition!.dx - _leftAxis;
    switch (e) {
      case FlTapDownEvent():
        _downPx = px;
      case FlPanStartEvent():
        setState(() {
          _dragStart = _downPx ?? px;
          _dragEnd = px;
        });
      case FlPanUpdateEvent():
        if (_dragStart != null) setState(() => _dragEnd = px);
      case FlPanEndEvent() when _dragStart != null && _dragEnd != null:
        double toX(double p) => x0 + (p.clamp(0, _plotW) / _plotW) * (x1 - x0);
        final a = toX(_dragStart!), b = toX(_dragEnd!);
        setState(() => _dragStart = _dragEnd = null);
        if ((b - a).abs() / (x1 - x0) > 0.03) {
          widget.onZoom!(DateTime.fromMillisecondsSinceEpoch((a < b ? a : b).toInt()), DateTime.fromMillisecondsSinceEpoch((a < b ? b : a).toInt()));
        }
      case FlPanEndEvent() || FlPanCancelEvent():
        setState(() => _dragStart = _dragEnd = null);
      case FlTapUpEvent():
        final now = DateTime.now();
        if (_lastTap != null && now.difference(_lastTap!) < const Duration(milliseconds: 300)) {
          _lastTap = null;
          widget.onZoomOut?.call();
        } else {
          _lastTap = now;
        }
      default:
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final x0 = data.first.timestamp.millisecondsSinceEpoch.toDouble();
    final x1 = data.last.timestamp.millisecondsSinceEpoch.toDouble();
    final spanH = (x1 - x0) / 3.6e6;
    final xFmt = DateFormat(spanH > 36 ? 'dd/MM' : 'HH:mm');
    final th = widget.thresholds;
    final gap = gapThreshold(data);
    final values = [
      for (final s in widget.series) ...data.map(s.value),
      if (th != null) ...[th.warning, th.limit],
    ];
    final minY = ((values.reduce((a, b) => a < b ? a : b) - 1) / 5).floor() * 5.0;
    final maxY = ((values.reduce((a, b) => a > b ? a : b) + 1) / 5).ceil() * 5.0;
    const axisStyle = TextStyle(fontSize: 11, color: _Panel.muted);
    Widget axisLabel(double v, TitleMeta m, String text) => (v == m.min || v == m.max) && v % m.appliedInterval != 0 ? const SizedBox.shrink() : Text(text, style: axisStyle);

    final chart = LineChart(
      LineChartData(
        minX: x0,
        maxX: x1 > x0 ? x1 : x0 + 60000,
        minY: minY,
        maxY: maxY,
        backgroundColor: _Panel.bg,
        gridData: FlGridData(
          verticalInterval: _xInterval(spanH),
          getDrawingHorizontalLine: (_) => const FlLine(color: Color(0x1FCCCCDC), strokeWidth: 1),
          getDrawingVerticalLine: (_) => const FlLine(color: Color(0x12CCCCDC), strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        rangeAnnotations: RangeAnnotations(
          horizontalRangeAnnotations: [
            if (th != null) ...[
              HorizontalRangeAnnotation(y1: minY, y2: th.warning, color: _Panel.ok.withValues(alpha: 0.07)),
              HorizontalRangeAnnotation(y1: th.warning, y2: th.limit, color: _Panel.warn.withValues(alpha: 0.10)),
              HorizontalRangeAnnotation(y1: th.limit, y2: maxY, color: _Panel.bad.withValues(alpha: 0.12)),
            ],
          ],
        ),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            if (th != null)
              for (final (y, label, c) in [(th.warning, 'Aviso ${th.warning.toStringAsFixed(0)} %', _Panel.warn), (th.limit, 'Limite ${th.limit.toStringAsFixed(0)} %', _Panel.bad)])
                HorizontalLine(
                  y: y,
                  color: c,
                  strokeWidth: 1,
                  dashArray: [4, 4],
                  label: HorizontalLineLabel(
                    show: true,
                    alignment: Alignment.topLeft,
                    labelResolver: (_) => label,
                    style: TextStyle(fontSize: 11, color: c),
                  ),
                ),
          ],
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: true, reservedSize: _leftAxis, interval: 5, getTitlesWidget: (v, m) => axisLabel(v, m, v.toStringAsFixed(0))),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              interval: _xInterval(spanH),
              getTitlesWidget: (v, m) => axisLabel(v, m, xFmt.format(DateTime.fromMillisecondsSinceEpoch(v.toInt()))),
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchCallback: widget.onZoom == null ? null : (e, _) => _onDrag(e, x0, x1),
          getTouchedSpotIndicator: (bar, idx) => [
            for (final _ in idx)
              TouchedSpotIndicatorData(
                const FlLine(color: _Panel.muted, strokeWidth: 1, dashArray: [3, 3]),
                FlDotData(
                  getDotPainter: (s, p, b, i) => FlDotCirclePainter(radius: 4, color: b.color ?? Colors.white, strokeWidth: 2, strokeColor: _Panel.bg),
                ),
              ),
          ],
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => _Panel.tooltip,
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipItems: (spots) => [
              for (final (i, s) in spots.indexed)
                LineTooltipItem(
                  i == 0 ? '${DateFormat('dd/MM HH:mm').format(DateTime.fromMillisecondsSinceEpoch(s.x.toInt()))}\n' : '',
                  const TextStyle(color: _Panel.muted, fontSize: 11),
                  textAlign: TextAlign.left,
                  children: [
                    TextSpan(
                      text: '${widget.series[s.barIndex].label}: ${_n(s.y)} ${widget.unit}',
                      style: TextStyle(color: widget.series[s.barIndex].color, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
            ],
          ),
        ),
        lineBarsData: [
          for (final s in widget.series)
            LineChartBarData(
              spots: [
                for (final (i, r) in data.indexed) ...[
                  if (i > 0 && r.timestamp.difference(data[i - 1].timestamp) > gap) FlSpot.nullSpot,
                  FlSpot(r.timestamp.millisecondsSinceEpoch.toDouble(), s.value(r)),
                ],
              ],
              color: s.color,
              barWidth: 1.5,
              dotData: const FlDotData(show: false),
              dashArray: s.dashed ? [6, 4] : null,
              belowBarData: s.dashed
                  ? BarAreaData()
                  : BarAreaData(
                      show: true,
                      gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [s.color.withValues(alpha: 0.28), s.color.withValues(alpha: 0)]),
                    ),
            ),
        ],
      ),
      duration: Duration.zero,
    );

    return Semantics(
      label: '${widget.title}, ${data.length} pontos. A tabela abaixo traz os valores.',
      child: Container(
        decoration: BoxDecoration(
          color: _Panel.bg,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: _Panel.border),
        ),
        padding: const EdgeInsets.fromLTRB(8, 10, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${widget.title} (${widget.unit})',
                      style: const TextStyle(color: _Panel.text, fontSize: 14, fontWeight: FontWeight.w500),
                    ),
                  ),
                  if (widget.onZoom != null)
                    const Tooltip(
                      message: 'Arraste no gráfico para dar zoom; toque duplo para afastar',
                      child: Icon(Icons.zoom_in, size: 18, color: _Panel.muted),
                    ),
                ],
              ),
            ),
            SizedBox(
              height: 220,
              child: LayoutBuilder(
                builder: (context, box) {
                  _plotW = box.maxWidth - _leftAxis;
                  final plotW = _plotW;
                  return Stack(
                    children: [
                      Positioned.fill(child: chart),
                      if (_dragStart != null && _dragEnd != null)
                        Positioned(
                          left: _leftAxis + (_dragStart! < _dragEnd! ? _dragStart! : _dragEnd!).clamp(0, plotW),
                          width: (_dragEnd! - _dragStart!).abs().clamp(0, plotW),
                          top: 0,
                          bottom: 24,
                          child: IgnorePointer(child: Container(color: const Color(0x335794F2))),
                        ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            _Legend(series: widget.series, data: data, unit: widget.unit),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.series, required this.data, required this.unit});
  final List<ChartSeries> series;
  final List<Reading> data;
  final String unit;

  @override
  Widget build(BuildContext context) {
    const head = TextStyle(color: _Panel.muted, fontSize: 11);
    const cell = TextStyle(color: _Panel.text, fontSize: 12, fontFeatures: [FontFeature.tabularFigures()]);
    Widget c(String t, TextStyle st) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Text(t, style: st, textAlign: TextAlign.right),
    );
    return Table(
      columnWidths: const {0: FlexColumnWidth(2.4)},
      children: [
        TableRow(
          children: [
            const SizedBox(),
            for (final h in ['Mín', 'Máx', 'Média', 'Atual']) c(h, head),
          ],
        ),
        for (final s in series)
          () {
            final v = data.map(s.value).toList();
            final mean = v.reduce((a, b) => a + b) / v.length;
            return TableRow(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Container(width: 14, height: 3, color: s.color),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(s.dashed ? '${s.label} (tracejado)' : s.label, style: cell, overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                ),
                c(_n(v.reduce((a, b) => a < b ? a : b)), cell),
                c(_n(v.reduce((a, b) => a > b ? a : b)), cell),
                c(_n(mean), cell),
                c(_n(v.last), cell),
              ],
            );
          }(),
      ],
    );
  }
}
