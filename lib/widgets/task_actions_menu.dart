import 'dart:async';
import 'dart:io' show File;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';

import '../models/models.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';
import 'common.dart';
import 'delete.dart';
import 'task_edit_sheet.dart';

/// زر ⋮ على كارت التاسك: كل الإجراءات السريعة (حالة، ملاحظة صوتية، صورة،
/// تعديل، حذف) جوه قائمة واحدة، بدل صف أيقونات على الكارت نفسه.
class TaskCardMenu extends StatelessWidget {
  final TaskItem task;
  final VoidCallback onChanged;
  final bool canEdit;
  const TaskCardMenu({
    super.key,
    required this.task,
    required this.onChanged,
    this.canEdit = true,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'خيارات',
      visualDensity: VisualDensity.compact,
      onPressed: () => showTaskActionsSheet(
        context,
        task: task,
        onChanged: onChanged,
        canEdit: canEdit,
      ),
      icon: const Icon(Icons.more_vert_rounded, size: 18, color: AppColors.textFaint),
    );
  }
}

Future<void> showTaskActionsSheet(
  BuildContext context, {
  required TaskItem task,
  required VoidCallback onChanged,
  bool canEdit = true,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (_) => _TaskActionsSheet(task: task, onChanged: onChanged, canEdit: canEdit),
  );
}

class _TaskActionsSheet extends StatefulWidget {
  final TaskItem task;
  final VoidCallback onChanged;
  final bool canEdit;
  const _TaskActionsSheet({
    required this.task,
    required this.onChanged,
    required this.canEdit,
  });

  @override
  State<_TaskActionsSheet> createState() => _TaskActionsSheetState();
}

class _TaskActionsSheetState extends State<_TaskActionsSheet> {
  final AudioRecorder _recorder = AudioRecorder();
  bool _recording = false;
  bool _busy = false;
  bool _imagePickerOpen = false;
  DateTime? _start;
  Timer? _ticker;
  int _seconds = 0;

  @override
  void dispose() {
    _ticker?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(dismissDirection: DismissDirection.horizontal, content: Text(text), duration: const Duration(seconds: 3)),
    );
  }

  Future<void> _toggleRecord() async {
    if (_busy) return;
    if (_recording) {
      _ticker?.cancel();
      final path = await _recorder.stop();
      final seconds = _start == null ? null : DateTime.now().difference(_start!).inSeconds;
      if (mounted) {
        setState(() {
          _recording = false;
          _start = null;
        });
      }
      if (path == null) return;
      if (mounted) setState(() => _busy = true);
      try {
        final bytes = kIsWeb
            ? (await http.get(Uri.parse(path))).bodyBytes
            : await File(path).readAsBytes();
        await Api.addMediaNote(
          taskId: widget.task.id,
          kind: NoteKind.audio,
          bytes: bytes,
          extension: 'm4a',
          durationSeconds: seconds,
        );
        widget.onChanged();
        if (mounted) Navigator.of(context).pop();
        _toast('اتسجلت ملاحظة صوتية في التاسك');
      } catch (_) {
        _toast('مقدرتش أرفع التسجيل.');
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      return;
    }
    if (!await _recorder.hasPermission()) {
      _toast('التطبيق محتاج إذن المايك.');
      return;
    }
    await _recorder.start(const RecordConfig(),
        path: 'note_${DateTime.now().millisecondsSinceEpoch}.m4a');
    if (!mounted) return;
    setState(() {
      _recording = true;
      _seconds = 0;
      _start = DateTime.now();
    });
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _seconds = DateTime.now().difference(_start ?? DateTime.now()).inSeconds);
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_busy) return;
    final file = await ImagePicker().pickImage(source: source, imageQuality: 72, maxWidth: 1600);
    if (file == null) return;
    if (mounted) setState(() => _busy = true);
    try {
      final bytes = await file.readAsBytes();
      await Api.addMediaNote(
        taskId: widget.task.id,
        kind: NoteKind.image,
        bytes: bytes,
        extension: 'jpg',
        body: file.name,
      );
      widget.onChanged();
      if (mounted) Navigator.of(context).pop();
      _toast('اترفعت صورة على التاسك');
    } catch (_) {
      _toast('مقدرتش أرفع الصورة.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setStatus(TaskStatus status) async {
    if (_busy || status == widget.task.status) return;
    setState(() => _busy = true);
    try {
      await Api.setStatus(widget.task.id, status);
      widget.onChanged();
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      _toast('مقدرتش أغير الحالة.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit() async {
    Navigator.of(context).pop();
    final saved = await showTaskEditSheet(context, widget.task);
    if (saved) widget.onChanged();
  }

  Future<void> _delete() async {
    final ok = await confirmDelete(
      context,
      title: 'حذف «${widget.task.title}»؟',
      message: 'التاسك هتتشال من الليست ومن قائمة مهامك، وملاحظاتها كمان. تقدر ترجعها من زرار «تراجع» لمدة ٥ ثواني.',
    );
    if (!ok) return;
    Navigator.of(context).pop();
    try {
      await Api.deleteTask(widget.task.id);
      widget.onChanged();
      showDeletedSnack(context, label: widget.task.title, onUndo: () async {
        await Api.restoreTask(widget.task.id);
        widget.onChanged();
      });
    } catch (_) {
      _toast('مقدرتش أحذف التاسك.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.stroke,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              widget.task.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.h3.copyWith(fontSize: 15.5, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: TaskStatus.values.map((s) {
                final active = s == widget.task.status;
                final color = TaskStatusStyle.color(s);
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _setStatus(s),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: active ? color.withValues(alpha: 0.12) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: active ? color.withValues(alpha: 0.55) : AppColors.stroke,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(TaskStatusStyle.icon(s), size: 14,
                            color: active ? color : AppColors.textFaint),
                        const SizedBox(width: 5),
                        Text(
                          s.shortLabel,
                          style: AppText.caption.copyWith(
                            fontSize: 12,
                            fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                            color: active ? color : AppColors.textDim,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Container(height: 0.6, color: const Color(0xFFF1F3F5)),
            const SizedBox(height: 4),
            _tile(
              icon: _recording ? Icons.stop_circle_rounded : Icons.mic_none_rounded,
              label: _recording ? 'إيقاف التسجيل · $_seconds ث' : 'ملاحظة صوتية',
              danger: _recording,
              onTap: _toggleRecord,
            ),
            if (_imagePickerOpen) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: _miniButton(
                        icon: Icons.photo_camera_rounded,
                        label: 'كاميرا',
                        onTap: () => _pickImage(ImageSource.camera),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _miniButton(
                        icon: Icons.photo_library_rounded,
                        label: 'من المعرض',
                        onTap: () => _pickImage(ImageSource.gallery),
                      ),
                    ),
                  ],
                ),
              ),
            ] else
              _tile(
                icon: Icons.add_photo_alternate_outlined,
                label: 'إضافة صورة',
                onTap: () => setState(() => _imagePickerOpen = true),
              ),
            if (widget.canEdit)
              _tile(icon: Icons.edit_outlined, label: 'تعديل التاسك', onTap: _edit),
            if (widget.canEdit)
              _tile(
                icon: Icons.delete_outline_rounded,
                label: 'حذف',
                danger: true,
                onTap: _delete,
              ),
            if (_busy)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: LinearProgressIndicator(minHeight: 2, color: AppColors.violet),
              ),
          ],
        ),
      ),
    );
  }

  Widget _tile({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool danger = false,
  }) {
    final color = danger ? AppColors.rose : AppColors.text;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
        child: Row(
          children: [
            Icon(icon, size: 19, color: danger ? AppColors.rose : AppColors.violet),
            const SizedBox(width: 12),
            Text(
              label,
              style: AppText.body.copyWith(fontSize: 14, fontWeight: FontWeight.w600, color: color),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.stroke),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: AppColors.cyan),
            const SizedBox(width: 8),
            Text(label, style: AppText.caption.copyWith(fontSize: 12.5, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
