import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/brand.dart';
import '../widgets/common.dart';
import 'home_shell.dart';
import 'login_screen.dart';

class RootGate extends StatelessWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (state.loading) {
      return const Scaffold(
        body: GradientBackground(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BrandMark(size: 120),
                SizedBox(height: 22),
                Text('مهامّ', style: AppText.h1),
                SizedBox(height: 8),
                Text('إدارة المشاريع والتاسكات', style: AppText.bodyDim),
                SizedBox(height: 26),
                SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.cyan),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (state.profile == null) {
      return const LoginScreen();
    }
    return const HomeShell();
  }
}
