import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// تأكيد صريح قبل أي حذف.
Future<bool> confirmDelete(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'احذف',
}) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: AppText.h3),
      content: Text(message, style: AppText.bodyDim),
      actionsPadding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text('إلغاء', style: AppText.label),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel,
              style: AppText.label.copyWith(color: AppColors.rose, fontWeight: FontWeight.w800)),
        ),
      ],
    ),
  );
  return res ?? false;
}

/// رسالة «اتمسح» مع تراجع ٥ ثواني.
void showDeletedSnack(BuildContext context, {required String label, required VoidCallback onUndo}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(dismissDirection: DismissDirection.horizontal, 
        content: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => ScaffoldMessenger.of(context).hideCurrentSnackBar(),
          child: Text('اتمسح «$label»', style: AppText.body, maxLines: 2, overflow: TextOverflow.ellipsis),
        ),
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        backgroundColor: const Color(0xFFFFFFFF),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.stroke),
        ),
        action: SnackBarAction(label: 'تراجع', textColor: AppColors.cyan, onPressed: onUndo),
      ),
    );
}

/// كارت بيتشال بالسحب لليسار أو بضغطة طويلة، مع تأكيد وتراجع.
class SwipeToDelete extends StatelessWidget {
  final Widget child;
  final String itemKey;
  final String label;
  final String message;
  final Future<void> Function() onDelete;
  final Future<void> Function() onUndo;
  final bool enabled;

  const SwipeToDelete({
    super.key,
    required this.child,
    required this.itemKey,
    required this.label,
    required this.message,
    required this.onDelete,
    required this.onUndo,
    this.enabled = true,
  });

  Future<void> _run(BuildContext context) async {
    final ok = await confirmDelete(context, title: 'حذف «$label»؟', message: message);
    if (!ok) return;
    await onDelete();
    if (context.mounted) {
      showDeletedSnack(context, label: label, onUndo: () => onUndo());
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    return Dismissible(
      key: ValueKey('swipe-$itemKey'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => confirmDelete(context, title: 'حذف «$label»؟', message: message),
      onDismissed: (_) async {
        await onDelete();
        if (context.mounted) {
          showDeletedSnack(context, label: label, onUndo: () => onUndo());
        }
      },
      background: Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.rose.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.rose.withValues(alpha: 0.5)),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: AppColors.rose, size: 26),
      ),
      child: GestureDetector(
        onLongPress: () => _run(context),
        child: child,
      ),
    );
  }
}

/// قائمة إجراءات عند الضغط الطويل على عنصر (تاسك/ليست).
Future<void> showItemActions(
  BuildContext context, {
  required String label,
  required String deleteMessage,
  required Future<void> Function() onDelete,
  required Future<void> Function() onUndo,
  List<Widget> extra = const [],
}) async {
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0xFFFFFFFF),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 46,
                height: 5,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
            ),
            Text(label, style: AppText.h3, maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 8),
            ...extra,
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.delete_outline_rounded, color: AppColors.rose),
              title: Text('حذف', style: AppText.body.copyWith(color: AppColors.rose, fontWeight: FontWeight.w700)),
              onTap: () async {
                Navigator.pop(ctx);
                final ok = await confirmDelete(context, title: 'حذف «$label»؟', message: deleteMessage);
                if (!ok) return;
                await onDelete();
                if (context.mounted) {
                  showDeletedSnack(context, label: label, onUndo: () => onUndo());
                }
              },
            ),
          ],
        ),
      ),
    ),
  );
}
