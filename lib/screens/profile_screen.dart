import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../services/api.dart';
import '../widgets/common.dart';
import 'admin_users_screen.dart';
import 'roles_screen.dart';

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
            colors: [Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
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
              _row(context, Icons.lock_reset_rounded, 'تغيير كلمة السر', '',
                  onTap: () => _changePassword(context)),
              const Divider(height: 1),
              if (state.isAdmin) ...[
                _row(context, Icons.group_rounded, 'المستخدمين', '',
                    onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AdminUsersScreen()))),
                const Divider(height: 1),
                _row(context, Icons.shield_outlined, 'الأدوار والصلاحيات', '',
                    onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const RolesScreen()))),
                const Divider(height: 1),
              ],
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

  Widget _row(BuildContext context, IconData icon, String label, String value, {VoidCallback? onTap}) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textFaint),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: AppText.body.copyWith(fontSize: 13.5))),
          Text(value, style: AppText.caption.copyWith(color: AppColors.text, fontSize: 13)),
          if (onTap != null) ...[
            const SizedBox(width: 6),
            const Icon(Icons.chevron_left_rounded, size: 18, color: AppColors.textFaint),
          ],
        ],
      ),
    );
    if (onTap == null) return row;
    return InkWell(borderRadius: BorderRadius.circular(12), onTap: onTap, child: row);
  }

  Future<void> _changePassword(BuildContext context) async {
    final pw = TextEditingController();
    final pw2 = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تغيير كلمة السر'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: pw,
                obscureText: true,
                autofillHints: const [AutofillHints.newPassword],
                decoration: const InputDecoration(labelText: 'كلمة السر الجديدة'),
                validator: (v) => (v == null || v.length < 6) ? 'الباسورد قصير' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: pw2,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'تأكيد كلمة السر'),
                validator: (v) => v != pw.text ? 'مش زي بعض' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('إلغاء')),
          TextButton(
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.of(ctx).pop(true);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (save != true) return;
    try {
      await Api.changePassword(pw.text);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(duration: Duration(seconds: 3), dismissDirection: DismissDirection.horizontal, content: Text('اتغيرت كلمة السر')));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(duration: Duration(seconds: 3), dismissDirection: DismissDirection.horizontal, content: Text('مقدرتش أغير كلمة السر، جرب تاني.')));
      }
    }
  }
}
