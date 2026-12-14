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
  static const String appVersion = '1.3.22';
  static const String mediaBucket = 'task-media';
}
