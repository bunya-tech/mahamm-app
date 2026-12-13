import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// سبلاش متحرك: العلامة تدخل scale + fade مع توهج، والشرطات تظهر ورا بعضها،
/// وبعدها انتقال ناعم. المدة الكلية ١.٢ ثانية.
class AnimatedSplash extends StatefulWidget {
  final VoidCallback onDone;
  const AnimatedSplash({super.key, required this.onDone});

  @override
  State<AnimatedSplash> createState() => _AnimatedSplashState();
}

class _AnimatedSplashState extends State<AnimatedSplash> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  late final Animation<double> _scale = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.0, 0.55, curve: Curves.easeOutBack),
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.0, 0.35, curve: Curves.easeOut),
  );
  // كشف من فوق لتحت: الصح الأول وبعده الشرطات واحدة ورا التانية
  late final Animation<double> _reveal = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.10, 0.86, curve: Curves.easeInOutCubic),
  );

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF0B1020),
      child: Center(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final scale = 0.86 + 0.14 * _scale.value;
            return Opacity(
              opacity: _fade.value.clamp(0.0, 1.0),
              child: Transform.scale(
                scale: scale,
                child: SizedBox(
                  width: 168,
                  height: 168,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // توهج خفيف
                      Container(
                        width: 168,
                        height: 168,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              AppColors.violet.withValues(alpha: 0.30 * _fade.value),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                      ClipRect(
                        clipper: _TopRevealClipper(_reveal.value),
                        child: Image.asset(
                          'assets/brand/splash_logo.png',
                          width: 150,
                          height: 150,
                          filterQuality: FilterQuality.high,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TopRevealClipper extends CustomClipper<Rect> {
  final double t; // 0..1
  _TopRevealClipper(this.t);
  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, size.width, size.height * t.clamp(0.0, 1.0));
  @override
  bool shouldReclip(covariant _TopRevealClipper old) => old.t != t;
}

/// توهج دائري خفيف حوالين العلامة (مش مستخدم في مكان تاني، بسيط ومستقل).
class GlowOrb extends StatelessWidget {
  final double size;
  final Color color;
  const GlowOrb({super.key, required this.size, required this.color});
  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
      ),
    );
  }
}
