import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/robot_telemetry.dart';

class RobotHeroGraphic extends StatelessWidget {
  const RobotHeroGraphic({
    super.key,
    required this.isConnected,
    required this.state,
    this.size = 148,
  });

  final bool isConnected;
  final RobotActivityState state;
  final double size;

  @override
  Widget build(BuildContext context) {
    final Color ringColor;
    if (!isConnected) {
      ringColor = AppColors.border;
    } else if (state == RobotActivityState.emergencyStop ||
        state == RobotActivityState.fault) {
      ringColor = AppColors.danger;
    } else if (state.isCleaning) {
      ringColor = AppColors.primary;
    } else {
      ringColor = AppColors.primary.withValues(alpha: 0.35);
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            ringColor.withValues(alpha: 0.16),
            ringColor.withValues(alpha: 0.02),
          ],
        ),
      ),
      child: Center(
        child: CustomPaint(
          size: Size(size * 0.74, size * 0.74),
          painter: _RobotBodyPainter(
            accentColor: isConnected
                ? (state == RobotActivityState.emergencyStop ||
                        state == RobotActivityState.fault
                    ? AppColors.danger
                    : AppColors.primary)
                : AppColors.textMuted,
            isActive: isConnected && state.isCleaning,
          ),
        ),
      ),
    );
  }
}

class _RobotBodyPainter extends CustomPainter {
  _RobotBodyPainter({required this.accentColor, required this.isActive});

  final Color accentColor;
  final bool isActive;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Outer shadow
    canvas.drawCircle(
      center.translate(0, 4),
      radius * 0.94,
      Paint()..color = Colors.black.withValues(alpha: 0.08),
    );

    // Side brushes (left & right front)
    final brushPaint = Paint()
      ..color = isActive ? accentColor : AppColors.textSecondary
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    for (final side in [-1.0, 1.0]) {
      final origin = Offset(
        center.dx + side * radius * 0.68,
        center.dy - radius * 0.56,
      );
      canvas.drawLine(origin, origin.translate(side * 12, -10), brushPaint);
      canvas.drawLine(origin, origin.translate(side * 15, 2), brushPaint);
      canvas.drawLine(origin, origin.translate(side * 6, -14), brushPaint);
    }

    // Main white chassis
    canvas.drawCircle(
      center,
      radius * 0.92,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      center,
      radius * 0.92,
      Paint()
        ..color = AppColors.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Top dark-slate bezel
    canvas.drawCircle(
      center,
      radius * 0.62,
      Paint()..color = const Color(0xFF1E293B),
    );

    // Status LED arc at front
    final arcRect = Rect.fromCircle(center: center, radius: radius * 0.78);
    canvas.drawArc(
      arcRect,
      -2.25,
      1.36,
      false,
      Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round,
    );

    // Center power emblem
    canvas.drawCircle(
      center,
      radius * 0.18,
      Paint()..color = accentColor,
    );
  }

  @override
  bool shouldRepaint(covariant _RobotBodyPainter oldDelegate) =>
      oldDelegate.accentColor != accentColor || oldDelegate.isActive != isActive;
}
