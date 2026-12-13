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

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xE6101838),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: AppColors.stroke),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 10)),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            if (onVoice != null)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onVoice,
                child: Container(
                  width: 40,
                  height: 40,
                  margin: const EdgeInsetsDirectional.only(start: 0, end: 2),
                  decoration: BoxDecoration(
                    gradient: AppGradients.primary,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: AppColors.violet.withValues(alpha: 0.45), blurRadius: 14),
                    ],
                  ),
                  child: const Icon(Icons.mic_rounded, color: Colors.white, size: 20),
                ),
              ),
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTap(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      gradient: i == index ? AppGradients.primary : null,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: i == index
                          ? [BoxShadow(color: AppColors.violet.withValues(alpha: 0.45), blurRadius: 18)]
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
                              color: i == index ? Colors.white : AppColors.textFaint,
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
                                        fontFamily: 'Cairo', fontSize: 9, color: Colors.white, fontWeight: FontWeight.w700),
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
                              fontFamily: 'Cairo',
                              fontSize: 10.5,
                              height: 1.1,
                              fontWeight: i == index ? FontWeight.w700 : FontWeight.w500,
                              color: i == index ? Colors.white : AppColors.textFaint,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
