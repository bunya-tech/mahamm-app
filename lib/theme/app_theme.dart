import 'package:flutter/material.dart';

class AppColors {
  static const bgTop = Color(0xFF05081C);
  static const bgMid = Color(0xFF0A1030);
  static const bgBottom = Color(0xFF111A44);
  static const bgDeep = Color(0xFF03050F);
  static const shadow = Color(0xCC02040E);
  static const surface = Color(0xFF151D45);
  static const glass = Color(0x14FFFFFF);
  static const glassStrong = Color(0x22FFFFFF);
  static const stroke = Color(0x2EFFFFFF);
  static const violet = Color(0xFF7C5CFF);
  static const blue = Color(0xFF2E8BFF);
  static const cyan = Color(0xFF35E0F0);
  static const mint = Color(0xFF3BE8B0);
  static const amber = Color(0xFFFFB84D);
  static const rose = Color(0xFFFF6B8A);
  static const text = Color(0xFFF2F5FF);
  static const textDim = Color(0xFFA6B0D6);
  static const textFaint = Color(0xFF6E7AA8);
}

class AppGradients {
  static const background = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.bgTop, AppColors.bgMid, AppColors.bgBottom, AppColors.bgDeep],
    stops: [0.0, 0.42, 0.78, 1.0],
  );
  static const card = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0x1FFFFFFF), Color(0x0BFFFFFF), Color(0x06FFFFFF)],
    stops: [0.0, 0.55, 1.0],
  );
  static const hero = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0x4D7C5CFF), Color(0x242E8BFF), Color(0x0AFFFFFF)],
  );
  static const primary = LinearGradient(
    colors: [AppColors.violet, AppColors.blue],
  );
  static const cool = LinearGradient(
    colors: [AppColors.blue, AppColors.cyan],
  );
  static const glass = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0x22FFFFFF), Color(0x0AFFFFFF)],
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
      ),
      textTheme: base.textTheme.apply(
        fontFamily: 'Cairo',
        bodyColor: AppColors.text,
        displayColor: AppColors.text,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.text,
        ),
        iconTheme: IconThemeData(color: AppColors.text),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surface,
        contentTextStyle: const TextStyle(fontFamily: 'Cairo', color: AppColors.text),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xFF131B41),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        titleTextStyle: const TextStyle(
            fontFamily: 'Cairo', fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.text),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0x14FFFFFF),
        hintStyle: const TextStyle(fontFamily: 'Cairo', color: AppColors.textFaint, fontSize: 14),
        labelStyle: const TextStyle(fontFamily: 'Cairo', color: AppColors.textDim, fontSize: 14),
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
          borderSide: const BorderSide(color: AppColors.cyan, width: 1.4),
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.macOS: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
      }),
      textSelectionTheme: const TextSelectionThemeData(cursorColor: AppColors.cyan),
      dividerTheme: const DividerThemeData(color: AppColors.stroke, thickness: 1),
    );
  }
}

class AppText {
  static const display = TextStyle(fontFamily: 'Cairo', fontSize: 32, fontWeight: FontWeight.w800, color: AppColors.text, height: 1.25, letterSpacing: -0.4);
  static const h1 = TextStyle(fontFamily: 'Cairo', fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.text, height: 1.3, letterSpacing: -0.2);
  static const h2 = TextStyle(fontFamily: 'Cairo', fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.text, height: 1.35);
  static const h3 = TextStyle(fontFamily: 'Cairo', fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text, height: 1.4);
  static const body = TextStyle(fontFamily: 'Cairo', fontSize: 14, color: AppColors.text, height: 1.65);
  static const bodyDim = TextStyle(fontFamily: 'Cairo', fontSize: 13.5, color: AppColors.textDim, height: 1.6);
  static const caption = TextStyle(fontFamily: 'Cairo', fontSize: 12, color: AppColors.textFaint, height: 1.5, letterSpacing: 0.1);
  static const label = TextStyle(fontFamily: 'Cairo', fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textDim);
  static const button = TextStyle(fontFamily: 'Cairo', fontSize: 15.5, fontWeight: FontWeight.w700, color: Colors.white);
}
