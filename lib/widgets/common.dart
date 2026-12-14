import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class GradientBackground extends StatelessWidget {
  final Widget child;
  const GradientBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppGradients.background),
      child: Stack(
        children: [
          Positioned(
            top: -140,
            right: -80,
            child: _Glow(color: AppColors.violet.withValues(alpha: 0.06), size: 320),
          ),
          Positioned(
            top: 180,
            left: -120,
            child: _Glow(color: AppColors.blue.withValues(alpha: 0.04), size: 300),
          ),
          Positioned(
            bottom: -160,
            right: -60,
            child: _Glow(color: AppColors.cyan.withValues(alpha: 0.03), size: 340),
          ),
          child,
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  final Color color;
  final double size;
  const _Glow({required this.color, required this.size});
  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
        ),
      ),
    );
  }
}

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double radius;
  final Gradient? gradient;
  final Color? color;
  final BoxBorder? border;
  final VoidCallback? onTap;
  final double blur;
  final List<BoxShadow>? boxShadow;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin,
    this.radius = 26,
    this.gradient,
    this.color,
    this.border,
    this.onTap,
    this.blur = 0,
    this.boxShadow,
  });

  @override
  Widget build(BuildContext context) {
    // البلور غالي على الأداء، فبنستخدمه طبقة واحدة بس لما يتطلب الأمر
    final inner = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? (gradient == null ? AppColors.glass : null),
        gradient: gradient ?? (color == null ? AppGradients.card : null),
        borderRadius: BorderRadius.circular(radius),
        border: border ?? Border.all(color: AppColors.stroke, width: 1),
        boxShadow: boxShadow ??
            [
              BoxShadow(color: const Color(0x0F000000), blurRadius: 10, offset: const Offset(0, 3)),
            ],
      ),
      child: child,
    );
    final content = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: inner,
    );
    return Container(
      margin: margin,
      child: onTap == null
          ? content
          : InkWell(
              borderRadius: BorderRadius.circular(radius),
              onTap: onTap,
              splashColor: Colors.black.withValues(alpha: 0.06),
              child: content,
            ),
    );
  }
}

/// هامش جانبي بيحصر المحتوى في عرض مقروء على الشاشات العريضة.
double pagePad(BuildContext context) {
  final w = MediaQuery.of(context).size.width;
  return w <= 720 ? 18 : ((w - 720) / 2) + 18;
}

/// يحصر المحتوى في عرض مقروء في وسط الشاشة على الديسكتوب.
class PageWidth extends StatelessWidget {
  final Widget child;
  final double max;
  const PageWidth({super.key, required this.child, this.max = 720});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: max),
        child: child,
      ),
    );
  }
}

class PillButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool loading;
  final bool outlined;
  final Gradient? gradient;
  final double height;
  final bool expand;

  const PillButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.loading = false,
    this.outlined = false,
    this.gradient,
    this.height = 54,
    this.expand = true,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null || loading;
    final body = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
          )
        else if (icon != null)
          Icon(icon, size: 19, color: outlined ? AppColors.violet : Colors.white),
        if (loading || icon != null) const SizedBox(width: 10),
        Text(label, style: AppText.button.copyWith(
          color: outlined ? AppColors.violet : Colors.white,
          fontSize: expand ? 15.5 : 14,
        )),
      ],
    );

    return Opacity(
      opacity: disabled ? 0.55 : 1,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          gradient: outlined ? null : (gradient ?? AppGradients.primary),
          color: outlined ? Colors.white : null,
          borderRadius: BorderRadius.circular(100),
          border: outlined ? Border.all(color: AppColors.violet, width: 1.4) : null,
          boxShadow: outlined
              ? null
              : [
                  BoxShadow(
                    color: const Color(0x2E07544A),
                    blurRadius: 26,
                    offset: const Offset(0, 10),
                  ),
                ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(100),
            onTap: disabled ? null : onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: body,
            ),
          ),
        ),
      ),
    );
  }
}

class IconPill extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final double size;
  const IconPill({super.key, required this.icon, this.onTap, this.tooltip, this.size = 44});

  @override
  Widget build(BuildContext context) {
    final btn = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.05),
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.stroke),
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Icon(icon, size: size * 0.44, color: AppColors.text),
        ),
      ),
    );
    return tooltip == null ? btn : Tooltip(message: tooltip!, child: btn);
  }
}

class ProgressRing extends StatelessWidget {
  final double value; // 0..1
  final double size;
  final double stroke;
  final Widget? center;
  final Gradient gradient;
  final Color track;

  const ProgressRing({
    super.key,
    required this.value,
    this.size = 76,
    this.stroke = 8,
    this.center,
    this.gradient = AppGradients.cool,
    this.track = const Color(0x1A123D2B),
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, animated, _) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(animated, stroke, gradient, track),
          child: Center(child: center),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double value;
  final double stroke;
  final Gradient gradient;
  final Color track;
  _RingPainter(this.value, this.stroke, this.gradient, this.track);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = (size.width - stroke) / 2;
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawCircle(center, radius, trackPaint);

    if (value <= 0) return;
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke + 4
      ..strokeCap = StrokeCap.round
      ..shader = gradient.createShader(rect)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = gradient.createShader(rect);
    const start = -math.pi / 2;
    final sweep = 2 * math.pi * value;
    canvas.drawArc(rect.deflate(stroke / 2), start, sweep, false, glow);
    canvas.drawArc(rect.deflate(stroke / 2), start, sweep, false, paint);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.value != value || old.stroke != stroke || old.track != track;
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final Widget? trailing;
  const SectionTitle({super.key, required this.title, this.action, this.onAction, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 6),
      child: Row(
        children: [
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Flexible(child: Text(title, style: AppText.h3, maxLines: 1, overflow: TextOverflow.ellipsis)),
                const SizedBox(width: 7),
                Container(
                  width: 4,
                  height: 18,
                  decoration: BoxDecoration(
                    gradient: AppGradients.cool,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
          if (action != null)
            TextButton(
              onPressed: onAction,
              child: Text(action!, style: AppText.label.copyWith(color: AppColors.cyan)),
            ),
        ],
      ),
    );
  }
}

/// عدّاد صغير جوه بِل صغير بدل رقم عريان في طرف السطر.
class CountPill extends StatelessWidget {
  final int count;
  final String label;
  const CountPill({super.key, required this.count, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: AppColors.stroke),
      ),
      child: Text('$count $label', style: AppText.caption.copyWith(fontSize: 11.5)),
    );
  }
}

class StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;
  final bool compact;
  const StatusChip({super.key, required this.label, required this.color, this.icon, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 12, vertical: compact ? 4 : 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: color.withValues(alpha: 0.42)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 12 : 13, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: 'IBM Plex Sans Arabic',
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class UserAvatar extends StatelessWidget {
  final String name;
  final double size;
  final bool highlight;
  const UserAvatar({super.key, required this.name, this.size = 38, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? '؟' : name.trim().characters.first;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: highlight ? AppGradients.primary : AppGradients.cool,
        boxShadow: highlight
            ? [BoxShadow(color: const Color(0x330B6E5A), blurRadius: 14)]
            : null,
      ),
      child: Text(
        initial,
        style: TextStyle(
          fontFamily: 'IBM Plex Sans Arabic',
          fontSize: size * 0.4,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;
  const EmptyState({super.key, required this.icon, required this.title, this.subtitle, this.action});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  const Color(0x260B6E5A),
                  Colors.transparent,
                ]),
                border: Border.all(color: AppColors.stroke),
              ),
              child: Icon(icon, size: 34, color: AppColors.cyan),
            ),
            const SizedBox(height: 18),
            Text(title, textAlign: TextAlign.center, style: AppText.h3),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(subtitle!, textAlign: TextAlign.center, style: AppText.bodyDim),
            ],
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: SizedBox(
        width: 34,
        height: 34,
        child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.cyan),
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  const ErrorView({super.key, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, color: AppColors.rose, size: 40),
            const SizedBox(height: 14),
            Text(message, textAlign: TextAlign.center, style: AppText.bodyDim),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              PillButton(label: 'حاول تاني', onTap: onRetry, expand: false, height: 44, outlined: true),
            ],
          ],
        ),
      ),
    );
  }
}

class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 5,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(100),
      ),
    );
  }
}


/// ألوان وأيقونات الحالة — مستخدمة في كل كروت التاسكات عشان الحالة تبان من بعيد.
class TaskStatusStyle {
  static Color color(TaskStatus s) => switch (s) {
        TaskStatus.todo => AppColors.amber,
        TaskStatus.inProgress => AppColors.cyan,
        TaskStatus.done => AppColors.mint,
        TaskStatus.issue => AppColors.rose,
      };

  static IconData icon(TaskStatus s) => switch (s) {
        TaskStatus.todo => Icons.schedule_rounded,
        TaskStatus.inProgress => Icons.play_circle_fill_rounded,
        TaskStatus.done => Icons.check_circle_rounded,
        TaskStatus.issue => Icons.report_problem_rounded,
      };
}
