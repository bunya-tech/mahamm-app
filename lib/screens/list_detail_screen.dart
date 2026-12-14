import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/api.dart';
import '../services/cache.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/time_ar.dart';
import '../widgets/common.dart';
import '../widgets/delete.dart';
import '../widgets/quick_actions.dart';
import '../widgets/task_edit_sheet.dart';
import '../widgets/skeleton.dart';
import 'task_detail_screen.dart';
import 'visibility_screen.dart';

enum _Filter { all, mine, issue }

class ListDetailScreen extends StatefulWidget {
  final TaskListModel list;
  final Project project;
  const ListDetailScreen({super.key, required this.list, required this.project});

  @override
  State<ListDetailScreen> createState() => _ListDetailScreenState();
}

class _ListDetailScreenState extends State<ListDetailScreen> {
  List<TaskItem> _tasks = [];
  bool _loading = true;
  String? _error;
  final _searchController = TextEditingController();
  String _query = '';
  _Filter _filter = _Filter.all;
  bool _doneOpen = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load({bool fresh = false}) async {
    final hadCache = Cache.has('tasks:list:${widget.list.id}');
    if (!fresh) {
      setState(() {
        _loading = _tasks.isEmpty;
        _error = null;
      });
    }
    try {
      final tasks = await Api.tasksForList(widget.list.id, fresh: fresh);
      if (!mounted) return;
      setState(() {
        _tasks = tasks;
        _loading = false;
      });
      if (!fresh && hadCache) _load(fresh: true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'مش قادر أجيب التاسكات.';
        _loading = false;
      });
    }
  }

  void _afterQuickAction() {
    _load(fresh: true);
    context.read<AppState>().loadMyTasks(fresh: true);
  }

  int get _done => _tasks.where((t) => t.status == TaskStatus.done).length;
  int get _percent => _tasks.isEmpty ? 0 : ((_done * 100) / _tasks.length).round();

  List<TaskItem> get _searched {
    final q = _query.trim().toLowerCase();
    return _tasks.where((t) {
      if (q.isEmpty) return true;
      return t.title.toLowerCase().contains(q) || t.description.toLowerCase().contains(q);
    }).toList();
  }

  List<TaskItem> get _filtered {
    final rows = _searched;
    switch (_filter) {
      case _Filter.mine:
        final me = context.read<AppState>().profile?.id;
        return rows.where((t) => t.assigneeId != null && t.assigneeId == me).toList();
      case _Filter.issue:
        return rows.where((t) => t.status == TaskStatus.issue).toList();
      case _Filter.all:
        return rows;
    }
  }

  bool _needsSort(TaskItem t) => t.status != TaskStatus.done && t.assigneeId == null;

  List<TaskItem> _byStatus(List<TaskItem> rows, TaskStatus status, {bool skipUnsorted = true}) => rows
      .where((t) => t.status == status && (!skipUnsorted || !_needsSort(t)))
      .toList();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final rows = _filtered;
    final unsorted = rows.where(_needsSort).toList();
    final issue = _byStatus(rows, TaskStatus.issue);
    final todo = _byStatus(rows, TaskStatus.todo);
    final working = _byStatus(rows, TaskStatus.inProgress);
    final done = _byStatus(rows, TaskStatus.done);
    final nothing = rows.isEmpty && !_loading && _error == null;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: state.canEdit
          ? FloatingActionButton(
              onPressed: _newTask,
              backgroundColor: Colors.transparent,
              elevation: 0,
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  gradient: AppGradients.primary,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: AppColors.violet.withValues(alpha: 0.5), blurRadius: 24)],
                ),
                child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
              ),
            )
          : null,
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.list.title, style: AppText.h2, maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text(widget.project.name, style: AppText.caption),
                        ],
                      ),
                    ),
                    if (state.canManage)
                      IconPill(
                        icon: Icons.visibility_outlined,
                        tooltip: 'مين يشوف الليست',
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => VisibilityScreen(
                            targetId: widget.list.id,
                            title: widget.list.title,
                            isList: true,
                          ),
                        )),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                child: GlassCard(
                  radius: 20,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                  child: Row(
                    children: [
                      const Icon(Icons.search_rounded, size: 19, color: AppColors.textFaint),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          style: AppText.body.copyWith(fontSize: 13.5),
                          onChanged: (v) => setState(() => _query = v),
                          decoration: const InputDecoration(
                            hintText: 'دوّر على تاسك…',
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(vertical: 13),
                          ),
                        ),
                      ),
                      if (_query.isNotEmpty)
                        GestureDetector(
                          onTap: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          child: const Icon(Icons.close_rounded, size: 17, color: AppColors.textFaint),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                child: Row(
                  children: [
                    _filterChip('الكل', _Filter.all, _tasks.length),
                    const SizedBox(width: 8),
                    _filterChip('المسند ليّا', _Filter.mine, null),
                    const SizedBox(width: 8),
                    _filterChip('فيه مشكلة', _Filter.issue, _tasks.where((t) => t.status == TaskStatus.issue).length),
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
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 120),
                      children: [
                        GlassCard(
                          radius: 24,
                          padding: const EdgeInsets.all(16),
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
                          ),
                          child: Row(
                            children: [
                              ProgressRing(
                                value: _percent / 100,
                                size: 56,
                                stroke: 7,
                                center: Text('$_percent%',
                                    style: AppText.caption
                                        .copyWith(color: AppColors.text, fontWeight: FontWeight.w700)),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('تقدم الليست', style: AppText.h3.copyWith(fontSize: 14.5)),
                                    const SizedBox(height: 3),
                                    Text('$_done من ${_tasks.length} تاسك خلصوا', style: AppText.bodyDim),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (_loading)
                          const TaskCardSkeleton()
                        else if (_error != null)
                          ErrorView(message: _error!, onRetry: _load)
                        else if (nothing)
                          EmptyState(
                            icon: _query.isNotEmpty
                                ? Icons.search_off_rounded
                                : (_filter == _Filter.all
                                    ? Icons.playlist_add_check_rounded
                                    : Icons.filter_alt_off_rounded),
                            title: _query.isNotEmpty
                                ? 'مفيش تاسك بالاسم ده'
                                : (_filter == _Filter.all
                                    ? 'مفيش تاسكات في الليست دي'
                                    : 'مفيش تاسكات في الفلتر ده'),
                            subtitle: _query.isNotEmpty
                                ? 'جرّب كلمة تانية أو اختار «الكل».'
                                : (_filter == _Filter.all
                                    ? 'ضيف أول تاسك بالزرار اللي تحت، أو سجلها بالصوت من الرئيسية.'
                                    : 'جرّب «الكل» أو فلتر تاني.'),
                            action: state.canEdit && _query.isEmpty && _filter == _Filter.all
                                ? PillButton(
                                    label: 'إضافة تاسك', icon: Icons.add_rounded, onTap: _newTask, expand: false)
                                : null,
                          )
                        else ...[
                          if (unsorted.isNotEmpty)
                            _section(
                              title: 'محتاجة ترتيب',
                              hint: 'من غير مسند',
                              color: AppColors.violet,
                              icon: Icons.help_outline_rounded,
                              items: unsorted,
                            ),
                          if (issue.isNotEmpty)
                            _section(
                              title: 'فيه مشكلة',
                              color: AppColors.rose,
                              icon: Icons.report_problem_rounded,
                              items: issue,
                              prominent: true,
                            ),
                          if (todo.isNotEmpty)
                            _section(
                              title: 'لسه',
                              color: AppColors.amber,
                              icon: Icons.schedule_rounded,
                              items: todo,
                            ),
                          if (working.isNotEmpty)
                            _section(
                              title: 'شغال',
                              color: AppColors.cyan,
                              icon: Icons.play_circle_outline_rounded,
                              items: working,
                            ),
                          if (done.isNotEmpty)
                            _collapsedDone(done),
                        ],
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

  Widget _filterChip(String label, _Filter value, int? count) {
    final active = _filter == value;
    return GestureDetector(
      onTap: () => setState(() => _filter = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          gradient: active ? AppGradients.primary : null,
          color: active ? null : Colors.black.withValues(alpha: 0.035),
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: active ? Colors.transparent : AppColors.stroke),
        ),
        child: Text(
          count == null ? label : '$label · $count',
          style: AppText.caption.copyWith(
            fontSize: 11.5,
            color: active ? Colors.white : AppColors.textDim,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _section({
    required String title,
    required Color color,
    required IconData icon,
    required List<TaskItem> items,
    String? hint,
    bool prominent = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10, top: 4),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: prominent ? 0.22 : 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: color.withValues(alpha: prominent ? 0.6 : 0.35)),
                ),
                child: Icon(icon, size: 15, color: color),
              ),
              const SizedBox(width: 9),
              Text(
                title,
                style: AppText.h3.copyWith(
                  fontSize: prominent ? 16 : 15,
                  color: prominent ? color : AppColors.text,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text('${items.length}',
                    style: AppText.caption.copyWith(fontSize: 11, color: color, fontWeight: FontWeight.w700)),
              ),
              if (hint != null) ...[
                const SizedBox(width: 8),
                Text(hint, style: AppText.caption.copyWith(fontSize: 10.5)),
              ],
              const Spacer(),
            ],
          ),
        ),
        ...items.asMap().entries.map((e) => SwipeToDelete(
              itemKey: e.value.id,
              label: e.value.title,
              message: 'التاسك هتتشال من الليست ومن قائمة مهامك، وملاحظاتها كمان. تقدر ترجعها من زرار «تراجع» لمدة ٥ ثواني.',
              onDelete: () async {
                await Api.deleteTask(e.value.id);
                if (mounted) setState(() => _tasks.removeWhere((x) => x.id == e.value.id));
                context.read<AppState>().loadMyTasks(fresh: true);
              },
              onUndo: () async {
                await Api.restoreTask(e.value.id);
                await _load(fresh: true);
              },
              child: StaggerIn(
                index: e.key,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _ListTaskCard(task: e.value, onChanged: _afterQuickAction),
                ),
              ),
            )),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _collapsedDone(List<TaskItem> done) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _doneOpen = !_doneOpen),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: AppColors.mint.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.mint.withValues(alpha: 0.25)),
            ),
            child: Row(
              children: [
                Icon(Icons.check_circle_rounded, size: 16, color: AppColors.mint),
                const SizedBox(width: 8),
                Text('خلص', style: AppText.h3.copyWith(fontSize: 15, color: AppColors.mint)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.mint.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text('${done.length}',
                      style: AppText.caption
                          .copyWith(fontSize: 11, color: AppColors.mint, fontWeight: FontWeight.w700)),
                ),
                const Spacer(),
                Icon(
                  _doneOpen ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: AppColors.mint,
                ),
              ],
            ),
          ),
        ),
        if (_doneOpen) ...[
          const SizedBox(height: 10),
          ...done.asMap().entries.map((e) => SwipeToDelete(
                itemKey: e.value.id,
                label: e.value.title,
                message: 'التاسك هتتشال من الليست ومن قائمة مهامك، وملاحظاتها كمان. تقدر ترجعها من زرار «تراجع» لمدة ٥ ثواني.',
                onDelete: () async {
                  await Api.deleteTask(e.value.id);
                  if (mounted) setState(() => _tasks.removeWhere((x) => x.id == e.value.id));
                  context.read<AppState>().loadMyTasks(fresh: true);
                },
                onUndo: () async {
                  await Api.restoreTask(e.value.id);
                  await _load(fresh: true);
                },
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _ListTaskCard(task: e.value, onChanged: _afterQuickAction),
                ),
              )),
        ],
        const SizedBox(height: 8),
      ],
    );
  }

  Future<void> _newTask() async {
    final title = TextEditingController();
    final desc = TextEditingController();
    TaskStatus status = TaskStatus.todo;
    String? assignee;
    DateTime? due;
    final state = context.read<AppState>();
    if (state.users.isEmpty) await state.loadUsers();

    if (!mounted) return;
    final ok = await showModalBottomSheet<bool>(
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
                const Text('تاسك جديدة', style: AppText.h2),
                const SizedBox(height: 16),
                TextField(controller: title, decoration: const InputDecoration(hintText: 'عنوان التاسك'), style: AppText.body),
                const SizedBox(height: 12),
                TextField(
                    controller: desc,
                    maxLines: 3,
                    decoration: const InputDecoration(hintText: 'تفاصيل التاسك'),
                    style: AppText.body),
                const SizedBox(height: 14),
                const Text('الحالة', style: AppText.label),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: TaskStatus.values
                      .map((s) => ChoiceChip(
                            label: Text(s.shortLabel, style: const TextStyle(fontFamily: 'IBM Plex Sans Arabic', fontSize: 12.5)),
                            selected: status == s,
                            onSelected: (_) => setSheet(() => status = s),
                            selectedColor: const Color(0x2616A34A),
                            backgroundColor: Colors.black.withValues(alpha: 0.04),
                            side: const BorderSide(color: AppColors.stroke),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 14),
                const Text('مسند لـ', style: AppText.label),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: assignee,
                  dropdownColor: AppColors.surface,
                  style: AppText.body,
                  decoration: const InputDecoration(hintText: 'اختار الشخص'),
                  items: state.users
                      .map((u) => DropdownMenuItem(value: u.id, child: Text(u.fullName, style: AppText.body)))
                      .toList(),
                  onChanged: (v) => setSheet(() => assignee = v),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            firstDate: DateTime.now().subtract(const Duration(days: 30)),
                            lastDate: DateTime.now().add(const Duration(days: 365)),
                          );
                          if (picked != null) setSheet(() => due = picked);
                        },
                        icon: const Icon(Icons.event_rounded, size: 17, color: AppColors.cyan),
                        label: Text(
                          due == null ? 'تاريخ التسليم' : '${due!.day}/${due!.month}',
                          style: AppText.caption.copyWith(color: AppColors.text),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                PillButton(
                  label: 'إضافة التاسك',
                  onTap: () async {
                    if (title.text.trim().isEmpty) return;
                    await Api.createTask(
                      listId: widget.list.id,
                      projectId: widget.project.id,
                      title: title.text.trim(),
                      description: desc.text.trim(),
                      status: status,
                      assigneeId: assignee,
                      dueDate: due,
                    );
                    if (ctx.mounted) Navigator.of(ctx).pop(true);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok == true) _load();
  }
}

/// كارت التاسك في شاشة الليست: بيقول «واقف فين» في سطر، وفيه إجراءات سريعة.
class _ListTaskCard extends StatelessWidget {
  final TaskItem task;
  final VoidCallback onChanged;
  const _ListTaskCard({required this.task, required this.onChanged});

  Color get _color => switch (task.status) {
        TaskStatus.todo => AppColors.amber,
        TaskStatus.inProgress => AppColors.cyan,
        TaskStatus.done => AppColors.mint,
        TaskStatus.issue => AppColors.rose,
      };

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final last = task.updatedAt ?? task.createdAt;
    return GlassCard(
      padding: const EdgeInsets.all(14),
      radius: 22,
      color: _color.withValues(alpha: 0.04),
      border: Border(
        top: const BorderSide(color: AppColors.stroke),
        bottom: const BorderSide(color: AppColors.stroke),
        left: const BorderSide(color: AppColors.stroke),
        right: BorderSide(color: _color, width: 4),
      ),
      onTap: () async {
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => TaskDetailScreen(taskId: task.id)),
        );
        onChanged();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusChip(
                label: task.status.shortLabel,
                color: _color,
                icon: TaskStatusStyle.icon(task.status),
                compact: true,
              ),
              const Spacer(),
              if (state.canEdit)
                IconButton(
                  tooltip: 'تعديل التاسك',
                  visualDensity: VisualDensity.compact,
                  onPressed: () async {
                    final saved = await showTaskEditSheet(context, task);
                    if (saved) onChanged();
                  },
                  icon: const Icon(Icons.edit_outlined, size: 19, color: AppColors.textDim),
                ),
              TaskQuickActions(task: task, onChanged: onChanged),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            task.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.h3.copyWith(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              if (task.assigneeName != null && task.assigneeName!.isNotEmpty) ...[
                UserAvatar(name: task.assigneeName!, size: 20),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    task.assigneeName!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(fontSize: 11.5),
                  ),
                ),
              ] else
                StatusChip(
                  label: 'مش مسند',
                  color: AppColors.rose,
                  icon: Icons.person_off_outlined,
                  compact: true,
                ),
              if (task.listTitle != null && task.listTitle!.isNotEmpty) ...[
                const SizedBox(width: 8),
                Text('·', style: AppText.caption.copyWith(fontSize: 11)),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    task.listTitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(fontSize: 11.5),
                  ),
                ),
              ],
              const Spacer(),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.history_rounded, size: 12, color: AppColors.textFaint),
              const SizedBox(width: 4),
              Text(
                last == null ? 'آخر تحديث: —' : 'آخر تحديث: ${arRelative(last)}',
                style: AppText.caption.copyWith(fontSize: 10.5, color: AppColors.textFaint),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
