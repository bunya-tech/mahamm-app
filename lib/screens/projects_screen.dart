import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/api.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'project_detail_screen.dart';

class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key});

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final projects = state.projects;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: state.canManage
          ? FloatingActionButton.extended(
              onPressed: () => _newProject(context),
              backgroundColor: Colors.transparent,
              elevation: 0,
              label: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                decoration: BoxDecoration(
                  gradient: AppGradients.primary,
                  borderRadius: BorderRadius.circular(100),
                  boxShadow: [
                    BoxShadow(color: AppColors.violet.withValues(alpha: 0.5), blurRadius: 24, offset: const Offset(0, 10)),
                  ],
                ),
                child: Row(children: [
                  const Icon(Icons.add_rounded, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Text('مشروع جديد', style: AppText.button.copyWith(fontSize: 14)),
                ]),
              ),
            )
          : null,
      body: RefreshIndicator(
        color: AppColors.cyan,
        backgroundColor: AppColors.surface,
        onRefresh: () => context.read<AppState>().loadProjects(),
        child: ListView(
          padding: EdgeInsets.fromLTRB(pagePad(context), 10, pagePad(context), 28),
          children: [
            const Text('المشاريع', style: AppText.h1),
            const SizedBox(height: 4),
            Text('${projects.length} مشروع متاح لك', style: AppText.bodyDim),
            const SizedBox(height: 20),
            if (projects.isEmpty)
              EmptyState(
                icon: Icons.grid_view_rounded,
                title: 'مفيش مشاريع لسه',
                subtitle: state.canManage ? 'ابدأ بأول مشروع وضيف تحته ليستات وتاسكات.' : 'لما يتم إضافتك لمشروع هيظهر هنا.',
                action: state.canManage
                    ? PillButton(label: 'إنشاء مشروع', icon: Icons.add_rounded, onTap: () => _newProject(context), expand: false)
                    : null,
              )
            else
              ...projects.map((p) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _ProjectCard(project: p),
                  )),
          ],
        ),
      ),
    );
  }

  Future<void> _newProject(BuildContext context) async {
    final name = TextEditingController();
    final desc = TextEditingController();
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFFFFFF),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: SheetHandle()),
            const Text('مشروع جديد', style: AppText.h2),
            const SizedBox(height: 16),
            TextField(controller: name, decoration: const InputDecoration(hintText: 'اسم المشروع'), style: AppText.body),
            const SizedBox(height: 12),
            TextField(
              controller: desc,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'وصف مختصر (اختياري)'),
              style: AppText.body,
            ),
            const SizedBox(height: 20),
            PillButton(
              label: 'إنشاء',
              onTap: () async {
                if (name.text.trim().isEmpty) return;
                await Api.createProject(name.text.trim(), desc.text.trim());
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              },
            ),
          ],
        ),
      ),
    );
    if (created == true && context.mounted) {
      await context.read<AppState>().loadProjects();
    }
  }
}

class _ProjectCard extends StatelessWidget {
  final Project project;
  const _ProjectCard({required this.project});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(18),
      radius: 28,
      onTap: () async {
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => ProjectDetailScreen(project: project)),
        );
        if (context.mounted) await context.read<AppState>().loadProjects();
      },
      child: Row(
        children: [
          ProgressRing(
            value: project.percent / 100,
            size: 66,
            stroke: 7,
            center: Text('${project.percent}%',
                style: AppText.caption.copyWith(color: AppColors.text, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(project.name, style: AppText.h3, maxLines: 1, overflow: TextOverflow.ellipsis),
                if (project.description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(project.description,
                      maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.bodyDim.copyWith(fontSize: 12.5)),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    StatusChip(
                      label: '${project.doneTasks}/${project.totalTasks} تاسك',
                      color: AppColors.blue,
                      compact: true,
                    ),
                    const Spacer(),
                    const Icon(Icons.arrow_back_ios_new_rounded, size: 13, color: AppColors.textFaint),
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
