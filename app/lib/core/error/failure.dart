import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

class Failure implements Exception {
  const Failure(this.message, {this.offline = false});

  final String message;

  final bool offline;

  factory Failure.from(Object e) {
    if (e is Failure) return e;
    if (e is AuthException) {
      return Failure(e.code == 'invalid_credentials' || e.message.contains('Invalid login') ? 'E-mail ou senha incorretos.' : 'Não foi possível entrar: ${e.message}');
    }
    if (e is PostgrestException) {
      if (e.code == '28000' || e.code == '42501') return const Failure('Você não tem permissão para esta ação.');
      if (e.code == 'P0002') return const Failure('Este alerta já foi registrado.');
      if (e.code == '23514') return const Failure('Valor fora da faixa permitida.');
      return Failure('O servidor recusou a operação (${e.code}).');
    }
    if (e is TimeoutException || RegExp('SocketException|ClientException|Failed host lookup|XMLHttpRequest|Connection').hasMatch(e.toString())) {
      return const Failure('Sem conexão com o servidor. Mostrando os últimos dados salvos.', offline: true);
    }
    return const Failure('Algo deu errado. Tente novamente.');
  }

  @override
  String toString() => message;
}
