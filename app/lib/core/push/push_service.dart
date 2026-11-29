import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../supabase/supabase_repository.dart';

class PushService {
  PushService(this._db, this._prefs);

  final SupabaseClient _db;
  final SharedPreferences _prefs;
  final _local = FlutterLocalNotificationsPlugin();

  final openAlerts = ValueNotifier<int>(0);

  static const _channel = AndroidNotificationChannel(
    'alertas_umidade',
    'Alertas de umidade',
    description: 'Avisa quando a umidade do armazém passa do limite',
    importance: Importance.high,
  );

  Future<void> start() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await Firebase.initializeApp();
      final fcm = FirebaseMessaging.instance;
      await fcm.requestPermission();
      await _local.initialize(
        settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
        onDidReceiveNotificationResponse: (_) => openAlerts.value++,
      );
      await _local.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.createNotificationChannel(_channel);

      // ignore: deprecated_member_use
      final token = await fcm.getToken();
      if (token != null) await _save(token);
      // ignore: deprecated_member_use
      fcm.onTokenRefresh.listen(_save);

      FirebaseMessaging.onMessage.listen((m) {
        final n = m.notification;
        if (n == null) return;
        _local.show(
          id: m.hashCode,
          title: n.title,
          body: n.body,
          notificationDetails: NotificationDetails(android: AndroidNotificationDetails(_channel.id, _channel.name, importance: Importance.high, priority: Priority.high)),
        );
      });
      FirebaseMessaging.onMessageOpenedApp.listen((_) => openAlerts.value++);
      if (await fcm.getInitialMessage() != null) openAlerts.value++;
    } catch (e) {
      debugPrint('Notificações indisponíveis: $e');
    }
  }

  Future<void> _save(String token) async {
    await _db.from('push_tokens').upsert({'token': token, 'updated_at': DateTime.now().toUtc().toIso8601String()});
    await _prefs.setString(SupabaseRepository.pushTokenKey, token);
  }
}
