import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = state.profile;
    return ListView(
      padding: EdgeInsets.fromLTRB(pagePad(context), 10, pagePad(context), 28),
      children: [
        const Text('حسابي', style: AppText.h1),
        const SizedBox(height: 18),
        GlassCard(
          radius: 28,
          padding: const EdgeInsets.all(20),
          gradient: const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0x2E7C5CFF), Color(0x0AFFFFFF)],
          ),
          child: Row(
            children: [
              UserAvatar(name: p?.fullName ?? '', size: 62, highlight: true),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p?.fullName ?? '', style: AppText.h3),
                    const SizedBox(height: 4),
                    Text(p?.email ?? '', style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 10),
                    StatusChip(label: p?.role.label ?? '', color: AppColors.violet, compact: true),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        GlassCard(
          radius: 22,
          padding: const EdgeInsets.all(6),
          child: Column(
            children: [
              _row(context, Icons.grid_view_rounded, 'المشاريع المتاحة', '${state.projects.length}'),
              const Divider(height: 1),
              _row(context, Icons.bolt_rounded, 'تاسكات النهاردة', '${state.focus.length}'),
              const Divider(height: 1),
              _row(context, Icons.notifications_rounded, 'إشعارات غير مقروءة', '${state.unread}'),
              const Divider(height: 1),
              _row(context, Icons.info_outline_rounded, 'إصدار التطبيق', AppConfig.appVersion),
            ],
          ),
        ),
        const SizedBox(height: 22),
        PillButton(
          label: 'تسجيل الخروج',
          icon: Icons.logout_rounded,
          outlined: true,
          onTap: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('تسجيل الخروج'),
                content: const Text('متأكد إنك عايز تخرج من الحساب؟'),
                actions: [
                  TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('إلغاء')),
                  TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('خروج')),
                ],
              ),
            );
            if (ok == true && context.mounted) {
              await context.read<AppState>().logout();
            }
          },
        ),
      ],
    );
  }

  Widget _row(BuildContext context, IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textFaint),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: AppText.body.copyWith(fontSize: 13.5))),
          Text(value, style: AppText.caption.copyWith(color: AppColors.text, fontSize: 13)),
        ],
      ),
    );
  }
}
