import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/api.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/delete.dart';
import '../widgets/skeleton.dart';
import '../widgets/task_edit_sheet.dart';
import 'task_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // البيانات بتيجي من الستور (كاش فوري) — مفيش نداء شبكة هنا
  }

  Future<void> _refresh() async {
    await context.read<AppState>().refreshAll();
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'صباح الخير';
    if (h < 17) return 'نهارك سعيد';
    return 'مساء الخير';
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final name = state.profile?.fullName.split(' ').first ?? '';
    final tasks = state.myTasks;
    final today = tasks.where((t) => state.focus.contains(t.id)).toList();
    final open = tasks.where((t) => t.status == TaskStatus.todo).length;
    final working = tasks.where((t) => t.status == TaskStatus.inProgress).length;
    final done = tasks.where((t) => t.status == TaskStatus.done).length;
    final issue = tasks.where((t) => t.status == TaskStatus.issue).length;
    final total = tasks.length;
    final firstLoad = state.firstRun && tasks.isEmpty;
    final percent = total == 0 ? 0 : (done * 100 / total).round();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RefreshIndicator(
      color: AppColors.cyan,
      backgroundColor: AppColors.surface,
      onRefresh: _refresh,
      child: PageWidth(
        child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 110),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_greeting(), style: AppText.bodyDim),
                    const SizedBox(height: 2),
                    Text(name.isEmpty ? 'أهلاً' : name, style: AppText.h1),
                  ],
                ),
              ),
              IconPill(
                icon: Icons.refresh_rounded,
                tooltip: 'تحديث',
                onTap: _refresh,
              ),
            ],
          ),
          const SizedBox(height: 18),
          _TodayCard(percent: percent, open: open, done: done, issue: issue, working: working),
          const SizedBox(height: 22),
          SectionTitle(
            title: 'هشتغل عليه النهاردة',
            trailing: Text(
              '${today.length} تاسك',
              style: AppText.caption,
            ),
          ),
          if (firstLoad)
            const TaskCardSkeleton()
          else if (state.error != null && tasks.isEmpty)
            ErrorView(message: state.error!, onRetry: _refresh)
          else if (today.isEmpty)
            GlassCard(
              child: Row(
                children: [
                  const Icon(Icons.wb_sunny_outlined, color: AppColors.amber, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'اختار من تاسكاتك تحت اللي هتشتغل عليه النهاردة، وهيظهر هنا.',
                      style: AppText.bodyDim,
                    ),
                  ),
                ],
              ),
            )
          else
            ...today.map((t) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TaskCard(task: t, showProject: true),
                )),
          const SizedBox(height: 22),
          SectionTitle(
            title: 'كل تاسكاتي',
            trailing: Text('$total تاسك', style: AppText.caption),
          ),
          if (!firstLoad)
            if (tasks.isEmpty)
              EmptyState(
                icon: Icons.task_alt_rounded,
                title: 'مفيش تاسكات مسندة لك',
                subtitle: 'لما حد يسند لك تاسك هتلاقيها هنا.',
              )
            else
              ...tasks.asMap().entries.map((e) {
                final t = e.value;
                return SwipeToDelete(
                  itemKey: t.id,
                  label: t.title,
                  message: 'التاسك هتتشال من شغلك ومن الليست، وملاحظاتها كمان. تقدر ترجعها من «تراجع» لمدة ٥ ثواني.',
                  onDelete: () async {
                    await Api.deleteTask(t.id);
                    await state.loadMyTasks(fresh: true);
                  },
                  onUndo: () async {
                    await Api.restoreTask(t.id);
                    await state.loadMyTasks(fresh: true);
                  },
                  child: StaggerIn(
                    index: e.key,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TaskCard(task: t, showProject: true),
                    ),
                  ),
                );
              }),
        ],
      ),
      ),
      ),
    );
  }
}

class _TodayCard extends StatelessWidget {
  final int percent;
  final int open;
  final int done;
  final int issue;
  final int working;
  const _TodayCard(
      {required this.percent, required this.open, required this.done, required this.issue, required this.working});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(20),
      radius: 30,
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF1FBF5B), Color(0xFF0E8A45)],
      ),
      border: Border.all(color: const Color(0x33FFFFFF), width: 1),
      boxShadow: const [
        BoxShadow(color: Color(0x2E0E8A45), blurRadius: 26, offset: Offset(0, 12)),
      ],
      child: Row(
        children: [
          ProgressRing(
            value: percent / 100,
            size: 92,
            stroke: 9,
            gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0B7A3B), Color(0xFF075C2C)]),
            track: const Color(0x33FFFFFF),
            center: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('$percent%', style: AppText.h3.copyWith(color: Colors.white)),
                Text('إنجاز', style: AppText.caption.copyWith(fontSize: 10, color: Colors.white)),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ملخص شغلك', style: AppText.h3.copyWith(color: Colors.white)),
                const SizedBox(height: 4),
                Text('محسوب من حالات التاسكات المسندة لك',
                    style: AppText.caption.copyWith(color: const Color(0xE6FFFFFF))),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _MiniStat(label: 'لسه', value: open, color: AppColors.amber),
                    const SizedBox(width: 6),
                    _MiniStat(label: 'شغال', value: working, color: AppColors.cyan),
                    const SizedBox(width: 6),
                    _MiniStat(label: 'خلص', value: done, color: AppColors.mint),
                    const SizedBox(width: 6),
                    _MiniStat(label: 'مشكلة', value: issue, color: AppColors.rose),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  const _MiniStat({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white),
        ),
        child: Column(
          children: [
            Text('$value',
                style: const TextStyle(
                    fontFamily: 'IBM Plex Sans Arabic',
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111827))),
            Text(label,
                style: AppText.caption.copyWith(fontSize: 10.5, color: const Color(0xFF4B5563))),
          ],
        ),
      ),
    );
  }
}

class TaskCard extends StatelessWidget {
  final TaskItem task;
  final bool showProject;
  const TaskCard({super.key, required this.task, this.showProject = false});

  Color get _statusColor => switch (task.status) {
        TaskStatus.todo => AppColors.amber,
        TaskStatus.inProgress => AppColors.cyan,
        TaskStatus.done => AppColors.mint,
        TaskStatus.issue => AppColors.rose,
      };

  IconData get _statusIcon => switch (task.status) {
        TaskStatus.todo => Icons.schedule_rounded,
        TaskStatus.inProgress => Icons.play_circle_outline_rounded,
        TaskStatus.done => Icons.check_circle_rounded,
        TaskStatus.issue => Icons.report_problem_rounded,
      };

  Future<void> _openMenu(BuildContext context, AppState state) async {
    if (!state.canEdit) return;
    await showItemActions(
      context,
      label: task.title,
      deleteMessage: 'التاسك هتتشال من الليست ومن قائمة مهامك، وملاحظاتها كمان. تقدر ترجعها من زرار «تراجع» لمدة ٥ ثواني.',
      onDelete: () async {
        await Api.deleteTask(task.id);
        await state.loadMyTasks(fresh: true);
      },
      onUndo: () async {
        await Api.restoreTask(task.id);
        await state.loadMyTasks(fresh: true);
      },
      extra: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.edit_outlined, color: AppColors.text),
          title: Text('تعديل', style: AppText.body.copyWith(fontWeight: FontWeight.w700)),
          onTap: () async {
            Navigator.of(context).pop();
            final saved = await showTaskEditSheet(context, task);
            if (saved) await state.loadMyTasks(fresh: true);
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final inFocus = state.focus.contains(task.id);
    final dateFmt = DateFormat('d MMM', 'ar');
    return GlassCard(
      padding: const EdgeInsets.all(16),
      radius: 24,
      color: _statusColor.withValues(alpha: 0.04),
      border: Border(
        top: const BorderSide(color: AppColors.stroke),
        bottom: const BorderSide(color: AppColors.stroke),
        left: const BorderSide(color: AppColors.stroke),
        right: BorderSide(color: _statusColor, width: 4),
      ),
      onTap: () async {
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => TaskDetailScreen(taskId: task.id)),
        );
        if (context.mounted) {
          await context.read<AppState>().loadMyTasks(fresh: true);
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(_statusIcon, size: 19, color: _statusColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.h3.copyWith(fontSize: 15.5, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [
                        if (showProject && task.projectName != null) task.projectName!,
                        if (task.listTitle != null) task.listTitle!,
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => state.toggleFocus(task.id),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: inFocus ? AppColors.cyan.withValues(alpha: 0.12) : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: inFocus ? AppColors.cyan.withValues(alpha: 0.45) : AppColors.stroke,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        inFocus ? Icons.bolt_rounded : Icons.bolt_outlined,
                        size: 14,
                        color: inFocus ? AppColors.cyan : AppColors.textFaint,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'النهاردة',
                        style: AppText.caption.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: inFocus ? AppColors.cyan : AppColors.textFaint,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: 'خيارات',
                visualDensity: VisualDensity.compact,
                onPressed: () => _openMenu(context, state),
                icon: const Icon(Icons.more_vert_rounded, size: 18, color: AppColors.textFaint),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              StatusChip(
                label: task.status.shortLabel,
                color: _statusColor,
                icon: _statusIcon,
                compact: true,
              ),
              const SizedBox(width: 8),
              if (task.dueDate != null)
                StatusChip(
                  label: dateFmt.format(task.dueDate!),
                  color: AppColors.blue,
                  icon: Icons.event_rounded,
                  compact: true,
                ),
              const Spacer(),
              if (task.assigneeName != null && task.assigneeName!.isNotEmpty)
                Row(
                  children: [
                    UserAvatar(name: task.assigneeName!, size: 24),
                    const SizedBox(width: 6),
                    Text(task.assigneeName!.split(' ').first, style: AppText.caption),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
