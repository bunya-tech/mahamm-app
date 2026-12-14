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

/// إجراءات سريعة على كارت التاسك من غير ما التاسك يتفتح:
/// تسجيل ملاحظة صوتية، رفع صورة، وتغيير الحالة.
class TaskQuickActions extends StatefulWidget {
  final TaskItem task;
  final VoidCallback onChanged;

  const TaskQuickActions({super.key, required this.task, required this.onChanged});

  @override
  State<TaskQuickActions> createState() => _TaskQuickActionsState();
}

class _TaskQuickActionsState extends State<TaskQuickActions> {
  final AudioRecorder _recorder = AudioRecorder();
  bool _recording = false;
  bool _busy = false;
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
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(dismissDirection: DismissDirection.horizontal, content: Text(text), duration: const Duration(seconds: 3)));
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
        _toast('اتسجلت ملاحظة صوتية في التاسك');
        widget.onChanged();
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
    await _recorder.start(const RecordConfig(), path: 'note_${DateTime.now().millisecondsSinceEpoch}.m4a');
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

  Future<void> _pickImage() async {
    if (_busy) return;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: const Color(0xFFFFFFFF),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(color: AppColors.stroke, borderRadius: BorderRadius.circular(4)),
              ),
              const SizedBox(height: 16),
              _sourceTile(ctx, Icons.photo_camera_rounded, 'كاميرا', ImageSource.camera),
              const SizedBox(height: 8),
              _sourceTile(ctx, Icons.photo_library_rounded, 'من المعرض', ImageSource.gallery),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;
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
      _toast('اترفعت صورة على التاسك');
      widget.onChanged();
    } catch (_) {
      _toast('مقدرتش أرفع الصورة.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _sourceTile(BuildContext ctx, IconData icon, String label, ImageSource source) {
    return GestureDetector(
      onTap: () => Navigator.of(ctx).pop(source),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.035),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.stroke),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.cyan, size: 20),
            const SizedBox(width: 12),
            Text(label, style: AppText.body.copyWith(fontSize: 14)),
          ],
        ),
      ),
    );
  }

  Future<void> _setStatus(TaskStatus status) async {
    if (_busy || status == widget.task.status) return;
    setState(() => _busy = true);
    try {
      await Api.setStatus(widget.task.id, status);
      widget.onChanged();
    } catch (_) {
      _toast('مقدرتش أغير الحالة.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Color get _statusColor => switch (widget.task.status) {
        TaskStatus.todo => AppColors.amber,
        TaskStatus.inProgress => AppColors.cyan,
        TaskStatus.done => AppColors.mint,
        TaskStatus.issue => AppColors.rose,
      };

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_recording) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.rose.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('$_seconds ث', style: AppText.caption.copyWith(color: AppColors.rose, fontSize: 10.5)),
          ),
          const SizedBox(width: 4),
        ],
        _RoundAction(
          icon: _recording ? Icons.stop_circle_rounded : Icons.mic_none_rounded,
          color: _recording ? AppColors.rose : AppColors.cyan,
          tooltip: _recording ? 'إيقاف التسجيل' : 'ملاحظة صوتية',
          onTap: _toggleRecord,
        ),
        const SizedBox(width: 6),
        _RoundAction(
          icon: Icons.add_photo_alternate_outlined,
          color: AppColors.violet,
          tooltip: 'صورة',
          onTap: _pickImage,
        ),
        const SizedBox(width: 6),
        PopupMenuButton<TaskStatus>(
          tooltip: 'تغيير الحالة',
          color: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          offset: const Offset(0, 34),
          onSelected: _setStatus,
          itemBuilder: (ctx) => TaskStatus.values
              .map((s) => PopupMenuItem<TaskStatus>(
                    value: s,
                    child: Row(
                      children: [
                        Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: switch (s) {
                              TaskStatus.todo => AppColors.amber,
                              TaskStatus.inProgress => AppColors.cyan,
                              TaskStatus.done => AppColors.mint,
                              TaskStatus.issue => AppColors.rose,
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(s.shortLabel, style: AppText.body.copyWith(fontSize: 13)),
                      ],
                    ),
                  ))
              .toList(),
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _statusColor.withValues(alpha: 0.14),
              shape: BoxShape.circle,
              border: Border.all(color: _statusColor.withValues(alpha: 0.45)),
            ),
            child: _busy
                ? Padding(
                    padding: const EdgeInsets.all(9),
                    child: CircularProgressIndicator(strokeWidth: 2, color: _statusColor),
                  )
                : Icon(Icons.swap_horiz_rounded, size: 18, color: _statusColor),
          ),
        ),
      ],
    );
  }
}

class _RoundAction extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;

  const _RoundAction({required this.icon, required this.color, required this.tooltip, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            shape: BoxShape.circle,
            border: Border.all(color: color.withValues(alpha: 0.35)),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }
}
