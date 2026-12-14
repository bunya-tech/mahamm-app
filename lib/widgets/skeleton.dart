import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// بلوك تحميل بنبضة ناعمة بدل السبينر.
class SkeletonBox extends StatefulWidget {
  final double height;
  final double? width;
  final double radius;
  const SkeletonBox({super.key, required this.height, this.width, this.radius = 14});

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = 0.35 + (_c.value * 0.35);
        return Container(
          height: widget.height,
          width: widget.width,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                Colors.black.withValues(alpha: 0.07 * t),
                Colors.black.withValues(alpha: 0.03 * t),
              ],
            ),
            border: Border.all(color: Colors.black.withValues(alpha: 0.04)),
          ),
        );
      },
    );
  }
}

/// هيكل كارت تاسك أثناء أول تحميل.
class TaskCardSkeleton extends StatelessWidget {
  const TaskCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.glass,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.stroke),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SkeletonBox(height: 40, width: 40, radius: 14),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(height: 13, radius: 7),
                    SizedBox(height: 8),
                    SkeletonBox(height: 10, width: 120, radius: 6),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 14),
          Row(
            children: [
              SkeletonBox(height: 22, width: 62, radius: 100),
              SizedBox(width: 8),
              SkeletonBox(height: 22, width: 74, radius: 100),
            ],
          ),
        ],
      ),
    );
  }
}

/// هيكل كارت مشروع أثناء أول تحميل.
class ProjectCardSkeleton extends StatelessWidget {
  const ProjectCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.glass,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.stroke),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SkeletonBox(height: 46, width: 46, radius: 16),
              SizedBox(width: 14),
              Expanded(child: SkeletonBox(height: 14, radius: 7)),
            ],
          ),
          SizedBox(height: 16),
          SkeletonBox(height: 10, width: 200, radius: 6),
          SizedBox(height: 14),
          SkeletonBox(height: 8, radius: 100),
        ],
      ),
    );
  }
}

/// دخول متدرج للكروت (stagger).
class StaggerIn extends StatefulWidget {
  final Widget child;
  final int index;
  final Duration duration;
  const StaggerIn({super.key, required this.child, this.index = 0, this.duration = const Duration(milliseconds: 420)});

  @override
  State<StaggerIn> createState() => _StaggerInState();
}

class _StaggerInState extends State<StaggerIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.duration);

  @override
  void initState() {
    super.initState();
    final delay = (widget.index.clamp(0, 12)) * 45;
    Future.delayed(Duration(milliseconds: delay), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
    return AnimatedBuilder(
      animation: curved,
      builder: (context, child) => Opacity(
        opacity: curved.value,
        child: Transform.translate(offset: Offset(0, 14 * (1 - curved.value)), child: child),
      ),
      child: widget.child,
    );
  }
}
