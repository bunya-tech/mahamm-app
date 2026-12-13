import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// شعار التطبيق: جزيرة مضيئة ثلاثية الأبعاد على طريقة المرجع البصري.
class BrandMark extends StatelessWidget {
  final double size;
  const BrandMark({super.key, this.size = 96});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                AppColors.cyan.withValues(alpha: 0.30),
                AppColors.violet.withValues(alpha: 0.16),
                Colors.transparent,
              ]),
            ),
          ),
          CustomPaint(size: Size(size, size), painter: _IslandPainter()),
        ],
      ),
    );
  }
}

class _IslandPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    // القاعدة المضيئة
    final baseRect = Rect.fromCenter(center: Offset(cx, cy + h * 0.10), width: w * 0.72, height: h * 0.30);
    final basePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF2A3A78), Color(0xFF141C46)],
      ).createShader(baseRect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(baseRect, Radius.circular(w * 0.10)),
      basePaint,
    );

    // حافة متوهجة
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = AppColors.cyan.withValues(alpha: 0.85)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(baseRect, Radius.circular(w * 0.10)),
      edge,
    );

    // أعمدة/مبانٍ صغيرة
    final building = Paint()..color = AppColors.cyan.withValues(alpha: 0.85);
    final buildingSoft = Paint()..color = AppColors.violet.withValues(alpha: 0.9);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx - w * 0.10, cy - h * 0.02), width: w * 0.07, height: h * 0.20),
        Radius.circular(3),
      ),
      building,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx + w * 0.08, cy + h * 0.01), width: w * 0.10, height: h * 0.14),
        Radius.circular(3),
      ),
      buildingSoft,
    );
    canvas.drawCircle(Offset(cx + w * 0.20, cy + h * 0.05), w * 0.035, building);

    // قوس النيون
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = AppColors.blue.withValues(alpha: 0.55)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy + h * 0.10), radius: w * 0.40),
      3.5,
      1.6,
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
