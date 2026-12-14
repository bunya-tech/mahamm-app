import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../models/models.dart';
import '../services/api.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class VoiceTaskScreen extends StatefulWidget {
  const VoiceTaskScreen({super.key});

  @override
  State<VoiceTaskScreen> createState() => _VoiceTaskScreenState();
}

class _VoiceTaskScreenState extends State<VoiceTaskScreen> {
  final _speech = stt.SpeechToText();
  final _title = TextEditingController();
  final _desc = TextEditingController();
  bool _listening = false;
  bool _speechReady = false;
  String _live = '';
  String? _note;
  String? _projectId;
  String? _listId;
  String? _assignee;
  TaskStatus _status = TaskStatus.todo;
  List<TaskListModel> _lists = [];
  List<Profile> _members = [];
  TaskPriority _priority = TaskPriority.medium;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    try {
      final ok = await _speech.initialize(
        onStatus: (s) {
          if (s == 'done' || s == 'notListening') {
            if (mounted) setState(() => _listening = false);
          }
        },
        onError: (e) {
          if (mounted) setState(() => _listening = false);
        },
      );
      if (!mounted) return;
      setState(() {
        _speechReady = ok;
        if (!ok) _note = 'التفريغ الصوتي مش متاح على الجهاز ده. اكتب التاسك في الخانات تحت.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _speechReady = false;
        _note = 'التفريغ الصوتي مش متاح هنا. اكتب التاسك في الخانات تحت.';
      });
    }
  }

  Color _prioColor(TaskPriority p) => switch (p) {
        TaskPriority.urgent => AppColors.rose,
        TaskPriority.high => AppColors.amber,
        TaskPriority.low => AppColors.textFaint,
        TaskPriority.medium => AppColors.cyan,
      };

  Future<void> _toggleListen() async {
    if (!_speechReady) return;
    if (_listening) {
      await _speech.stop();
      setState(() => _listening = false);
      return;
    }
    setState(() {
      _live = '';
      _listening = true;
      _note = null;
    });
    await _speech.listen(
      localeId: 'ar_EG',
      listenFor: const Duration(seconds: 45),
      pauseFor: const Duration(seconds: 4),
      onResult: (r) {
        setState(() => _live = r.recognizedWords);
        if (r.finalResult) _applyTranscript(r.recognizedWords);
      },
    );
  }

  void _applyTranscript(String text) {
    final clean = text.trim();
    if (clean.isEmpty) return;

    // ١) الأولوية من الكلام
    var prio = TaskPriority.medium;
    if (RegExp(r'عاجل|عاجلة|مستعجل|ضروري حالا|حالا').hasMatch(clean)) {
      prio = TaskPriority.urgent;
    } else if (RegExp(r'مهم|مهمة|أولوية عالية').hasMatch(clean)) {
      prio = TaskPriority.high;
    } else if (RegExp(r'مش مستعجل|وقت ما نقدر|بعدين').hasMatch(clean)) {
      prio = TaskPriority.low;
    }

    // ٢) المسند إليه: بنطابق اسم أي عضو في المشروع على الكلام
    String? assigneeId;
    String? matchedName;
    for (final m in _members) {
      final tokens = m.fullName.split(RegExp(r'\s+')).where((t) => t.trim().length >= 3);
      for (final t in tokens) {
        if (clean.contains(t)) {
          assigneeId = m.id;
          matchedName = m.fullName;
          break;
        }
      }
      if (assigneeId != null) break;
    }

    // ٣) لو فيه «لـ فلان» والاسم مش عضو، نقول له بصراحة
    String? note;
    if (assigneeId == null) {
      final m = RegExp(r'(?:ل|لـ|لصالح|على)\s+([\u0600-\u06FF]{3,}(?:\s+[\u0600-\u06FF]{3,})?)').firstMatch(clean);
      if (m != null) {
        note = 'الاسم «${m.group(1)!.trim()}» مش عضو في المشروع — اختر المسند إليه بنفسك.';
      }
    }

    final parts = clean.split(RegExp(r'[.،؟!\n]'));
    final first = parts.firstWhere((p) => p.trim().isNotEmpty, orElse: () => clean);
    setState(() {
      _title.text = first.trim();
      final rest = clean.substring(first.length).replaceFirst(RegExp(r'^[.،؟!\s]+'), '');
      _desc.text = rest.trim();
      _priority = prio;
      if (assigneeId != null) _assignee = assigneeId;
      if (note != null) _note = note;
      if (assigneeId != null) _note = 'اتفهم إنها مسندة لـ $matchedName — راجعها قبل الحفظ.';
    });
  }

  @override
  void dispose() {
    _speech.stop();
    _title.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _loadLists() async {
    if (_projectId == null) return;
    final lists = await Api.lists(_projectId!);
    final members = await Api.projectMembers(_projectId!);
    if (!mounted) return;
    setState(() {
      _lists = lists;
      _members = members.map((m) => m.profile).toList();
      _listId = lists.isNotEmpty ? lists.first.id : null;
    });
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty || _listId == null) {
      setState(() => _error = 'اكتب عنوان التاسك واختار الليست.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await Api.createTask(
        listId: _listId!,
        projectId: _projectId!,
        title: _title.text.trim(),
        description: _desc.text.trim(),
        status: _status,
        priority: _priority,
        assigneeId: _assignee,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'مش قادر أحفظ التاسك. جرب تاني.';
        _saving = false;
      });
    }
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
                    IconPill(icon: Icons.close_rounded, onTap: () => Navigator.of(context).pop()),
                    const SizedBox(width: 12),
                    const Expanded(child: Text('تاسك بالصوت', style: AppText.h2)),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  children: [
                    Center(
                      child: GestureDetector(
                        onTap: _toggleListen,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 260),
                          width: 148,
                          height: 148,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: _listening
                                ? const LinearGradient(colors: [AppColors.rose, AppColors.rose])
                                : AppGradients.primary,
                            boxShadow: [
                              BoxShadow(
                                color: (_listening ? AppColors.rose : AppColors.violet).withValues(alpha: 0.5),
                                blurRadius: _listening ? 46 : 26,
                                spreadRadius: _listening ? 8 : 0,
                              ),
                            ],
                          ),
                          child: Icon(
                            _listening ? Icons.stop_rounded : Icons.mic_rounded,
                            color: Colors.white,
                            size: 52,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Center(
                      child: Text(
                        _listening ? 'بسمعك… اتكلم' : 'دوس على المايك وقول التاسك',
                        style: AppText.bodyDim,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    if (_note != null) ...[
                      const SizedBox(height: 10),
                      Center(
                        child: Text(_note!, style: AppText.caption, textAlign: TextAlign.center),
                      ),
                    ],
                    if (_live.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      GlassCard(
                        radius: 20,
                        child: Text(_live, style: AppText.body),
                      ),
                    ],
                    const SizedBox(height: 22),
                    const Text('عنوان التاسك', style: AppText.label),
                    const SizedBox(height: 8),
                    TextField(controller: _title, style: AppText.body, decoration: const InputDecoration(hintText: 'عنوان قصير')),
                    const SizedBox(height: 14),
                    const Text('التفاصيل', style: AppText.label),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _desc,
                      maxLines: 4,
                      style: AppText.body,
                      decoration: const InputDecoration(hintText: 'تفاصيل التاسك'),
                    ),
                    const SizedBox(height: 16),
                    const Text('المشروع', style: AppText.label),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _projectId,
                      dropdownColor: AppColors.surface,
                      style: AppText.body,
                      decoration: const InputDecoration(hintText: 'اختار المشروع'),
                      items: state.projects
                          .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name, style: AppText.body)))
                          .toList(),
                      onChanged: (v) async {
                        setState(() {
                          _projectId = v;
                          _lists = [];
                          _listId = null;
                        });
                        await _loadLists();
                      },
                    ),
                    const SizedBox(height: 12),
                    const Text('الليست', style: AppText.label),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _listId,
                      dropdownColor: AppColors.surface,
                      style: AppText.body,
                      decoration: const InputDecoration(hintText: 'اختار الليست'),
                      items: _lists
                          .map((l) => DropdownMenuItem(value: l.id, child: Text(l.title, style: AppText.body)))
                          .toList(),
                      onChanged: (v) => setState(() => _listId = v),
                    ),
                    const SizedBox(height: 14),
                    const Text('الأهمية', style: AppText.label),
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
                                color: _priority == pr
                                    ? _prioColor(pr).withValues(alpha: 0.14)
                                    : Colors.white,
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
                    const SizedBox(height: 12),
                    const Text('مسند لـ', style: AppText.label),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _assignee,
                      dropdownColor: AppColors.surface,
                      style: AppText.body,
                      decoration: const InputDecoration(hintText: 'اختار الشخص'),
                      items: (_members.isNotEmpty ? _members : state.users)
                          .map((u) => DropdownMenuItem(value: u.id, child: Text(u.fullName, style: AppText.body)))
                          .toList(),
                      onChanged: (v) => setState(() => _assignee = v),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      children: TaskStatus.values
                          .map((s) => ChoiceChip(
                                label: Text(s.label, style: const TextStyle(fontFamily: 'IBM Plex Sans Arabic', fontSize: 12.5)),
                                selected: _status == s,
                                onSelected: (_) => setState(() => _status = s),
                                selectedColor: const Color(0x260B6E5A),
                                backgroundColor: Colors.black.withValues(alpha: 0.04),
                                side: const BorderSide(color: AppColors.stroke),
                              ))
                          .toList(),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!, style: AppText.caption.copyWith(color: AppColors.rose)),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 14),
                child: PillButton(
                  label: 'حفظ التاسك',
                  icon: Icons.check_rounded,
                  loading: _saving,
                  onTap: _saving ? null : _save,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
