import 'package:flutter/foundation.dart';

/// إعدادات الاتصال بالباك اند.
/// تُستبدل القيم من ملف الإعداد بعد إنشاء مشروع Supabase.
class AppConfig {
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://iaqmatokqsuqesdtaugl.supabase.co',
  );
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_4oIou52JAJjKPpoSl_8xwA_sGyngsCy',
  );
  static const String appName = 'مهامّ';
  static const String appVersion = '1.3.29';

  /// شكل كارت الليستة: 'corner' (جراديانت في الركن) أو 'strip' (شريط لون على الحرف).
  /// على الويب بنقدر نبدّله من اللينك: ?card=strip — عشان نقارن الشكلين من نفس البيلد.
  static String get listCardVariant {
    if (kIsWeb) {
      final v = Uri.base.queryParameters['card'];
      if (v == 'strip' || v == 'corner') return v!;
    }
    return 'corner';
  }
  static const String mediaBucket = 'task-media';
}
