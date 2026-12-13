import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/api.dart';
import '../services/cache.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/delete.dart';
import '../widgets/skeleton.dart';
import 'home_screen.dart';
import 'task_detail_screen.dart';
import 'visibility_screen.dart';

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

  @override
  void initState() {
    super.initState();
    _load();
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

  int get _done => _tasks.where((t) => t.status == TaskStatus.done).length;
  int get _percent => _tasks.isEmpty ? 0 : ((_done * 100) / _tasks.length).round();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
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
                        radius: 24,
                        padding: const EdgeInsets.all(18),
                        gradient: const LinearGradient(
                          colors: [Color(0x2E2E8BFF), Color(0x0FFFFFFF)],
                        ),
                        child: Row(
                          children: [
                            ProgressRing(
                              value: _percent / 100,
                              size: 62,
                              stroke: 7,
                              center: Text('$_percent%', style: AppText.caption.copyWith(
                                color: AppColors.text, fontWeight: FontWeight.w700)),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('تقدم الليست', style: AppText.h3.copyWith(fontSize: 15)),
                                  const SizedBox(height: 4),
                                  Text('$_done من ${_tasks.length} تاسك خلصوا', style: AppText.bodyDim),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      SectionTitle(title: 'التاسكات', trailing: Text('${_tasks.length}', style: AppText.caption)),
                      if (_loading)
                        const TaskCardSkeleton()
                      else if (_error != null)
                        ErrorView(message: _error!, onRetry: _load)
                      else if (_tasks.isEmpty)
                        EmptyState(
                          icon: Icons.playlist_add_check_rounded,
                          title: 'مفيش تاسكات في الليست دي',
                          subtitle: 'ضيف أول تاسك بالزرار اللي تحت، أو سجلها بالصوت من الرئيسية.',
                          action: state.canEdit
                              ? PillButton(label: 'إضافة تاسك', icon: Icons.add_rounded, onTap: _newTask, expand: false)
                              : null,
                        )
                      else
                        ..._tasks.asMap().entries.map((e) {
                          final t = e.value;
                          return SwipeToDelete(
                            itemKey: t.id,
                            label: t.title,
                            message: 'التاسك هتتشال من الليست ومن قائمة مهامك، وملاحظاتها كمان. تقدر ترجعها من زرار «تراجع» لمدة ٥ ثواني.',
                            onDelete: () async {
                              await Api.deleteTask(t.id);
                              if (mounted) setState(() => _tasks.removeWhere((x) => x.id == t.id));
                              context.read<AppState>().loadMyTasks(fresh: true);
                            },
                            onUndo: () async {
                              await Api.restoreTask(t.id);
                              await _load(fresh: true);
                            },
                            child: StaggerIn(
                              index: e.key,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: TaskCard(task: t),
                              ),
                            ),
                          );
                        }),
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
      backgroundColor: const Color(0xFF101838),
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
                            label: Text(s.label, style: const TextStyle(fontFamily: 'Cairo', fontSize: 12.5)),
                            selected: status == s,
                            onSelected: (_) => setSheet(() => status = s),
                            selectedColor: AppColors.violet.withValues(alpha: 0.35),
                            backgroundColor: Colors.white.withValues(alpha: 0.06),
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
