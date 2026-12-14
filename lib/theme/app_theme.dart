import 'package:flutter/material.dart';

class AppColors {
  static const bgTop = Color(0xFFFFFFFF);
  static const bgMid = Color(0xFFFFFFFF);
  static const bgBottom = Color(0xFFF9FAFB);
  static const bgDeep = Color(0xFFFFFFFF);
  static const shadow = Color(0x14000000);
  static const surface = Color(0xFFFFFFFF);
  static const glass = Color(0xFFF9FAFB);
  static const glassStrong = Color(0xFFF3F4F6);
  static const stroke = Color(0xFFE5E7EB);
  static const violet = Color(0xFF0B6E5A);
  static const blue = Color(0xFF0C7F74);
  static const cyan = Color(0xFF0C7F74);
  static const mint = Color(0xFF15803D);
  static const amber = Color(0xFFD97706);
  static const rose = Color(0xFFDC2626);
  static const text = Color(0xFF111827);
  static const textDim = Color(0xFF4B5563);
  static const textFaint = Color(0xFF9CA3AF);
}

class AppGradients {
  static const background = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
  );
  static const card = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
  );
  static const hero = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFFF9FAFB), Color(0xFFF9FAFB)],
  );
  /// التدرج الأساسي: بيتستخدم في الأزرار الأساسية والحلقات والعناصر المميزة.
  static const green135 = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0B6E5A), Color(0xFF07544A)],
  );
  static const primary = green135;
  static const cool = green135;
  static const glass = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
  );
}

class AppTheme {
  static ThemeData build() {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.bgTop,
      colorScheme: base.colorScheme.copyWith(
        primary: AppColors.violet,
        secondary: AppColors.cyan,
        surface: AppColors.surface,
        onSurface: AppColors.text,
        onPrimary: Colors.white,
        brightness: Brightness.light,
        // من غير السطور دي Material 3 بيرجّع ألوان بنفسجية افتراضية
        // في الشرائح (chips) والقوائم والتواريخ.
        surfaceTint: Colors.transparent,
        surfaceVariant: const Color(0xFFF3F4F6),
        onSurfaceVariant: AppColors.textDim,
        outline: AppColors.stroke,
        outlineVariant: AppColors.stroke,
        primaryContainer: const Color(0x260B6E5A),
        onPrimaryContainer: AppColors.mint,
        secondaryContainer: const Color(0x260B6E5A),
        onSecondaryContainer: AppColors.mint,
        tertiary: AppColors.amber,
        error: AppColors.rose,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: const Color(0xFFF3F4F6),
        selectedColor: const Color(0x260B6E5A),
        disabledColor: const Color(0xFFF3F4F6),
        checkmarkColor: AppColors.mint,
        labelStyle: const TextStyle(
            fontFamily: 'IBM Plex Sans Arabic', fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.text),
        secondaryLabelStyle: const TextStyle(
            fontFamily: 'IBM Plex Sans Arabic', fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.mint),
        side: const BorderSide(color: AppColors.stroke),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        surfaceTintColor: Colors.transparent,
      ),
      textTheme: base.textTheme.apply(
        fontFamily: 'IBM Plex Sans Arabic',
        bodyColor: AppColors.text,
        displayColor: AppColors.text,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
            fontFamily: 'IBM Plex Sans Arabic', fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.text),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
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
        backgroundColor: const Color(0xFF111827),
        contentTextStyle: const TextStyle(fontFamily: 'IBM Plex Sans Arabic', color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xFFFFFFFF),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        titleTextStyle: const TextStyle(
            fontFamily: 'IBM Plex Sans Arabic', fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.text),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        hoverColor: Colors.transparent,
        fillColor: const Color(0xFFFFFFFF),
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
