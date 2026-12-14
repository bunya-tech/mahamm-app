import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'api.dart';

/// إشعارات FCM. بنهيّئ Firebase بالـoptions مباشرة (بدون google-services.json
/// وبدون Gradle plugin) عشان البيلد يفضل مستقر.
class Push {
  static bool _ready = false;

  static const _options = FirebaseOptions(
    apiKey: 'AIzaSyBh7xHR2H8oirfNGBL-7TpQbrIq7Cpi-wY',
    appId: '1:784485685232:android:bd3cc3e2da75ea383fef35',
    messagingSenderId: '784485685232',
    projectId: 'mahamm-a1553',
    storageBucket: 'mahamm-a1553.firebasestorage.app',
  );

  /// نفس القناة اللي دالة send-push بتبعت عليها. لازم تتعمل قبل getToken،
  /// وإلا أندرويد 8+ بيرمي الإشعار من غير ما يظهر.
  /// قناة جديدة (v2) عشان أندرويد بيتجاهل تغيير النغمة على قناة موجودة أصلاً.
  /// القناة القديمة mahamm_default بتفضل موجودة على الأجهزة ومش بنستخدمها.
  static const channel = AndroidNotificationChannel(
    'mahamm_default_v2',
    'إشعارات مهامّ',
    description: 'تنبيهات المهام والتكليفات وتغيير الحالة',
    importance: Importance.high,
    playSound: true,
    sound: RawResourceAndroidNotificationSound('notification_sound'),
  );

  static final FlutterLocalNotificationsPlugin _local = FlutterLocalNotificationsPlugin();

  static Future<void> _initLocal() async {
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@drawable/ic_notif'),
    );
    await _local.initialize(settings);
    final android = _local.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(channel);
    await android?.requestNotificationsPermission();
  }

  static Future<void> _showForeground(RemoteMessage m) async {
    final n = m.notification;
    final title = n?.title ?? m.data['title']?.toString();
    final body = n?.body ?? m.data['body']?.toString();
    if (title == null && body == null) return;
    await _local.show(
      m.messageId?.hashCode ?? DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@drawable/ic_notif',
          largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
          playSound: true,
          sound: const RawResourceAndroidNotificationSound('notification_sound'),
        ),
      ),
    );
  }

  /// بيتنادى بعد تسجيل الدخول (مش على الويب).
  static Future<void> init() async {
    if (kIsWeb) return;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(options: _options);
      }
      await _initLocal();
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      final token = await messaging.getToken();
      debugPrint('[push] token: ${token == null ? "null" : "ok"}');
      if (token != null) await saveToken(token);
      messaging.onTokenRefresh.listen(saveToken);
      FirebaseMessaging.onMessage.listen((m) {
        debugPrint('[push] foreground: ${m.notification?.title}');
        _showForeground(m);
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
