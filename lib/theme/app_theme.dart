import 'package:flutter/material.dart';

class AppColors {
  static const bgTop = Color(0xFF1B1436);
  static const bgMid = Color(0xFF2A1E52);
  static const bgBottom = Color(0xFF3B2A6E);
  static const bgDeep = Color(0xFF221A44);
  static const shadow = Color(0x66000000);
  static const surface = Color(0x1FFFFFFF);
  static const glass = Color(0x14FFFFFF);
  static const glassStrong = Color(0x24FFFFFF);
  static const stroke = Color(0x2BFFFFFF);
  static const violet = Color(0xFF8B5CF6);
  static const blue = Color(0xFF6366F1);
  static const cyan = Color(0xFF22D3EE);
  static const mint = Color(0xFF34D399);
  static const amber = Color(0xFFFBBF24);
  static const rose = Color(0xFFFB7185);
  static const text = Color(0xFFF8FAFF);
  static const textDim = Color(0xFFC4B8EA);
  static const textFaint = Color(0xFF9A8FC7);
}

class AppGradients {
  static const background = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF1B1436), Color(0xFF2A1E52), Color(0xFF3B2A6E), Color(0xFF221A44)],
    stops: [0.0, 0.42, 0.78, 1.0],
  );
  static const card = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0x1FFFFFFF), Color(0x14FFFFFF), Color(0x0DFFFFFF)],
    stops: [0.0, 0.55, 1.0],
  );
  static const hero = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0x4D8B5CF6), Color(0x246366F1), Color(0x0AFFFFFF)],
  );
  static const primary = LinearGradient(
    colors: [Color(0xFF8B5CF6), Color(0xFF6366F1)],
  );
  static const cool = LinearGradient(
    colors: [Color(0xFF6366F1), Color(0xFF22D3EE)],
  );
  static const glass = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0x22FFFFFF), Color(0x0DFFFFFF)],
  );
}

class AppTheme {
  static ThemeData build() {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.bgTop,
      colorScheme: base.colorScheme.copyWith(
        primary: AppColors.violet,
        secondary: AppColors.cyan,
        surface: AppColors.surface,
        onSurface: AppColors.text,
        onPrimary: Colors.white,
        brightness: Brightness.dark,
      ),
      textTheme: base.textTheme.apply(
        fontFamily: 'IBM Plex Sans Arabic',
        bodyColor: AppColors.text,
        displayColor: AppColors.text,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'IBM Plex Sans Arabic',
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.text,
        ),
        iconTheme: IconThemeData(color: AppColors.text),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF2A1E52),
        contentTextStyle: const TextStyle(fontFamily: 'IBM Plex Sans Arabic', color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xFF2A1E52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        titleTextStyle: const TextStyle(
            fontFamily: 'IBM Plex Sans Arabic', fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.text),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0x14FFFFFF),
        hintStyle: const TextStyle(fontFamily: 'IBM Plex Sans Arabic', color: AppColors.textFaint, fontSize: 14),
        labelStyle: const TextStyle(fontFamily: 'IBM Plex Sans Arabic', color: AppColors.textDim, fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.stroke),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.stroke),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.violet, width: 1.4),
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: SoftPageTransitionsBuilder(),
        TargetPlatform.iOS: SoftPageTransitionsBuilder(),
        TargetPlatform.macOS: SoftPageTransitionsBuilder(),
        TargetPlatform.windows: SoftPageTransitionsBuilder(),
        TargetPlatform.linux: SoftPageTransitionsBuilder(),
      }),
      textSelectionTheme: const TextSelectionThemeData(cursorColor: AppColors.violet),
      dividerTheme: const DividerThemeData(color: AppColors.stroke, thickness: 1),
    );
  }
}

class AppText {
  static const display = TextStyle(fontFamily: 'IBM Plex Sans Arabic', fontSize: 32, fontWeight: FontWeight.w800, color: AppColors.text, height: 1.25, letterSpacing: -0.4);
  static const h1 = TextStyle(fontFamily: 'IBM Plex Sans Arabic', fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.text, height: 1.3, letterSpacing: -0.2);
  static const h2 = TextStyle(fontFamily: 'IBM Plex Sans Arabic', fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.text, height: 1.35);
  static const h3 = TextStyle(fontFamily: 'IBM Plex Sans Arabic', fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text, height: 1.4);
  static const body = TextStyle(fontFamily: 'IBM Plex Sans Arabic', fontSize: 14, color: AppColors.text, height: 1.65);
  static const bodyDim = TextStyle(fontFamily: 'IBM Plex Sans Arabic', fontSize: 13.5, color: AppColors.textDim, height: 1.6);
  static const caption = TextStyle(fontFamily: 'IBM Plex Sans Arabic', fontSize: 12, color: AppColors.textFaint, height: 1.5, letterSpacing: 0.1);
  static const label = TextStyle(fontFamily: 'IBM Plex Sans Arabic', fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textDim);
  static const button = TextStyle(fontFamily: 'IBM Plex Sans Arabic', fontSize: 15.5, fontWeight: FontWeight.w700, color: Colors.white);
}

/// انتقال ناعم بين الشاشات: تلاشي + حركة خفيفة لفوق، ٢٦٠ مللي.
class SoftPageTransitionsBuilder extends PageTransitionsBuilder {
  const SoftPageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 260);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.035),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
