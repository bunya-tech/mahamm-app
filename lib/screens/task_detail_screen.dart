
import 'dart:io' show File;
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:record/record.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';




import '../models/models.dart';
import '../services/api.dart';
import '../services/cache.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/delete.dart';
import '../widgets/task_edit_sheet.dart';
import 'visibility_screen.dart';

class TaskDetailScreen extends StatefulWidget {
  final String taskId;
  const TaskDetailScreen({super.key, required this.taskId});

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  TaskItem? _task;
  List<TaskNote> _notes = [];
  List<StatusLogEntry> _log = [];
  bool _loading = true;
  String? _error;
  bool _busy = false;
  final _noteController = TextEditingController();
  final AudioRecorder _recorder = AudioRecorder();
  bool _recording = false;
  DateTime? _recordStart;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _load({bool fresh = false}) async {
    final hadCache = Cache.has('task:${widget.taskId}');
    if (!fresh) {
      setState(() {
        _loading = _task == null;
        _error = null;
      });
    }
    try {
      final res = await Future.wait([
        Api.task(widget.taskId, fresh: fresh),
        Api.notes(widget.taskId, fresh: fresh),
        Api.statusLog(widget.taskId, fresh: fresh),
      ]);
      if (!mounted) return;
      setState(() {
        _task = res[0] as TaskItem;
        _notes = res[1] as List<TaskNote>;
        _log = res[2] as List<StatusLogEntry>;
        _loading = false;
      });
      if (!fresh && hadCache) _load(fresh: true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'مش قادر أفتح التاسك دي.';
        _loading = false;
      });
    }
  }

  Future<void> _setStatus(TaskStatus s) async {
    if (_busy || _task == null) return;
    setState(() => _busy = true);
    try {
      await Api.setStatus(_task!.id, s);
      await _load();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addTextNote() async {
    final text = _noteController.text.trim();
    if (text.isEmpty) return;
    setState(() => _busy = true);
    try {
      await Api.addTextNote(_task!.id, text);
      _noteController.clear();
      await _load();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleRecord() async {
    if (_recording) {
      final path = await _recorder.stop();
      final seconds = _recordStart == null ? null : DateTime.now().difference(_recordStart!).inSeconds;
      setState(() => _recording = false);
      if (path == null) return;
      setState(() => _busy = true);
      try {
        Uint8List bytes;
        if (kIsWeb) {
          bytes = (await http.get(Uri.parse(path))).bodyBytes;
        } else {
          bytes = await File(path).readAsBytes();
        }
        await Api.addMediaNote(taskId: _task!.id, kind: NoteKind.audio, bytes: bytes, extension: 'm4a', durationSeconds: seconds);
        await _load();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(duration: Duration(seconds: 3), dismissDirection: DismissDirection.horizontal, content: Text('مقدرتش أرفع التسجيل.')));
        }
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      return;
    }
    if (!await _recorder.hasPermission()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(duration: Duration(seconds: 3), dismissDirection: DismissDirection.horizontal, content: Text('التطبيق محتاج إذن المايك.')));
      }
      return;
    }
    await _recorder.start(const RecordConfig(), path: 'note_${DateTime.now().millisecondsSinceEpoch}.m4a');
    setState(() {
      _recording = true;
      _recordStart = DateTime.now();
    });
  }

  Future<void> _addImage() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 72, maxWidth: 1600);
    if (file == null) return;
    setState(() => _busy = true);
    try {
      final bytes = await file.readAsBytes();
      await Api.addMediaNote(
        taskId: _task!.id,
        kind: NoteKind.image,
        bytes: bytes,
        extension: 'jpg',
        body: file.name,
      );
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(duration: Duration(seconds: 3), dismissDirection: DismissDirection.horizontal, content: Text('مقدرتش أرفع الصورة.')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GradientBackground(
        child: SafeArea(
          child: _loading
              ? const LoadingView()
              : _error != null
                  ? ErrorView(message: _error!, onRetry: _load)
                  : _body(state),
        ),
      ),
    );
  }

  Widget _body(AppState state) {
    final t = _task!;
    final df = DateFormat('d MMMM yyyy', 'ar');
    final tf = DateFormat('d MMM - h:mm a', 'ar');
    return Column(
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
                    Text(t.projectName ?? '', style: AppText.caption),
                    Text(t.listTitle ?? '', style: AppText.caption),
                  ],
                ),
              ),
              if (state.canEdit)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 6),
                  child: IconPill(
                    icon: Icons.edit_outlined,
                    tooltip: 'تعديل التاسك',
                    onTap: () async {
                      final saved = await showTaskEditSheet(context, t);
                      if (saved) await _load();
                    },
                  ),
                ),
              if (state.canEdit)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 6),
                  child: IconPill(
                    icon: Icons.delete_outline_rounded,
                    tooltip: 'حذف التاسك',
                    onTap: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final ok = await confirmDelete(
                        context,
                        title: 'حذف «${t.title}»؟',
                        message: 'التاسك هتتشال من الليست ومن قائمة مهامك، وملاحظاتها كمان. تقدر ترجعها من زرار «تراجع» لمدة ٥ ثواني.',
                      );
                      if (!ok) return;
                      try {
                        await Api.deleteTask(t.id);
                      } catch (_) {
                        messenger.showSnackBar(const SnackBar(duration: Duration(seconds: 3), dismissDirection: DismissDirection.horizontal, content: Text('مقدرتش أحذف التاسك. جرب تاني.')));
                        return;
                      }
                      if (!mounted) return;
                      Navigator.of(context).pop();
                      messenger
                        ..hideCurrentSnackBar()
                        ..showSnackBar(SnackBar(dismissDirection: DismissDirection.horizontal, 
                          content: Text('اتمسح «${t.title}»', style: AppText.body, maxLines: 2, overflow: TextOverflow.ellipsis),
                          duration: const Duration(seconds: 3),
                          behavior: SnackBarBehavior.floating,
                          margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                          backgroundColor: const Color(0xFFFFFFFF),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                            side: const BorderSide(color: AppColors.stroke),
                          ),
                          action: SnackBarAction(
                            label: 'تراجع',
                            textColor: AppColors.cyan,
                            onPressed: () => Api.restoreTask(t.id),
                          ),
                        ));
                    },
                  ),
                ),
              if (state.canManage)
                IconPill(
                  icon: Icons.visibility_outlined,
                  tooltip: 'مين يشوف التاسك',
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => VisibilityScreen(targetId: t.id, title: t.title, isList: false),
                  )),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 120),
            children: [
              GlassCard(
                radius: 28,
                padding: const EdgeInsets.all(20),
                gradient: const LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(t.title, style: AppText.h2)),
                        if (t.isPrivate)
                          const Icon(Icons.lock_outline_rounded, size: 16, color: AppColors.textFaint),
                      ],
                    ),
                    if (t.description.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(t.description, style: AppText.bodyDim),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        UserAvatar(name: t.assigneeName ?? '؟', size: 32),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('مسند لـ', style: AppText.caption),
                            Text(t.assigneeName ?? 'مش مسند', style: AppText.body.copyWith(fontSize: 13.5)),
                          ],
                        ),
                        const Spacer(),
                        if (t.dueDate != null)
                          StatusChip(
                            label: df.format(t.dueDate!),
                            color: AppColors.blue,
                            icon: Icons.event_rounded,
                            compact: true,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const SectionTitle(title: 'الحالة'),
              Row(
                children: TaskStatus.values.map((s) {
                  final selected = t.status == s;
                  final color = switch (s) {
                    TaskStatus.todo => AppColors.amber,
                    TaskStatus.inProgress => AppColors.cyan,
                    TaskStatus.done => AppColors.mint,
                    TaskStatus.issue => AppColors.rose,
                  };
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: GestureDetector(
                        onTap: state.canEdit ? () => _setStatus(s) : null,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
                          decoration: BoxDecoration(
                            color: selected ? color.withValues(alpha: 0.18) : Colors.black.withValues(alpha: 0.035),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                                color: selected ? color.withValues(alpha: 0.6) : AppColors.stroke),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                switch (s) {
                                  TaskStatus.todo => Icons.schedule_rounded,
                                  TaskStatus.inProgress => Icons.play_circle_outline_rounded,
                                  TaskStatus.done => Icons.check_circle_rounded,
                                  TaskStatus.issue => Icons.report_problem_rounded,
                                },
                                size: 19,
                                color: selected ? color : AppColors.textFaint,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                s.shortLabel,
                                textAlign: TextAlign.center,
                                style: AppText.caption.copyWith(
                                    color: selected ? color : AppColors.textFaint, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 22),
              SectionTitle(title: 'ملاحظات', trailing: CountPill(count: _notes.length, label: 'ملاحظة')),
              GlassCard(
                radius: 22,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  children: [
                    IconPill(icon: Icons.image_outlined, size: 38, tooltip: 'صورة', onTap: _addImage),
                    const SizedBox(width: 6),
                    IconPill(
                      icon: _recording ? Icons.stop_circle_rounded : Icons.mic_none_rounded,
                      size: 38,
                      tooltip: _recording ? 'إيقاف التسجيل' : 'ملاحظة صوتية',
                      onTap: _toggleRecord,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _noteController,
                        style: AppText.body.copyWith(fontSize: 13.5),
                        decoration: const InputDecoration(
                          hintText: 'اكتب ملاحظة…',
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(vertical: 12),
                        ),
                        onSubmitted: (_) => _addTextNote(),
                      ),
                    ),
                    IconPill(icon: Icons.send_rounded, size: 38, tooltip: 'إرسال', onTap: _addTextNote),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (_notes.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text('مفيش ملاحظات على التاسك دي لسه.', style: AppText.caption, textAlign: TextAlign.center),
                )
              else
                ..._notes.map((n) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _NoteTile(note: n, timeText: tf.format(n.createdAt)),
                    )),
              const SizedBox(height: 22),
              const SectionTitle(title: 'سجل الحالة'),
              ..._log.map((e) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.cyan),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${e.from == null ? 'إنشاء' : e.from!.shortLabel} ← ${e.to.shortLabel}'
                            '${e.changerName != null ? ' · ${e.changerName}' : ''}',
                            style: AppText.bodyDim.copyWith(fontSize: 12.5),
                          ),
                        ),
                        Text(tf.format(e.createdAt), style: AppText.caption.copyWith(fontSize: 10.5)),
                      ],
                    ),
                  )),
            ],
          ),
        ),
      ],
    );
  }
}

class _NoteTile extends StatelessWidget {
  final TaskNote note;
  final String timeText;
  const _NoteTile({required this.note, required this.timeText});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 20,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              UserAvatar(name: note.authorName ?? '؟', size: 26),
              const SizedBox(width: 8),
              Text(note.authorName ?? '', style: AppText.caption.copyWith(color: AppColors.textDim)),
              const Spacer(),
              Text(timeText, style: AppText.caption.copyWith(fontSize: 10.5)),
            ],
          ),
          const SizedBox(height: 10),
          if (note.kind == NoteKind.text)
            Text(note.body, style: AppText.body.copyWith(fontSize: 13.5))
          else if (note.kind == NoteKind.image)
            _RemoteImage(path: note.mediaPath)
          else
            _AudioNote(note: note),
          if (note.kind != NoteKind.text && note.body.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(note.body, style: AppText.bodyDim.copyWith(fontSize: 12.5)),
          ],
        ],
      ),
    );
  }
}

class _RemoteImage extends StatelessWidget {
  final String? path;
  const _RemoteImage({required this.path});

  Widget _broken() => Container(
        height: 120,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.035),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Center(
          child: Icon(Icons.broken_image_outlined, color: AppColors.textFaint, size: 28),
        ),
      );
  @override
  Widget build(BuildContext context) {
    if (path == null) return const SizedBox.shrink();
    return FutureBuilder<String>(
      future: Api.signedMediaUrl(path!),
      builder: (context, snap) {
        if (snap.hasData) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.network(snap.data!, height: 190, width: double.infinity, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _broken()),
          );
        }
        if (snap.hasError) return _broken();
        return Container(
          height: 140,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.035),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Center(child: LoadingView()),
        );
      },
    );
  }
}

class _AudioNote extends StatefulWidget {
  final TaskNote note;
  const _AudioNote({required this.note});
  @override
  State<_AudioNote> createState() => _AudioNoteState();
}

class _AudioNoteState extends State<_AudioNote> {
  final _player = AudioPlayer();
  bool _loading = false;

  Future<void> _play() async {
    if (_player.playing) {
      await _player.pause();
      setState(() {});
      return;
    }
    setState(() => _loading = true);
    try {
      if (_player.duration == null && widget.note.mediaPath != null) {
        final url = await Api.signedMediaUrl(widget.note.mediaPath!);
        await _player.setUrl(url);
      }
      _player.play();
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final note = widget.note;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.violet.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.violet.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.graphic_eq_rounded, color: AppColors.cyan, size: 20),
          const SizedBox(width: 10),
          Text(
            note.durationSeconds != null ? 'ملاحظة صوتية · ${note.durationSeconds}ث' : 'ملاحظة صوتية',
            style: AppText.body.copyWith(fontSize: 13),
          ),
          const Spacer(),
          _loading
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.cyan))
              : GestureDetector(
                  onTap: _play,
                  child: Icon(
                    _player.playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded,
                    color: AppColors.cyan,
                    size: 28,
                  ),
                ),
        ],
      ),
    );
  }
}
