import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../utils/time_ar.dart';
import 'common.dart';

/// كارت التاسك بالشكل البريميم: سطح أبيض، حد شعري، ظل ناعم،
/// تسلسل واضح (عنوان → ميتا → فاصل → تفاصيل) وشارة حالة مدمجة.
class PremiumTaskCard extends StatelessWidget {
  final TaskItem task;
  final bool showProject;
  final Widget? actions;
  final VoidCallback? onTap;

  const PremiumTaskCard({
    super.key,
    required this.task,
    this.showProject = false,
    this.actions,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = TaskStatusStyle.color(task.status);
    final prioColor = switch (task.priority) {
      TaskPriority.urgent => AppColors.rose,
      TaskPriority.high => AppColors.amber,
      TaskPriority.low => AppColors.textFaint,
      TaskPriority.medium => AppColors.textFaint,
    };
    final last = task.updatedAt ?? task.createdAt;
    final meta = [
      if (showProject && (task.projectName ?? '').isNotEmpty) task.projectName!,
      if ((task.listTitle ?? '').isNotEmpty) task.listTitle!,
    ].join(' · ');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFECEEF1)),
        boxShadow: const [
          BoxShadow(color: Color(0x0F101828), blurRadius: 18, offset: Offset(0, 6)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _StatusPill(label: task.status.shortLabel, color: color, icon: TaskStatusStyle.icon(task.status)),
                    const Spacer(),
                    if (actions != null) actions!,
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  task.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.h3.copyWith(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    height: 1.35,
                    color: AppColors.text,
                  ),
                ),
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(fontSize: 11.5, color: AppColors.textFaint),
                  ),
                ],
                const SizedBox(height: 11),
                Container(height: 0.6, color: const Color(0xFFF1F3F5)),
                const SizedBox(height: 9),
                Row(
                  children: [
                    if (task.priority != TaskPriority.medium) ...[
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: prioColor),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        task.priority.label,
                        style: AppText.caption.copyWith(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: prioColor,
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    if ((task.assigneeName ?? '').isNotEmpty) ...[
                      UserAvatar(name: task.assigneeName!, size: 20),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          task.assigneeName!.split(' ').first,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.caption.copyWith(fontSize: 11.5, color: AppColors.textDim, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ] else
                      Text(
                        'مش مسند',
                        style: AppText.caption.copyWith(fontSize: 11.5, color: AppColors.rose, fontWeight: FontWeight.w600),
                      ),
                    const Spacer(),
                    Text(
                      last == null ? '' : arRelative(last),
                      style: AppText.caption.copyWith(fontSize: 10.5, color: AppColors.textFaint),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;
  const _StatusPill({required this.label, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppText.caption.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
