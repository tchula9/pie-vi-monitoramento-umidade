class Alert {
  const Alert({
    required this.id,
    required this.createdAt,
    required this.humidity,
    required this.limit,
    this.registered = false,
    this.action,
    this.notes,
    this.useful,
    this.actedAt,
  });

  final int id;
  final DateTime createdAt;
  final double humidity;
  final double limit;

  final bool registered;
  final String? action;
  final String? notes;
  final bool? useful;
  final DateTime? actedAt;

  static const actions = ['Liguei desumidificador', 'Fechei portas e janelas', 'Apenas verifiquei o local', 'Nenhuma ação necessária'];

  factory Alert.fromRow(Map<String, dynamic> r) => Alert(
        id: r['id'] as int,
        createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
        humidity: (r['humidity'] as num).toDouble(),
        limit: (r['humidity_limit'] as num).toDouble(),
        registered: r['status'] == 'registrado',
        action: r['action'] as String?,
        notes: r['notes'] as String?,
        useful: r['useful'] as bool?,
        actedAt: r['acted_at'] == null ? null : DateTime.parse(r['acted_at'] as String).toLocal(),
      );
}
