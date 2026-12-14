import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/api.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/premium_task_card.dart';
import 'task_detail_screen.dart';

/// «قائمتي»: قائمة شخصية خاصة بكل مستخدم، محدش تاني بيشوفها (محكومة بالـRLS).
class PersonalScreen extends StatefulWidget {
  const PersonalScreen({super.key});

  @override
  State<PersonalScreen> createState() => _PersonalScreenState();
}

class _PersonalScreenState extends State<PersonalScreen> {
  String? _listId;
  List<TaskItem> _tasks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final id = await Api.ensurePersonalList();
      final tasks = await Api.tasksForList(id, fresh: true);
      if (!mounted) return;
      setState(() {
        _listId = id;
        _tasks = tasks;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _add() async {
    if (_listId == null) return;
    final title = TextEditingController();
    var priority = TaskPriority.medium;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(ctx).viewInsets.bottom + 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: SheetHandle()),
              const Text('تاسك في قائمتي', style: AppText.h2),
              const SizedBox(height: 12),
              TextField(
                controller: title,
                autofocus: true,
                style: AppText.body,
                decoration: const InputDecoration(hintText: 'اكتب التاسك'),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final p in TaskPriority.values)
                    ChoiceChip(
                      label: Text(p.label, style: AppText.caption.copyWith(fontSize: 12)),
                      selected: priority == p,
                      selectedColor: AppColors.violet.withValues(alpha: 0.14),
                      onSelected: (_) => setSheet(() => priority = p),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              PillButton(
                label: 'احفظ',
                onTap: () async {
                  final t = title.text.trim();
                  if (t.isEmpty) return;
                  await Api.createTask(
                    listId: _listId!,
                    projectId: null,
                    title: t,
                    priority: priority,
                  );
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                },
              ),
            ],
          ),
        ),
      ),
    );
    if (saved == true) await _load();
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
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('قائمتي', style: AppText.h2),
                          Text('خاصة بيك لوحدك — محدش بيشوفها', style: AppText.caption),
                        ],
                      ),
                    ),
                    IconPill(icon: Icons.add_rounded, tooltip: 'تاسك جديد', onTap: _add),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const LoadingView()
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(18, 14, 18, 40),
                        children: [
                          if (_tasks.isEmpty)
                            const EmptyState(
                              icon: Icons.checklist_rounded,
                              title: 'قائمتك فاضية',
                              subtitle: 'ضيف أي حاجة عايز تعملها لنفسك — مش هتظهر لحد تاني.',
                            )
                          else
                            ..._tasks.map((t) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: PremiumTaskCard(
                                    task: t,
                                    onTap: () async {
                                      await Navigator.of(context).push(MaterialPageRoute(
                                          builder: (_) => TaskDetailScreen(taskId: t.id)));
                                      await _load();
                                    },
                                  ),
                                )),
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
