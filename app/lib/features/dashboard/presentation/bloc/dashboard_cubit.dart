import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/reading.dart';
import '../../domain/repositories/reading_repository.dart';

class DashboardState {
  const DashboardState({this.reading, this.limit, this.loading = false, this.message, this.offline = false});

  final Reading? reading;
  final double? limit;
  final bool loading;

  final String? message;

  final bool offline;
}

class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit(this._repo, {Duration refreshEvery = const Duration(seconds: 60)})
      : _every = refreshEvery,
        super(const DashboardState(loading: true));

  final ReadingRepository _repo;
  final Duration _every;
  Timer? _timer;

  Future<void> start() async {
    await refresh();
    _timer ??= Timer.periodic(_every, (_) => refresh());
  }

  Future<void> refresh() async {
    emit(DashboardState(reading: state.reading, limit: state.limit, loading: true, offline: state.offline));
    try {
      final results = await Future.wait([_repo.latest(), _repo.humidityLimit()]);
      emit(DashboardState(reading: results[0] as Reading, limit: results[1] as double));
    } on Failure catch (f) {
      final cached = state.reading ?? await _repo.cached();
      emit(DashboardState(reading: cached, limit: state.limit, message: f.message, offline: f.offline));
    }
  }

  Future<void> setLimit(double limit) async {
    try {
      await _repo.setHumidityLimit(limit);
      await refresh();
      emit(DashboardState(reading: state.reading, limit: state.limit, message: 'Limite alterado para ${limit.toStringAsFixed(0)} %.'));
    } on Failure catch (f) {
      emit(DashboardState(reading: state.reading, limit: state.limit, message: f.message, offline: state.offline));
    }
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
