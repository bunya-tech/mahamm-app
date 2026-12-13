import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/api.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class VisibilityScreen extends StatefulWidget {
  final String targetId;
  final String title;
  final bool isList;
  const VisibilityScreen({super.key, required this.targetId, required this.title, required this.isList});

  @override
  State<VisibilityScreen> createState() => _VisibilityScreenState();
}

class _VisibilityScreenState extends State<VisibilityScreen> {
  Map<String, bool> _map = {};
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final map = widget.isList ? await Api.listVisibility(widget.targetId) : await Api.taskVisibility(widget.targetId);
    final state = context.read<AppState>();
    if (state.users.isEmpty) await state.loadUsers();
    if (!mounted) return;
    setState(() {
      _map = map;
      _loading = false;
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    if (widget.isList) {
      await Api.setListVisibility(widget.targetId, _map);
    } else {
      await Api.setTaskVisibility(widget.targetId, _map);
    }
    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.of(context).pop();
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('مين يشوف', style: AppText.h2),
                          Text(widget.title, style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const LoadingView()
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 30),
                        children: [
                          Text(
                            widget.isList
                                ? 'لو الليست خاصة، محدش هيشوفها غير اللي تفعّلهم هنا. غير كده كل أعضاء المشروع شايفينها.'
                                : 'لو التاسك خاصة، محدش هيشوفها غير اللي تفعّلهم هنا. غير كده كل اللي شايف الليست شايفها.',
                            style: AppText.bodyDim,
                          ),
                          const SizedBox(height: 16),
                          ...state.users.map((u) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: GlassCard(
                                  radius: 18,
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                  child: Row(
                                    children: [
                                      UserAvatar(name: u.fullName, size: 32),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(u.fullName, style: AppText.body),
                                            Text(u.role.label, style: AppText.caption),
                                          ],
                                        ),
                                      ),
                                      Switch(
                                        value: _map[u.id] ?? true,
                                        activeThumbColor: AppColors.cyan,
                                        onChanged: (v) => setState(() => _map[u.id] = v),
                                      ),
                                    ],
                                  ),
                                ),
                              )),
                        ],
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
                child: PillButton(label: 'حفظ', loading: _saving, onTap: _saving ? null : _save),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
