import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../theme/app_theme.dart';

/// سبلاش متحرك: العلامة بتترسم قدام العين — الحلقة بتكتمل الأول وبعدها
/// علامة الصح بتتخطّط (Lottie: assets/brand/splash_lottie.json).
/// المدة ١.٨ ثانية (الحلقة بيكتمل، وقفة قصيرة، وبعدها علامة الصح)، وبحد أقصى ٢.٥ ثانية.
class AnimatedSplash extends StatefulWidget {
  final VoidCallback onDone;
  const AnimatedSplash({super.key, required this.onDone});

  @override
  State<AnimatedSplash> createState() => _AnimatedSplashState();
}

class _AnimatedSplashState extends State<AnimatedSplash> {
  static const _animMs = 1800;
  static const _capMs = 2500;

  Timer? _handoff;
  Timer? _cap;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _handoff = Timer(const Duration(milliseconds: _animMs), _finish);
    // سقف صريح: مهما حصل، مش هنستنى أكتر من ثانيتين.
    _cap = Timer(const Duration(milliseconds: _capMs), _finish);
  }

  void _finish() {
    if (_done) return;
    _done = true;
    _handoff?.cancel();
    _cap?.cancel();
    widget.onDone();
  }

  @override
  void dispose() {
    _handoff?.cancel();
    _cap?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppGradients.green135),
        child: Center(
        child: SizedBox(
          width: 176,
          height: 176,
            child: Lottie.asset(
              'assets/brand/splash_lottie.json',
              repeat: false,
              animate: true,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }
}
