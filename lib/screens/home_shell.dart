import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'admin_users_screen.dart';
import 'home_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'projects_screen.dart';
import 'voice_task_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final items = <_NavItem>[
      const _NavItem('الرئيسية', Icons.home_rounded),
      const _NavItem('المشاريع', Icons.grid_view_rounded),
      const _NavItem('الإشعارات', Icons.notifications_rounded),
      const _NavItem('حسابي', Icons.person_rounded),
      if (state.isAdmin) const _NavItem('المستخدمين', Icons.group_rounded),
    ];
    if (_index >= items.length) _index = 0;

    final pages = <Widget>[
      const HomeScreen(),
      const ProjectsScreen(),
      const NotificationsScreen(),
      const ProfileScreen(),
      if (state.isAdmin) const AdminUsersScreen(),
    ];

    return Scaffold(
      extendBody: false,
      body: GradientBackground(
        child: SafeArea(bottom: false, child: IndexedStack(index: _index, children: pages)),
      ),
      bottomNavigationBar: _GlassNavBar(
        items: items,
        index: _index,
        unread: state.unread,
        onTap: (i) => setState(() => _index = i),
        onVoice: state.canEdit
            ? () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const VoiceTaskScreen()),
                )
            : null,
      ),
    );
  }
}

class _NavItem {
  final String label;
  final IconData icon;
  const _NavItem(this.label, this.icon);
}

class _GlassNavBar extends StatelessWidget {
  final List<_NavItem> items;
  final int index;
  final int unread;
  final ValueChanged<int> onTap;
  final VoidCallback? onVoice;

  const _GlassNavBar({
    required this.items,
    required this.index,
    required this.unread,
    required this.onTap,
    this.onVoice,
  });

  Widget _item(int i) {
    final active = i == index;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onTap(i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            gradient: active ? AppGradients.primary : null,
            borderRadius: BorderRadius.circular(20),
            boxShadow: active
                ? [BoxShadow(color: AppColors.violet.withValues(alpha: 0.45), blurRadius: 18, offset: const Offset(0, 6))]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    items[i].icon,
                    size: 21,
                    color: active ? Colors.white : AppColors.textDim,
                  ),
                  if (i == 2 && unread > 0)
                    Positioned(
                      top: -4,
                      left: -6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.rose,
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Text(
                          unread > 9 ? '9+' : '$unread',
                          style: const TextStyle(
                              fontFamily: 'IBM Plex Sans Arabic',
                              fontSize: 9,
                              color: Colors.white,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  items[i].label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontFamily: 'IBM Plex Sans Arabic',
                    fontSize: 10.5,
                    height: 1.1,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: active ? Colors.white : AppColors.textDim,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final half = items.length ~/ 2;
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xB31E1B3B),
          borderRadius: BorderRadius.circular(34),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 30, offset: const Offset(0, 12)),
          ],
        ),
        child: Row(
          children: [
            for (var i = 0; i < half; i++) _item(i),
            if (onVoice != null)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onVoice,
                child: Container(
                  width: 56,
                  height: 56,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    gradient: AppGradients.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 2),
                    boxShadow: [
                      BoxShadow(color: AppColors.violet.withValues(alpha: 0.55), blurRadius: 22, offset: const Offset(0, 8)),
                    ],
                  ),
                  child: const Icon(Icons.mic_rounded, color: Colors.white, size: 26),
                ),
              )
            else
              const SizedBox(width: 8),
            for (var i = half; i < items.length; i++) _item(i),
          ],
        ),
      ),
    );
  }
}
