import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'task_detail_screen.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final fmt = DateFormat('d MMM · h:mm a', 'ar');
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RefreshIndicator(
        color: AppColors.cyan,
        backgroundColor: AppColors.surface,
        onRefresh: () => context.read<AppState>().loadNotifications(),
        child: ListView(
          padding: EdgeInsets.fromLTRB(pagePad(context), 10, pagePad(context), 28),
          children: [
            Row(
              children: [
                const Expanded(child: Text('الإشعارات', style: AppText.h1)),
                if (state.unread > 0)
                  TextButton(
                    onPressed: () => context.read<AppState>().markNotificationsRead(),
                    child: Text('تحديد الكل كمقروء', style: AppText.caption.copyWith(color: AppColors.cyan)),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (state.notifications.isEmpty)
              const EmptyState(
                icon: Icons.notifications_none_rounded,
                title: 'مفيش إشعارات',
                subtitle: 'لما تتعين لك تاسك أو حالتها تتغير، الإشعار هيظهر هنا.',
              )
            else
              ...state.notifications.map((n) {
                final color = n.kind == 'assigned'
                    ? AppColors.violet
                    : n.kind == 'status_changed'
                        ? AppColors.blue
                        : AppColors.cyan;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GlassCard(
                    radius: 20,
                    padding: const EdgeInsets.all(14),
                    color: n.isRead ? null : Colors.white.withValues(alpha: 0.10),
                    onTap: n.taskId == null
                        ? null
                        : () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => TaskDetailScreen(taskId: n.taskId!)),
                            ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            n.kind == 'assigned'
                                ? Icons.assignment_ind_rounded
                                : n.kind == 'status_changed'
                                    ? Icons.swap_horiz_rounded
                                    : Icons.notifications_rounded,
                            color: color,
                            size: 19,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(n.title, style: AppText.body.copyWith(fontWeight: FontWeight.w700)),
                              if (n.body.isNotEmpty)
                                Text(n.body, style: AppText.bodyDim.copyWith(fontSize: 12.5), maxLines: 2),
                              const SizedBox(height: 4),
                              Text(fmt.format(n.createdAt), style: AppText.caption.copyWith(fontSize: 10.5)),
                            ],
                          ),
                        ),
                        if (!n.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.cyan),
                          ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
