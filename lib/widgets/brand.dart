import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// شعار التطبيق: نفس أصل العلامة المستخدم في السبلاش والأيقونة.
class BrandMark extends StatelessWidget {
  final double size;
  const BrandMark({super.key, this.size = 96});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                AppColors.violet.withValues(alpha: 0.22),
                AppColors.violet.withValues(alpha: 0.08),
                Colors.transparent,
              ]),
            ),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(size * 0.26),
            child: Image.asset(
              'assets/brand/splash_logo.png',
              width: size,
              height: size,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.high,
            ),
          ),
        ],
      ),
    );
  }
}
