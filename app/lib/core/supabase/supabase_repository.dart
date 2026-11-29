import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

import '../../features/alerts/domain/entities/alert.dart';
import '../../features/alerts/domain/repositories/alerts_repository.dart';
import '../../features/auth/domain/entities/user.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/dashboard/data/models/reading_model.dart';
import '../../features/dashboard/domain/entities/reading.dart';
import '../../features/dashboard/domain/repositories/reading_repository.dart';
import '../../features/history/domain/repositories/history_repository.dart';
import '../error/failure.dart';

class SupabaseRepository implements AuthRepository, ReadingRepository, HistoryRepository, AlertsRepository {
  SupabaseRepository(this._db, this._prefs);

  final SupabaseClient _db;
  final SharedPreferences _prefs;
  static const _cacheKey = 'last_reading';
  static const _nameKey = 'user_name';

  static const pushTokenKey = 'push_token';

  Future<T> _call<T>(Future<T> Function() f) async {
    try {
      return await f().timeout(const Duration(seconds: 20));
    } catch (e) {
      throw Failure.from(e);
    }
  }

  @override
  Future<User> login(String email, String password) => _call(() async {
        final res = await _db.auth.signInWithPassword(email: email, password: password);
        final member = await _db.from('members').select('name').eq('user_id', res.user!.id).maybeSingle();
        if (member == null) {
          await _db.auth.signOut();
          throw const Failure('Este e-mail não tem acesso ao armazém. Fale com o responsável.');
        }
        await _prefs.setString(_nameKey, member['name'] as String);
        return User(name: member['name'] as String, email: email);
      });

  @override
  Future<User?> currentUser() async {
    final u = _db.auth.currentUser;
    if (u == null) return null;
    return User(name: _prefs.getString(_nameKey) ?? u.email ?? '', email: u.email ?? '');
  }

  @override
  Future<void> logout() async {
    final token = _prefs.getString(pushTokenKey);
    try {
      if (token != null) await _db.from('push_tokens').delete().eq('token', token);
    } catch (_) {
    }
    await _prefs.remove(pushTokenKey);
    await _prefs.remove(_nameKey);
    await _db.auth.signOut();
  }

  @override
  Future<Reading> latest() => _call(() async {
        final rows = await _db.from('readings').select().order('ts', ascending: false).limit(1);
        if (rows.isEmpty) throw const Failure('Nenhuma leitura recebida do sensor ainda.');
        final reading = ReadingModel.fromJson(rows.first);
        await _prefs.setString(_cacheKey, jsonEncode(reading.toJson()));
        return reading;
      });

  @override
  Future<Reading?> cached() async {
    final raw = _prefs.getString(_cacheKey);
    return raw == null ? null : ReadingModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  @override
  Future<double> humidityLimit() => _call(() async {
        final row = await _db.from('settings').select('humidity_limit').single();
        return (row['humidity_limit'] as num).toDouble();
      });

  @override
  Future<void> setHumidityLimit(double limit) => _call(() => _db.rpc('set_humidity_limit', params: {'p_limit': limit}));

  @override
  Future<List<Reading>> readings(DateTime from, DateTime to, Duration every) => _call(() async {
        final rows = await _db.rpc('readings_bucketed', params: {
          'p_from': from.toUtc().toIso8601String(),
          'p_to': to.toUtc().toIso8601String(),
          'p_step_minutes': every.inMinutes,
        }) as List;
        return [for (final r in rows) ReadingModel.fromJson(r as Map<String, dynamic>)];
      });

  @override
  Future<List<Alert>> alerts() => _call(() async {
        final rows = await _db.from('alerts').select().order('created_at', ascending: false).limit(100);
        return rows.map(Alert.fromRow).toList();
      });

  @override
  Future<void> registerAction(int alertId, {String? action, String? notes, bool? useful}) => _call(
        () => _db.rpc('register_action', params: {'p_alert': alertId, 'p_action': action, 'p_notes': notes, 'p_useful': useful}),
      );
}
