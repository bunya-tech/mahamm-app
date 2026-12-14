import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/api.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// محرّر الأدوار: الأدمن بيعمل رول، يسمّيه، ويعلّم عليه الصلاحيات اللي عايزها.
/// الأدوار الأساسية تتعرض للقراءة بس، ودور المالك مقفول تمامًا.
class RolesScreen extends StatefulWidget {
  const RolesScreen({super.key});

  @override
  State<RolesScreen> createState() => _RolesScreenState();
}

class _RolesScreenState extends State<RolesScreen> {
  List<AppRoleDef> _roles = [];
  List<PermissionDef> _perms = [];
  bool _loading = true;

  static const _groupNames = {
    'project': 'المشروع',
    'list': 'الليستات',
    'task': 'التاسكات',
    'members': 'الأعضاء',
    'reports': 'التقارير',
    'general': 'عام',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final roles = await Api.roles();
    final perms = await Api.permissions();
    if (!mounted) return;
    setState(() {
      _roles = roles;
      _perms = perms;
      _loading = false;
    });
  }

  Future<void> _edit([AppRoleDef? role]) async {
    final nameCtrl = TextEditingController(text: role?.name ?? '');
    final selected = role == null ? <String>{} : await Api.rolePermissions(role.id);
    if (!mounted) return;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(ctx).viewInsets.bottom + 22),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.78),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: SheetHandle()),
                Text(role == null ? 'دور جديد' : 'تعديل «${role.name}»', style: AppText.h2),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  style: AppText.body,
                  decoration: const InputDecoration(
                    labelText: 'اسم الدور',
                    hintText: 'مثال: مشرف محتوى',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView(
                    children: [
                      for (final g in _groupNames.keys)
                        if (_perms.any((p) => p.group == g)) ...[
                          Padding(
                            padding: const EdgeInsets.only(top: 8, bottom: 4),
                            child: Text(_groupNames[g]!, style: AppText.h3.copyWith(fontSize: 14)),
                          ),
                          ..._perms.where((p) => p.group == g).map((p) => CheckboxListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                activeColor: AppColors.violet,
                                value: selected.contains(p.key),
                                title: Text(p.label, style: AppText.body.copyWith(fontSize: 13.5)),
                                onChanged: (v) => setSheet(() {
                                  if (v == true) {
                                    selected.add(p.key);
                                  } else {
                                    selected.remove(p.key);
                                  }
                                }),
                              )),
                        ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                PillButton(
                  label: 'حفظ الدور',
                  onTap: () async {
                    final name = nameCtrl.text.trim();
                    if (name.isEmpty) return;
                    if (role == null) {
                      await Api.createRole(name, selected);
                    } else {
                      await Api.updateRole(role.id, name, selected);
                    }
                    if (ctx.mounted) Navigator.of(ctx).pop(true);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (saved == true) await _load();
  }

  Future<void> _delete(AppRoleDef role) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف الدور'),
        content: Text('حذف «${role.name}»؟ الأعضاء اللي عليه هيرجعوا لدور «مشاهد».'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('إلغاء')),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('احذف', style: TextStyle(color: AppColors.rose)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await Api.deleteRole(role.id);
    await _load();
  }

  /// عرض صلاحيات مقفولة (الأدمن والمالك): كلها مفعّلة ومش قابلة للإلغاء.
  /// الضمانة نفسها في الداتابيز (has_permission بترجّع true للأدمن والمالك مهما كانت صفوف الأدوار).
  Future<void> _viewLocked(String title, String note) async {
    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(ctx).viewInsets.bottom + 22),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.78),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: SheetHandle()),
              Text(title, style: AppText.h2),
              const SizedBox(height: 6),
              Text(note, style: AppText.caption),
              const SizedBox(height: 10),
              Expanded(
                child: ListView(
                  children: [
                    for (final g in _groupNames.keys)
                      if (_perms.any((p) => p.group == g)) ...[
                        Padding(
                          padding: const EdgeInsets.only(top: 8, bottom: 4),
                          child: Text(_groupNames[g]!, style: AppText.h3.copyWith(fontSize: 14)),
                        ),
                        ..._perms.where((p) => p.group == g).map((p) => CheckboxListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              activeColor: AppColors.violet,
                              value: true,
                              title: Text(p.label, style: AppText.body.copyWith(fontSize: 13.5)),
                              onChanged: null,
                            )),
                      ],
                  ],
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
    final state = context.watch<AppState>();
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GradientBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 18, 0),
                child: Row(
                  children: [
                    IconPill(icon: Icons.arrow_forward_rounded, onTap: () => Navigator.of(context).pop()),
                    const SizedBox(width: 12),
                    const Expanded(child: Text('الأدوار والصلاحيات', style: AppText.h2)),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const LoadingView()
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 30),
                        children: [
                          Text('كل دور = مجموعة صلاحيات. الأدوار الأساسية زي ما هي، وتقدر تعمل أدوار جديدة وتوزّعها على أعضاء المشاريع.',
                              style: AppText.bodyDim),
                          const SizedBox(height: 14),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: GlassCard(
                              radius: 20,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              onTap: () => _viewLocked('صلاحيات الأدمن',
                                  'الأدمن عنده كل الصلاحيات دايمًا — مقفولة ومش قابلة للإلغاء، وده مضمون في قاعدة البيانات نفسها مش في الشاشة بس.'),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: AppColors.violet.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Icon(Icons.admin_panel_settings_rounded,
                                        size: 20, color: AppColors.violet),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('الأدمن', style: AppText.h3.copyWith(fontSize: 15)),
                                        Text('كل الصلاحيات · مقفول',
                                            style: AppText.caption.copyWith(fontSize: 11.5)),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.lock_rounded, size: 16, color: AppColors.textDim),
                                ],
                              ),
                            ),
                          ),
                          ..._roles.map((r) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: GlassCard(
                                  radius: 20,
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  onTap: r.isOwner
                                      ? () => _viewLocked('صلاحيات المالك',
                                          'مالك المشروع عنده كل الصلاحيات دايمًا — مقفولة ومش قابلة للإلغاء.')
                                      : (r.isBuiltin ? null : () => _edit(r)),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: (r.isOwner ? AppColors.violet : AppColors.cyan)
                                              .withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(14),
                                        ),
                                        child: Icon(
                                          r.isOwner ? Icons.workspace_premium_rounded : Icons.shield_outlined,
                                          size: 20,
                                          color: r.isOwner ? AppColors.violet : AppColors.cyan,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(r.name, style: AppText.h3.copyWith(fontSize: 15)),
                                            Text(
                                              r.isOwner
                                                  ? 'كل الصلاحيات · مقفول'
                                                  : r.isBuiltin
                                                      ? 'دور أساسي'
                                                      : 'دور مخصص — اضغط للتعديل',
                                              style: AppText.caption.copyWith(fontSize: 11.5),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (!r.isBuiltin)
                                        IconButton(
                                          tooltip: 'حذف',
                                          onPressed: () => _delete(r),
                                          icon: const Icon(Icons.delete_outline_rounded,
                                              size: 18, color: AppColors.rose),
                                        ),
                                    ],
                                  ),
                                ),
                              )),
                          const SizedBox(height: 8),
                          if (state.isAdmin)
                            PillButton(label: 'دور جديد', icon: Icons.add_rounded, onTap: () => _edit())
                          else
                            const Text('إنشاء الأدوار متاح للأدمن بس.', style: AppText.caption),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
