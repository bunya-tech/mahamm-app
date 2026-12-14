import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config/app_config.dart';
import 'services/cache.dart';
import 'screens/login_screen.dart';
import 'screens/root_gate.dart';
import 'state/app_state.dart';
import 'widgets/snacks.dart';
import 'theme/app_theme.dart';

/// ستايل شريط الحالة وشريط التنقل: شفاف فوق خلفية بيضاء، أيقونات غامقة.
const kSystemUiStyle = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarDividerColor: Colors.transparent,
  systemNavigationBarIconBrightness: Brightness.dark,
  systemNavigationBarContrastEnforced: false,
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // أي استثناء مش متلقط (زي فشل صلاحية أو تسجيل صوت) يتسجل ويتجاهل،
  // بدل ما يقفل التطبيق على وش المستخدم.
  FlutterError.onError = (details) {
    debugPrint('FlutterError: ${details.exceptionAsString()}');
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught error: $error');
    return true;
  };
  await initializeDateFormatting('ar', null);
  await Cache.init();
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    anonKey: AppConfig.supabaseAnonKey,
    // الجلسة تتحفظ على الجهاز وتتجدد لوحدها: التطبيق يفتح على الرئيسية
    // طول ما الـrefresh token ساري، والخروج اليدوي بس هو اللي بيمسحها.
    authOptions: const FlutterAuthClientOptions(
      autoRefreshToken: true,
      pkceAsyncStorage: null,
    ),
  );
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // شريط النظام (تحت) فوق بعض الأجهزة كان بيطلع أسود عريض تحت الشريط السفلي.
  // الحل: edge-to-edge + شريط شفاف + أيقونات غامقة، والخلفية البيضاء بتاعة التطبيق تبان تحته.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(kSystemUiStyle);
  runApp(const MahammApp());
}

class MahammApp extends StatelessWidget {
  const MahammApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppState()..boot(),
      child: MaterialApp(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        scaffoldMessengerKey: snackMessengerKey,
        navigatorObservers: [SnackDismissObserver()],
        theme: AppTheme.build(),
        locale: const Locale('ar', 'EG'),
        supportedLocales: const [Locale('ar', 'EG'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: kSystemUiStyle,
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: SnackDismissOnScroll(child: child ?? const SizedBox.shrink()),
          ),
        ),
        home: const RootGate(),
      ),
    );
  }
}
