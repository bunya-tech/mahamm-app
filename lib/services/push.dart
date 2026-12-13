import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'api.dart';

/// إشعارات FCM. بنهيّئ Firebase بالـoptions مباشرة (بدون google-services.json
/// وبدون Gradle plugin) عشان البيلد يفضل مستقر.
class Push {
  static bool _ready = false;

  static const _options = FirebaseOptions(
    apiKey: 'AIzaSyDovLKo3djdRbs963vqKdbj-geRWyzMTrg',
    appId: '1:784485685232:android:bd3cc3e2da75ea383fef35',
    messagingSenderId: '784485685232',
    projectId: 'mahamm-a1553',
    storageBucket: 'mahamm-a1553.firebasestorage.app',
  );

  /// بيتنادى بعد تسجيل الدخول (مش على الويب).
  static Future<void> init() async {
    if (kIsWeb) return;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(options: _options);
      }
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      final token = await messaging.getToken();
      if (token != null) await saveToken(token);
      messaging.onTokenRefresh.listen(saveToken);
      FirebaseMessaging.onMessage.listen((m) {
        debugPrint('[push] foreground: ${m.notification?.title}');
      });
      _ready = true;
    } catch (e) {
      debugPrint('[push] init failed: $e');
    }
  }

  static bool get ready => _ready;

  static Future<void> saveToken(String token) async {
    final uid = Api.userId;
    if (uid.isEmpty) return;
    try {
      await Supabase.instance.client.from('device_tokens').upsert(
        {'user_id': uid, 'token': token, 'platform': 'android'},
        onConflict: 'token',
      );
    } catch (e) {
      debugPrint('[push] save token failed: $e');
    }
  }

  static Future<void> clearToken() async {
    if (kIsWeb) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        await Supabase.instance.client.from('device_tokens').delete().eq('token', token);
      }
    } catch (_) {}
  }
}
