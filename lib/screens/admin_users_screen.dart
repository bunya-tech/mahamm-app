import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/api.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  bool _loading = false;

  Future<void> _reload() async {
    setState(() => _loading = true);
    await context.read<AppState>().loadUsers();
    if (mounted) setState(() => _loading = false);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  /// حذف نهائي: تأكيد واضح بيوضح الاسم والدور وعدد التاسكات المسندة.
  Future<void> _deleteUser(Profile u, AppState state) async {
    int assigned = 0;
    try {
      assigned = await Api.assignedTaskCount(u.id);
    } catch (_) {}
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('حذف ${u.fullName}؟', style: AppText.h3),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(u.email, style: AppText.caption),
            const SizedBox(height: 10),
            Wrap(spacing: 6, children: [
              StatusChip(label: u.role.label, color: AppColors.violet, compact: true),
              StatusChip(label: '$assigned تاسك مسندة له', color: AppColors.blue, compact: true),
            ]),
            const SizedBox(height: 12),
            Text(
              'الحساب هيتحذف نهائيًا ومش هيرجع. التاسكات المسندة له هتبقى «غير معيّن»، وملاحظاته هتظهر باسم «مستخدم محذوف»، والإجراء بيتسجل في سجل الإدارة.',
              style: AppText.bodyDim,
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('إلغاء', style: AppText.label)),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('احذف نهائيًا',
                style: AppText.label.copyWith(color: AppColors.rose, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await Api.deleteUser(u.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(duration: const Duration(seconds: 3), dismissDirection: DismissDirection.horizontal, 
        content: Text('اتحذف ${u.fullName}', style: AppText.body),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        backgroundColor: const Color(0xFFFFFFFF),
      ));
      await _reload();
      if (mounted) await context.read<AppState>().loadMyTasks(fresh: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(duration: const Duration(seconds: 3), dismissDirection: DismissDirection.horizontal, 
        content: Text(e.toString(), style: AppText.body),
        backgroundColor: AppColors.rose.withValues(alpha: 0.9),
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _newUser,
        backgroundColor: Colors.transparent,
        elevation: 0,
        label: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          decoration: BoxDecoration(
            gradient: AppGradients.primary,
            borderRadius: BorderRadius.circular(100),
            boxShadow: [BoxShadow(color: AppColors.violet.withValues(alpha: 0.5), blurRadius: 24)],
          ),
          child: Row(children: [
            const Icon(Icons.person_add_alt_1_rounded, color: Colors.white, size: 19),
            const SizedBox(width: 8),
            Text('مستخدم جديد', style: AppText.button.copyWith(fontSize: 14)),
          ]),
        ),
      ),
      body: RefreshIndicator(
        color: AppColors.cyan,
        backgroundColor: AppColors.surface,
        onRefresh: _reload,
        child: ListView(
          padding: EdgeInsets.fromLTRB(pagePad(context), 10, pagePad(context), 28),
          children: [
            const Text('المستخدمين', style: AppText.h1),
            const SizedBox(height: 4),
            Text('${state.users.length} حساب · الصلاحيات بتتحدد من هنا', style: AppText.bodyDim),
            const SizedBox(height: 18),
            if (_loading && state.users.isEmpty)
              const Padding(padding: EdgeInsets.symmetric(vertical: 50), child: LoadingView())
            else
              ...state.users.map((u) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: GlassCard(
                      radius: 22,
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          UserAvatar(name: u.fullName, size: 42, highlight: u.role == AppRole.admin),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(u.fullName, style: AppText.body.copyWith(fontWeight: FontWeight.w700)),
                                const SizedBox(height: 2),
                                Text(u.email, style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  children: [
                                    StatusChip(
                                      label: u.role.label,
                                      color: u.role == AppRole.admin
                                          ? AppColors.violet
                                          : u.role == AppRole.manager
                                              ? AppColors.blue
                                              : u.role == AppRole.viewer
                                                  ? AppColors.textFaint
                                                  : AppColors.cyan,
                                      compact: true,
                                    ),
                                    StatusChip(
                                      label: u.isActive ? 'نشط' : 'موقوف',
                                      color: u.isActive ? AppColors.mint : AppColors.rose,
                                      compact: true,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          PopupMenuButton<String>(
                            icon: const Icon(Icons.more_vert_rounded, color: AppColors.textFaint, size: 20),
                            color: AppColors.surface,
                            onSelected: (v) async {
                              if (v == 'delete') {
                                await _deleteUser(u, state);
                                return;
                              }
                              if (v == 'active') {
                                await Api.updateUser(u.id, isActive: !u.isActive);
                              } else {
                                await Api.updateUser(u.id, role: AppRole.values.firstWhere((r) => r.code == v));
                              }
                              await _reload();
                            },
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: 'active',
                                child: Text(u.isActive ? 'إيقاف الحساب' : 'تنشيط الحساب', style: AppText.body),
                              ),
                              ...AppRole.values.map((r) => PopupMenuItem(
                                    value: r.code,
                                    child: Text('تغيير الدور: ${r.label}', style: AppText.body),
                                  )),
                              if (u.id != state.profile?.id)
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Text('حذف المستخدم', style: TextStyle(
                                      fontFamily: 'IBM Plex Sans Arabic', fontSize: 14, color: AppColors.rose, fontWeight: FontWeight.w700)),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  )),
          ],
        ),
      ),
    );
  }

  Future<void> _newUser() async {
    final name = TextEditingController();
    final email = TextEditingController();
    final password = TextEditingController();
    AppRole role = AppRole.member;
    String? error;
    bool busy = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFFFFFF),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: SheetHandle()),
                const Text('مستخدم جديد', style: AppText.h2),
                const SizedBox(height: 4),
                const Text('الحساب بيتعمل من هنا، وبعدها المستخدم يدخل بالإيميل والباسورد.', style: AppText.caption),
                const SizedBox(height: 16),
                TextField(controller: name, decoration: const InputDecoration(hintText: 'الاسم'), style: AppText.body),
                const SizedBox(height: 12),
                TextField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(hintText: 'الإيميل'),
                    style: AppText.body),
                const SizedBox(height: 12),
                TextField(
                    controller: password,
                    decoration: const InputDecoration(hintText: 'باسورد مؤقت (6 حروف أو أكتر)'),
                    style: AppText.body),
                const SizedBox(height: 16),
                const Text('الدور', style: AppText.label),
                const SizedBox(height: 8),
                ...AppRole.values.map((r) => RadioListTile<AppRole>(
                      value: r,
                      // ignore: deprecated_member_use
                      groupValue: role,
                      // ignore: deprecated_member_use
                      onChanged: (v) => setSheet(() => role = v ?? AppRole.member),
                      activeColor: AppColors.cyan,
                      contentPadding: EdgeInsets.zero,
                      title: Text(r.label, style: AppText.body),
                      subtitle: Text(r.hint, style: AppText.caption),
                    )),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(error!, style: AppText.caption.copyWith(color: AppColors.rose)),
                ],
                const SizedBox(height: 16),
                PillButton(
                  label: 'إنشاء الحساب',
                  loading: busy,
                  onTap: busy
                      ? null
                      : () async {
                          if (name.text.trim().isEmpty || !email.text.contains('@') || password.text.length < 6) {
                            setSheet(() => error = 'اكمل البيانات: اسم، إيميل صحيح، وباسورد 6 حروف على الأقل.');
                            return;
                          }
                          setSheet(() {
                            busy = true;
                            error = null;
                          });
                          try {
                            await Api.createUser(
                              email: email.text,
                              password: password.text,
                              fullName: name.text,
                              role: role,
                            );
                            if (ctx.mounted) Navigator.of(ctx).pop();
                            await _reload();
                          } catch (e) {
                            setSheet(() {
                              busy = false;
                              error = 'مش قادر أعمل الحساب: ${e.toString().replaceFirst('ApiException: ', '')}';
                            });
                          }
                        },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
