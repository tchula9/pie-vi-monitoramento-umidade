import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/error/failure.dart';
import '../../../dashboard/domain/entities/reading.dart';
import '../../domain/entities/history_period.dart';
import '../../domain/repositories/history_repository.dart';

class HistoryState {
  const HistoryState({required this.period, required this.from, required this.to, this.readings = const [], this.loading = false, this.message, this.page = 0});

  final HistoryPeriod period;
  final DateTime from;
  final DateTime to;
  final List<Reading> readings;
  final bool loading;
  final String? message;

  final int page;
  static const pageSize = 20;

  int get pageCount => readings.isEmpty ? 1 : (readings.length / pageSize).ceil();

  List<Reading> get pageRows {
    final newestFirst = readings.reversed.toList();
    return newestFirst.skip(page * pageSize).take(pageSize).toList();
  }

  String get label {
    final f = DateFormat('dd/MM/yyyy HH:mm');
    return '${f.format(from)} a ${f.format(to)}';
  }

  HistoryState copy({List<Reading>? readings, bool? loading, String? message, int? page}) =>
      HistoryState(period: period, from: from, to: to, readings: readings ?? this.readings, loading: loading ?? false, message: message, page: page ?? this.page);
}

class HistoryCubit extends Cubit<HistoryState> {
  HistoryCubit(this._repo, {DateTime Function()? clock}) : _now = clock ?? DateTime.now, super(_initial(clock ?? DateTime.now));

  final HistoryRepository _repo;
  final DateTime Function() _now;

  static HistoryState _initial(DateTime Function() now) {
    final (from, to) = HistoryPeriod.last24h.range(now());
    return HistoryState(period: HistoryPeriod.last24h, from: from, to: to, loading: true);
  }

  Future<void> select(HistoryPeriod period, {(DateTime, DateTime)? custom}) async {
    final (from, to) = period.range(_now(), custom: custom);
    emit(HistoryState(period: period, from: from, to: to, loading: true));
    await load();
  }

  Future<void> load() async {
    emit(state.copy(loading: true));
    try {
      final data = await _repo.readings(state.from, state.to, stepFor(state.from, state.to));
      emit(state.copy(readings: data, page: 0));
    } on Failure catch (f) {
      emit(state.copy(message: f.message));
    }
  }

  void goToPage(int page) => emit(state.copy(page: page.clamp(0, state.pageCount - 1)));

  Future<void> zoomTo(DateTime from, DateTime to) {
    if (to.difference(from) < const Duration(minutes: 5)) to = from.add(const Duration(minutes: 5));
    return _custom(from, to);
  }

  Future<void> zoomOut() {
    final span = state.to.difference(state.from);
    return _custom(state.from.subtract(span ~/ 2), state.to.add(span ~/ 2));
  }

  Future<void> shift(int direction) {
    final half = state.to.difference(state.from) ~/ 2;
    return _custom(state.from.add(half * direction), state.to.add(half * direction));
  }

  Future<void> _custom(DateTime from, DateTime to) {
    final now = _now();
    if (to.isAfter(now)) {
      from = from.subtract(to.difference(now));
      to = now;
    }
    return select(HistoryPeriod.custom, custom: (from, to));
  }

  bool get atNow => !_now().isAfter(state.to.add(const Duration(minutes: 1)));
}
