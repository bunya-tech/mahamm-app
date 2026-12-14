import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../models/models.dart';
import '../services/api.dart';
import '../services/cache.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/delete.dart';
import '../widgets/skeleton.dart';
import 'list_detail_screen.dart';

class ProjectDetailScreen extends StatefulWidget {
  final Project project;
  const ProjectDetailScreen({super.key, required this.project});

  @override
  State<ProjectDetailScreen> createState() => _ProjectDetailScreenState();
}

class _ProjectDetailScreenState extends State<ProjectDetailScreen> {
  List<TaskListModel> _lists = [];
  List<Profile> _members = [];
  /// العدد الحقيقي للأعضاء من السيرفر (الدالة بتتخطى RLS) — بيسقط لعدد الصفوف المرئية لو الدالة مش موجودة.
  int? _memberCount;
  /// صلاحياتي في المشروع ده (من الدالة my_project_permissions) — بتحدد مين يفتح شيت الأعضاء ويعمل إيه.
  Set<String> _myPerms = <String>{};
  Map<String, ProjectMember> _memberRoles = {};
  List<AppRoleDef> _roles = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool fresh = false}) async {
    final hadCache = Cache.has('lists:${widget.project.id}');
    if (!fresh) {
      setState(() {
        _loading = _lists.isEmpty;
        _error = null;
      });
    }
    try {
      final res = await Future.wait([
        Api.lists(widget.project.id, fresh: fresh),
        Api.projectMembers(widget.project.id),
        Api.projectMemberCount(widget.project.id),
        Api.myProjectPermissions(widget.project.id),
      ]);
      final lists = res[0] as List<TaskListModel>;
      final memberRows = res[1] as List<ProjectMember>;
      if (!mounted) return;
      setState(() {
        _lists = lists;
        _memberCount = res[2] as int?;
        _myPerms = res[3] as Set<String>;
        _members = memberRows.map((m) => m.profile).toList();
        _memberRoles = {for (final m in memberRows) m.profile.id: m};
        _loading = false;
      });
      if (!fresh && hadCache) _load(fresh: true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'مش قادر أجيب بيانات المشروع.';
        _loading = false;
      });
    }
  }

  int get _total => _lists.fold(0, (s, l) => s + l.totalTasks);
  int get _done => _lists.fold(0, (s, l) => s + l.doneTasks);
  int get _percent => _total == 0 ? 0 : ((_done * 100) / _total).round();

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
                    Expanded(child: Text(widget.project.name, style: AppText.h2, maxLines: 1, overflow: TextOverflow.ellipsis)),
                    if (state.canManage || _myPerms.contains('view_members'))
                      IconPill(icon: Icons.person_add_alt_rounded, tooltip: 'أعضاء المشروع', onTap: () => _manageMembers()),
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.cyan,
                  backgroundColor: AppColors.surface,
                  onRefresh: _load,
                  child: PageWidth(
                    child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 120),
                    children: [
                      GlassCard(
                        radius: 28,
                        padding: const EdgeInsets.all(20),
                        color: Colors.white,
                        child: Row(
                          children: [
                            ProgressRing(
                              value: _percent / 100,
                              size: 84,
                              stroke: 9,
                              center: Text('$_percent%',
                                  style: AppText.h3.copyWith(fontSize: 15)),
                            ),
                            const SizedBox(width: 18),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('تقدم المشروع', style: AppText.h3),
                                  const SizedBox(height: 6),
                                  Text('$_done مكتمل من $_total تاسك', style: AppText.bodyDim),
                                  const SizedBox(height: 8),
                                  Text('${_lists.length} ليست · ${_memberCount ?? _members.length} عضو', style: AppText.caption),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      SectionTitle(
                        title: 'الليستات',
                        action: state.canEdit ? 'إضافة ليست' : null,
                        onAction: _newList,
                      ),
                      if (_loading)
                        const ProjectCardSkeleton()
                      else if (_error != null)
                        ErrorView(message: _error!, onRetry: _load)
                      else if (_lists.isEmpty)
                        EmptyState(
                          icon: Icons.list_alt_rounded,
                          title: 'مفيش ليستات في المشروع',
                          subtitle: 'الليست هي مجموعة تاسكات جوه المشروع (زي: تيست المشروع).',
                          action: state.canEdit
                              ? PillButton(label: 'إضافة ليست', icon: Icons.add_rounded, onTap: _newList, expand: false)
                              : null,
                        )
                      else
                        ..._lists.map((l) => SwipeToDelete(
                              itemKey: l.id,
                              label: l.title,
                              message: 'الليست وكل التاسكات اللي جواها هتتشال من المشروع. تقدر ترجعهم من «تراجع» لمدة ٥ ثواني.',
                              enabled: state.canManage,
                              onDelete: () async {
                                await Api.deleteList(l.id);
                                if (mounted) setState(() => _lists.removeWhere((x) => x.id == l.id));
                                context.read<AppState>().loadMyTasks(fresh: true);
                              },
                              onUndo: () async {
                                await Api.restoreList(l.id);
                                await _load(fresh: true);
                              },
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: GestureDetector(
                                  onLongPress: state.canManage ? () => _editList(l) : null,
                                  child: _ListCard(
                                  list: l,
                                  onMenu: state.canManage ? () => _listMenu(l) : null,
                                  onTap: () async {
                                    await Navigator.of(context).push(MaterialPageRoute(
                                        builder: (_) => ListDetailScreen(list: l, project: widget.project)));
                                    if (mounted) _load();
                                  },
                                  ),
                                ),
                              ),
                            )),
                    ],
                  ),
                ),
      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _listMenu(TaskListModel l) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(color: AppColors.stroke, borderRadius: BorderRadius.circular(4)),
                ),
              ),
              const SizedBox(height: 14),
              Text(l.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: AppText.h3.copyWith(fontSize: 15.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.edit_outlined, color: AppColors.text),
                title: Text('تعديل بيانات الليستة', style: AppText.body.copyWith(fontWeight: FontWeight.w700)),
                onTap: () => Navigator.of(ctx).pop('edit'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.delete_outline_rounded, color: AppColors.rose),
                title: Text('حذف الليستة',
                    style: AppText.body.copyWith(color: AppColors.rose, fontWeight: FontWeight.w700)),
                onTap: () => Navigator.of(ctx).pop('delete'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'edit') {
      await _editList(l);
      return;
    }
    final appState = context.read<AppState>();
    final ok = await confirmDelete(
      context,
      title: 'حذف «${l.title}»؟',
      message: 'الليست وكل التاسكات اللي جواها هتتشال من المشروع، وبروجرس المشروع هيتحسب من جديد. تقدر ترجعها من «تراجع» لمدة ٥ ثواني.',
    );
    if (!ok) return;
    try {
      await Api.deleteList(l.id);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(dismissDirection: DismissDirection.horizontal, content: Text('مقدرتش أحذف الليستة.'), duration: Duration(seconds: 3)),
      );
      return;
    }
    if (!mounted) return;
    setState(() => _lists.removeWhere((x) => x.id == l.id));
    showDeletedSnack(context, label: l.title, onUndo: () async {
      await Api.restoreList(l.id);
      await _load(fresh: true);
      await appState.loadMyTasks(fresh: true);
    });
    await appState.loadMyTasks(fresh: true);
    await _load(fresh: true);
  }

  Future<void> _editList(TaskListModel l) async {
    final title = TextEditingController(text: l.title);
    final desc = TextEditingController(text: l.description);
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFFFFFF),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: SheetHandle()),
            const Text('تعديل الليست', style: AppText.h2),
            const SizedBox(height: 16),
            TextField(controller: title, decoration: const InputDecoration(hintText: 'اسم الليست'), style: AppText.body),
            const SizedBox(height: 12),
            TextField(
              controller: desc,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'وصف مختصر (اختياري)'),
              style: AppText.body,
            ),
            const SizedBox(height: 20),
            PillButton(
              label: 'احفظ',
              onTap: () async {
                if (title.text.trim().isEmpty) return;
                await Api.updateList(l.id, title: title.text.trim(), description: desc.text.trim());
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              },
            ),
          ],
        ),
      ),
    );
    if (saved == true && mounted) {
      await _load(fresh: true);
    }
  }

  Future<void> _newList() async {
    final title = TextEditingController();
    final desc = TextEditingController();
    bool isPrivate = false;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFFFFFF),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: SheetHandle()),
              const Text('ليست جديدة', style: AppText.h2),
              const SizedBox(height: 16),
              TextField(controller: title, decoration: const InputDecoration(hintText: 'اسم الليست'), style: AppText.body),
              const SizedBox(height: 12),
              TextField(
                  controller: desc,
                  decoration: const InputDecoration(hintText: 'وصف (اختياري)'),
                  style: AppText.body),
              const SizedBox(height: 8),
              SwitchListTile(
                value: isPrivate,
                onChanged: (v) => setSheet(() => isPrivate = v),
                activeThumbColor: AppColors.cyan,
                contentPadding: EdgeInsets.zero,
                title: const Text('ليست خاصة', style: AppText.body),
                subtitle: const Text('تظهر بس للي تختارهم', style: AppText.caption),
              ),
              const SizedBox(height: 12),
              PillButton(
                label: 'إضافة',
                onTap: () async {
                  if (title.text.trim().isEmpty) return;
                  await Api.createList(widget.project.id, title.text.trim(),
                      description: desc.text.trim(), isPrivate: isPrivate);
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                },
              ),
            ],
          ),
        ),
      ),
    );
    if (ok == true) _load();
  }

  Future<void> _manageMembers() async {
    final state = context.read<AppState>();
    if (state.users.isEmpty) await state.loadUsers();
    if (_roles.isEmpty) _roles = await Api.roles();
    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFFFFFF),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final canChangeRole = state.isAdmin || _myPerms.contains('change_member_role');
          final canRemove = state.isAdmin || _myPerms.contains('remove_member');
          final canInvite = state.isAdmin || _myPerms.contains('invite_member');
          final memberIds = _members.map((m) => m.id).toSet();
          final outsiders = state.users.where((u) => !memberIds.contains(u.id)).toList();
          Future<void> refresh() async {
            final rows = await Api.projectMembers(widget.project.id);
            if (!ctx.mounted) return;
            setSheet(() {
              _members = rows.map((m) => m.profile).toList();
              _memberRoles = {for (final m in rows) m.profile.id: m};
            });
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: SheetHandle()),
                  const Text('أعضاء المشروع', style: AppText.h2),
                  const SizedBox(height: 4),
                  const Text('الدور بيحدد كل واحد يقدر يعمل إيه — والمالك مايتشالش ولا يتغيّر دوره',
                      style: AppText.caption),
                  const SizedBox(height: 14),
                  ..._members.map((u) {
                    final info = _memberRoles[u.id];
                    final isOwner = info?.roleKey == 'owner';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GlassCard(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        radius: 18,
                        child: Row(
                          children: [
                            UserAvatar(name: u.fullName, size: 34),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(u.fullName, style: AppText.body, maxLines: 1, overflow: TextOverflow.ellipsis),
                                  Text(u.email, maxLines: 1, overflow: TextOverflow.ellipsis,
                                      style: AppText.caption.copyWith(fontSize: 11)),
                                ],
                              ),
                            ),
                            if (isOwner)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppColors.violet.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: AppColors.violet.withValues(alpha: 0.35)),
                                ),
                                child: Text('المالك',
                                    style: AppText.caption.copyWith(
                                        fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.violet)),
                              )
                            else ...[
                              if (!canChangeRole)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.03),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: AppColors.stroke),
                                  ),
                                  child: Text(info?.roleName ?? 'عضو',
                                      style: AppText.caption.copyWith(fontSize: 12, fontWeight: FontWeight.w700)),
                                )
                              else
                              PopupMenuButton<String>(
                                tooltip: 'تغيير الدور',
                                color: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                                onSelected: (key) async {
                                  await Api.setMemberRole(widget.project.id, u.id, key);
                                  await refresh();
                                },
                                itemBuilder: (c) => _roles
                                    .where((r) => !r.isOwner)
                                    .map((r) => PopupMenuItem<String>(
                                          value: r.key,
                                          child: Row(
                                            children: [
                                              Icon(
                                                info?.roleKey == r.key
                                                    ? Icons.radio_button_checked_rounded
                                                    : Icons.radio_button_unchecked_rounded,
                                                size: 16,
                                                color: AppColors.violet,
                                              ),
                                              const SizedBox(width: 8),
                                              Text(r.name, style: AppText.body.copyWith(fontSize: 13.5)),
                                            ],
                                          ),
                                        ))
                                    .toList(),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.03),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: AppColors.stroke),
                                  ),
                                  constraints: const BoxConstraints(minWidth: 72),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          info?.roleName ?? 'عضو',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppText.caption.copyWith(
                                              fontSize: 12, fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(Icons.expand_more_rounded, size: 16, color: AppColors.textDim),
                                    ],
                                  ),
                                ),
                              ),
                              // فاصل واضح: أيقونة الشيل زر لوحده، مش ملزوقة في شيب الدور
                              if (canRemove) ...[
                              Container(
                                width: 1,
                                height: 22,
                                margin: const EdgeInsetsDirectional.only(start: 8, end: 6),
                                color: AppColors.stroke,
                              ),
                              Container(
                                decoration: BoxDecoration(
                                  color: AppColors.rose.withValues(alpha: 0.10),
                                  shape: BoxShape.circle,
                                ),
                                child: IconButton(
                                  tooltip: 'شيله من المشروع',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () async {
                                    await ApiMembers.removeProjectMember(widget.project.id, u.id);
                                    await refresh();
                                  },
                                  icon: const Icon(Icons.person_remove_outlined, size: 17, color: AppColors.rose),
                                ),
                              ),
                              ],
                            ],
                          ],
                        ),
                      ),
                    );
                  }),
                  if (canInvite && outsiders.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    const Text('ضيف حد للمشروع', style: AppText.h3),
                    const SizedBox(height: 8),
                    ...outsiders.map((u) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              UserAvatar(name: u.fullName, size: 30),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text('${u.fullName} · ${u.email}',
                                    maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption),
                              ),
                              TextButton(
                                onPressed: () async {
                                  await Api.addProjectMember(widget.project.id, u.id, AppRole.member);
                                  await refresh();
                                },
                                child: const Text('إضافة'),
                              ),
                            ],
                          ),
                        )),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
    if (mounted) _load();
  }
}

class _ListCard extends StatelessWidget {
  final TaskListModel list;
  final VoidCallback onTap;
  final VoidCallback? onMenu;
  const _ListCard({required this.list, required this.onTap, this.onMenu});

  @override
  Widget build(BuildContext context) {
    final variant = AppConfig.listCardVariant;
    return variant == 'strip' ? _stripCard() : _cornerCard();
  }

  /// المحتوى نفسه في الشكلين — العنوان، البروجرس، العدّاد، وزر الخيارات.
  Widget _content({required Widget badge, bool faintWatermark = false}) {
    return Stack(
      children: [
        if (faintWatermark)
          Positioned(
            left: -34,
            bottom: -38,
            child: IgnorePointer(
              child: Icon(
                Icons.format_list_bulleted_rounded,
                size: 140,
                color: AppColors.violet.withValues(alpha: 0.14),
              ),
            ),
          ),
        Row(
          children: [
            badge,
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          list.title,
                          textAlign: TextAlign.right,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.h3.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            height: 1.35,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      if (list.isPrivate)
                        const Padding(
                          padding: EdgeInsets.only(right: 6),
                          child: Icon(Icons.lock_outline_rounded, size: 14, color: AppColors.textFaint),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(100),
                    child: Container(
                      height: 8,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerRight,
                        widthFactor: (list.percent.clamp(0, 100)) / 100,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: AppGradients.cool,
                            borderRadius: BorderRadius.circular(100),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.cyan.withValues(alpha: 0.45),
                                blurRadius: 12,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        '${list.doneTasks} من ${list.totalTasks} تاسكات',
                        style: AppText.caption.copyWith(fontSize: 12.5, color: AppColors.textDim),
                      ),
                      const Spacer(),
                      Text(
                        '${list.percent}%',
                        style: AppText.caption.copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDim,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (onMenu != null)
              IconButton(
                tooltip: 'خيارات الليستة',
                visualDensity: VisualDensity.compact,
                onPressed: onMenu,
                icon: const Icon(Icons.more_vert_rounded, size: 18, color: AppColors.textFaint),
              ),
          ],
        ),
      ],
    );
  }

  Widget _badge({double size = 44, double iconSize = 21}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.violet,
        borderRadius: BorderRadius.circular(size * 0.36),
        boxShadow: [
          BoxShadow(
            color: AppColors.violet.withValues(alpha: 0.28),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(Icons.format_list_bulleted_rounded, color: Colors.white, size: iconSize),
    );
  }

  /// (أ) كارت أبيض + جراديانت حقيقي في ركن الأيقونة، بيتلاشى على تلت الكارت.
  Widget _cornerCard() {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      radius: 24,
      onTap: onTap,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: AlignmentDirectional.centerEnd,
                    radius: 1.15,
                    stops: const [0.0, 0.34, 1.0],
                    colors: [
                      AppColors.violet.withValues(alpha: 0.22),
                      AppColors.violet.withValues(alpha: 0.05),
                      AppColors.violet.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _content(badge: _badge()),
        ],
      ),
    );
  }

  /// (ب) كارت أبيض نضيف + شريط لون قوي على الحرف، من غير أي ووترمارك.
  Widget _stripCard() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.text.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Material(
          color: Colors.white,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: [
                PositionedDirectional(
                  top: 0,
                  bottom: 0,
                  start: 0,
                  child: Container(width: 10, color: AppColors.violet),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
                  child: _content(badge: _badge(size: 38, iconSize: 19)),
                ),
                // البوردر فوق الشريط عشان حرف الكارت يفضل متعرّف في كل الحالات
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppColors.stroke),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
