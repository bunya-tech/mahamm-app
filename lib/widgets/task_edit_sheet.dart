import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/api.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'common.dart';

/// شيت تعديل التاسك: العنوان، الوصف، المسند له، والحالة.
/// بيرجع true لو المستخدم حفظ فعلاً.
Future<bool> showTaskEditSheet(BuildContext context, TaskItem task) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _TaskEditSheet(task: task),
  );
  return ok ?? false;
}

class _TaskEditSheet extends StatefulWidget {
  final TaskItem task;
  const _TaskEditSheet({required this.task});

  @override
  State<_TaskEditSheet> createState() => _TaskEditSheetState();
}

class _TaskEditSheetState extends State<_TaskEditSheet> {
  late final TextEditingController _title = TextEditingController(text: widget.task.title);
  late final TextEditingController _desc = TextEditingController(text: widget.task.description);
  late TaskStatus _status = widget.task.status;
  late TaskPriority _priority = widget.task.priority;
  late String? _assignee = widget.task.assigneeId;
  bool _saving = false;
  String? _err;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    super.dispose();
  }

  Color _prioColor(TaskPriority p) => switch (p) {
        TaskPriority.urgent => AppColors.rose,
        TaskPriority.high => AppColors.amber,
        TaskPriority.low => AppColors.textFaint,
        TaskPriority.medium => AppColors.cyan,
      };

  Future<void> _save() async {
    final t = _title.text.trim();
    if (t.isEmpty) {
      setState(() => _err = 'العنوان مطلوب.');
      return;
    }
    setState(() {
      _saving = true;
      _err = null;
    });
    try {
      await Api.updateTask(widget.task.id, {
        'title': t,
        'description': _desc.text.trim(),
        'status': _status.code,
        'priority': _priority.code,
        'assignee_id': _assignee,
      });
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _err = 'مقدرتش أحفظ التعديل. جرب تاني.';
      });
    }
  }

  InputDecoration _dec(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: AppText.caption,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.stroke),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.violet, width: 1.6),
        ),
      );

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
              Text('تعديل التاسك', style: AppText.h3),
              const SizedBox(height: 14),
              TextField(
                controller: _title,
                style: AppText.body,
                textInputAction: TextInputAction.next,
                decoration: _dec('العنوان'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _desc,
                style: AppText.body,
                maxLines: 3,
                minLines: 2,
                decoration: _dec('الوصف'),
              ),
              const SizedBox(height: 16),
              Text('الحالة', style: AppText.label),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in TaskStatus.values)
                    GestureDetector(
                      onTap: () => setState(() => _status = s),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: _status == s
                              ? TaskStatusStyle.color(s).withValues(alpha: 0.16)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(
                            color: _status == s
                                ? TaskStatusStyle.color(s)
                                : AppColors.stroke,
                            width: _status == s ? 1.6 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(TaskStatusStyle.icon(s), size: 14, color: TaskStatusStyle.color(s)),
                            const SizedBox(width: 6),
                            Text(
                              s.label,
                              style: AppText.label.copyWith(
                                color: _status == s ? AppColors.text : AppColors.textDim,
                                fontWeight: _status == s ? FontWeight.w800 : FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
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
                          color: _priority == pr ? _prioColor(pr).withValues(alpha: 0.14) : Colors.white,
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(
                            color: _priority == pr ? _prioColor(pr) : AppColors.stroke,
                            width: _priority == pr ? 1.6 : 1,
                          ),
                        ),
                        child: Text(
                          pr.label,
                          style: AppText.label.copyWith(
                            color: _priority == pr ? _prioColor(pr) : AppColors.textDim,
                            fontWeight: _priority == pr ? FontWeight.w800 : FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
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
                        value: null,
                        child: Text('مش مسند', style: AppText.bodyDim),
                      ),
                      for (final u in users)
                        DropdownMenuItem<String?>(
                          value: u.id,
                          child: Text(u.fullName, style: AppText.body, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (v) => setState(() => _assignee = v),
                  ),
                ),
              ),
              if (_err != null) ...[
                const SizedBox(height: 12),
                Text(_err!, style: AppText.caption.copyWith(color: AppColors.rose)),
              ],
              const SizedBox(height: 18),
              PillButton(label: 'حفظ التعديل', icon: Icons.check_rounded, loading: _saving, onTap: _saving ? null : _save),
            ],
          ),
        ),
      ),
    );
  }
}
