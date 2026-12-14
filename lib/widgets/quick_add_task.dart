import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../screens/voice_task_screen.dart';
import '../services/api.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'common.dart';

/// مدخل واحد لإضافة تاسك من أي مكان: العنوان بس مطلوب،
/// والباقي (الليستة، المسند له، الأهمية) اختياري ومطوي تحت «تفاصيل إضافية».
Future<bool> showQuickAddTask(
  BuildContext context, {
  String? listId,
  String? listName,
  String? projectId,
}) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => _QuickAddTask(listId: listId, listName: listName, projectId: projectId),
  );
  return ok ?? false;
}

class _QuickAddTask extends StatefulWidget {
  final String? listId;
  final String? listName;
  final String? projectId;
  const _QuickAddTask({this.listId, this.listName, this.projectId});

  @override
  State<_QuickAddTask> createState() => _QuickAddTaskState();
}

class _QuickAddTaskState extends State<_QuickAddTask> {
  final _title = TextEditingController();
  final _focus = FocusNode();
  String? _listId;
  String? _listName;
  String? _projectId;
  String? _assignee;
  DateTime? _due;
  TaskPriority _priority = TaskPriority.medium;
  bool _advanced = false;
  bool _saving = false;
  String? _err;

  @override
  void initState() {
    super.initState();
    _listId = widget.listId;
    _listName = widget.listName;
    _projectId = widget.projectId;
    if (_listId == null) _loadDefaultList();
  }

  Future<void> _loadDefaultList() async {
    try {
      final id = await Api.ensurePersonalList();
      if (!mounted) return;
      setState(() {
        _listId = id;
        _listName = 'قائمتي';
        _projectId = null;
      });
    } catch (_) {
      // لو فشل، المستخدم يقدر يختار ليستة بنفسه
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final t = _title.text.trim();
    if (t.isEmpty) {
      setState(() => _err = 'اكتب عنوان التاسك.');
      return;
    }
    if (_listId == null) {
      setState(() => _err = 'اختار الليستة اللي التاسك هتتحفظ فيها.');
      return;
    }
    setState(() {
      _saving = true;
      _err = null;
    });
    try {
      await Api.createTask(
        listId: _listId!,
        projectId: _projectId,
        title: t,
        priority: _priority,
        assigneeId: _assignee,
        dueDate: _due,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _err = 'مقدرتش أحفظ التاسك. جرب تاني.';
      });
    }
  }

  Future<void> _pickList() async {
    final picked = await showModalBottomSheet<_ListPick>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (_) => const _ListPicker(),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _listId = picked.id;
      _listName = picked.name;
      _projectId = picked.projectId;
    });
  }

  Future<void> _voice() async {
    Navigator.pop(context);
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VoiceTaskScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final users = context.watch<AppState>().users;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: SheetHandle()),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text('تاسك جديدة', style: AppText.h2),
                  const Spacer(),
                  IconPill(icon: Icons.mic_rounded, tooltip: 'بالصوت', onTap: _voice),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _title,
                focusNode: _focus,
                autofocus: true,
                textInputAction: TextInputAction.done,
                style: AppText.body,
                onSubmitted: (_) => _save(),
                decoration: const InputDecoration(hintText: 'اكتب عنوان التاسك'),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _pickList,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.stroke),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.folder_outlined, size: 18, color: AppColors.textDim),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(_listName ?? 'اختار الليستة',
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.body),
                      ),
                      const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textDim),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () => setState(() => _advanced = !_advanced),
                  icon: Icon(_advanced ? Icons.expand_less_rounded : Icons.tune_rounded,
                      size: 18, color: AppColors.textDim),
                  label: Text('تفاصيل إضافية', style: AppText.label.copyWith(color: AppColors.textDim)),
                ),
              ),
              if (_advanced) ...[
                const SizedBox(height: 4),
                Text('مسند لـ', style: AppText.label),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.stroke),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String?>(
                      value: _assignee,
                      isExpanded: true,
                      icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textDim),
                      style: AppText.body,
                      items: [
                        DropdownMenuItem<String?>(
                            value: null, child: Text('مش مسند', style: AppText.bodyDim)),
                        for (final u in users)
                          DropdownMenuItem<String?>(
                              value: u.id,
                              child: Text(u.fullName, style: AppText.body, overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (v) => setState(() => _assignee = v),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text('الأهمية', style: AppText.label),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final pr in TaskPriority.values)
                      GestureDetector(
                        onTap: () => setState(() => _priority = pr),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: _priority == pr ? AppColors.violet.withValues(alpha: 0.12) : Colors.white,
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(
                              color: _priority == pr ? AppColors.violet : AppColors.stroke,
                              width: _priority == pr ? 1.6 : 1,
                            ),
                          ),
                          child: Text(
                            pr.label,
                            style: AppText.label.copyWith(
                              color: _priority == pr ? AppColors.violet : AppColors.textDim,
                              fontWeight: _priority == pr ? FontWeight.w800 : FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text('تاريخ التسليم', style: AppText.label),
                const SizedBox(height: 8),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _due ?? DateTime.now(),
                      firstDate: DateTime.now().subtract(const Duration(days: 1)),
                      lastDate: DateTime.now().add(const Duration(days: 730)),
                    );
                    if (d != null) setState(() => _due = d);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.stroke),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.event_outlined, size: 18, color: AppColors.textDim),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _due == null ? 'من غير تاريخ' : '${_due!.year}-${_due!.month.toString().padLeft(2, '0')}-${_due!.day.toString().padLeft(2, '0')}',
                            style: AppText.body,
                          ),
                        ),
                        if (_due != null)
                          GestureDetector(
                            onTap: () => setState(() => _due = null),
                            child: const Icon(Icons.close_rounded, size: 16, color: AppColors.textFaint),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
              if (_err != null) ...[
                const SizedBox(height: 10),
                Text(_err!, style: AppText.caption.copyWith(color: AppColors.rose)),
              ],
              const SizedBox(height: 16),
              PillButton(
                  label: 'حفظ', icon: Icons.check_rounded, loading: _saving, onTap: _saving ? null : _save),
            ],
          ),
        ),
      ),
    );
  }
}

class _ListPick {
  final String id;
  final String name;
  final String? projectId;
  const _ListPick(this.id, this.name, this.projectId);
}

class _ListPicker extends StatefulWidget {
  const _ListPicker();

  @override
  State<_ListPicker> createState() => _ListPickerState();
}

class _ListPickerState extends State<_ListPicker> {
  bool _loading = true;
  final List<MapEntry<Project, List<TaskListModel>>> _groups = [];
  String? _personalId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final projects = context.read<AppState>().projects;
    try {
      _personalId = await Api.ensurePersonalList();
    } catch (_) {}
    final groups = <MapEntry<Project, List<TaskListModel>>>[];
    for (final p in projects) {
      try {
        final ls = await Api.lists(p.id);
        if (ls.isNotEmpty) groups.add(MapEntry(p, ls));
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _groups
        ..clear()
        ..addAll(groups);
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            const SheetHandle(),
            const SizedBox(height: 12),
            Text('التاسك تتحفظ في', style: AppText.h3),
            const SizedBox(height: 8),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(28),
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
                  children: [
                    if (_personalId != null)
                      ListTile(
                        leading: const Icon(Icons.person_outline_rounded, color: AppColors.violet),
                        title: Text('قائمتي', style: AppText.body.copyWith(fontWeight: FontWeight.w700)),
                        subtitle: Text('خاصة بيك لوحدك', style: AppText.caption),
                        onTap: () => Navigator.pop(context, _ListPick(_personalId!, 'قائمتي', null)),
                      ),
                    for (final g in _groups) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 14, 4, 4),
                        child: Text(g.key.name, style: AppText.caption.copyWith(fontWeight: FontWeight.w700)),
                      ),
                      for (final l in g.value)
                        ListTile(
                          leading: const Icon(Icons.list_alt_rounded, color: AppColors.textDim),
                          title: Text(l.title, style: AppText.body, maxLines: 1, overflow: TextOverflow.ellipsis),
                          onTap: () => Navigator.pop(context, _ListPick(l.id, l.title, g.key.id)),
                        ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
