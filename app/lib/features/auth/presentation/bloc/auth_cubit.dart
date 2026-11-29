import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';

sealed class AuthState {
  const AuthState();
}

class AuthChecking extends AuthState {
  const AuthChecking();
}

class AuthLoggedOut extends AuthState {
  const AuthLoggedOut({this.error, this.loading = false});
  final String? error;
  final bool loading;
}

class AuthLoggedIn extends AuthState {
  const AuthLoggedIn(this.user);
  final User user;
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repo) : super(const AuthChecking());

  final AuthRepository _repo;

  Future<void> restore() async {
    final user = await _repo.currentUser();
    emit(user == null ? const AuthLoggedOut() : AuthLoggedIn(user));
  }

  Future<void> login(String email, String password) async {
    emit(const AuthLoggedOut(loading: true));
    try {
      emit(AuthLoggedIn(await _repo.login(email.trim(), password)));
    } catch (e) {
      emit(AuthLoggedOut(error: e.toString()));
    }
  }

  Future<void> logout() async {
    await _repo.logout();
    emit(const AuthLoggedOut());
  }

  void sessionExpired() => emit(const AuthLoggedOut(error: 'Sessão expirada. Entre novamente.'));
}
