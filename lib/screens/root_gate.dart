import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import 'home_shell.dart';
import 'login_screen.dart';
import 'splash_screen.dart';

class RootGate extends StatefulWidget {
  const RootGate({super.key});

  @override
  State<RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<RootGate> {
  /// السبلاش بيتعرض مرة واحدة بس في عمر التطبيق (كولد ستارت).
  /// الرجوع من الخلفية مش بيعيد تشغيله — الويدجت بيفضل في الشجرة والفلاج ثابت.
  static bool _splashShown = false;
  bool _splashDone = _splashShown;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final ready = !state.loading && _splashDone;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 340),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: ready
          ? (state.profile == null
              ? const LoginScreen(key: ValueKey('login'))
              : const HomeShell(key: ValueKey('home')))
          : AnimatedSplash(
              key: const ValueKey('splash'),
              onDone: () {
                _splashShown = true;
                if (mounted) setState(() => _splashDone = true);
              },
            ),
    );
  }
}
