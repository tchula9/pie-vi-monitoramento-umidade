import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/alert.dart';
import '../../domain/repositories/alerts_repository.dart';

class AlertsState {
  const AlertsState({this.alerts = const [], this.loading = false, this.message});
  final List<Alert> alerts;
  final bool loading;
  final String? message;

  int get pending => alerts.where((a) => !a.registered).length;
}

class AlertsCubit extends Cubit<AlertsState> {
  AlertsCubit(this._repo) : super(const AlertsState(loading: true));

  final AlertsRepository _repo;

  Future<void> load() async {
    emit(AlertsState(alerts: state.alerts, loading: true));
    try {
      emit(AlertsState(alerts: await _repo.alerts()));
    } on Failure catch (f) {
      emit(AlertsState(alerts: state.alerts, message: f.message));
    }
  }

  Future<bool> register(int id, {String? action, String? notes, bool? useful}) async {
    try {
      await _repo.registerAction(id, action: action, notes: notes, useful: useful);
      await load();
      emit(AlertsState(alerts: state.alerts, message: 'Registro salvo.'));
      return true;
    } on Failure catch (f) {
      emit(AlertsState(alerts: state.alerts, message: f.message));
      return false;
    }
  }
}
