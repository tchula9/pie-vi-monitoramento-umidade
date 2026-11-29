enum HistoryPeriod {
  last1h('1 h', Duration(hours: 1)),
  last6h('6 h', Duration(hours: 6)),
  last24h('24 h', Duration(hours: 24)),
  last7d('7 dias', Duration(days: 7)),
  custom('Personalizado', Duration(hours: 24));

  const HistoryPeriod(this.label, this.span);
  final String label;
  final Duration span;

  (DateTime, DateTime) range(DateTime now, {(DateTime, DateTime)? custom}) => this == HistoryPeriod.custom && custom != null ? custom : (now.subtract(span), now);
}

Duration stepFor(DateTime from, DateTime to) {
  final minutes = (to.difference(from).inMinutes / 300).ceil();
  return Duration(minutes: minutes < 1 ? 1 : minutes);
}
