import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/app_theme.dart';
import '../models/robot_telemetry.dart';
import '../providers/robot_provider.dart';

class SensorMonitorScreen extends ConsumerWidget {
  const SensorMonitorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final robotState = ref.watch(robotProvider);
    final isConnected = robotState.isConnected;
    final sensors = robotState.telemetry?.sensors;
    final threshold =
        robotState.telemetry?.config.obstacleThresholdCm.toDouble() ?? 25.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sensor Monitor'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: isConnected
                      ? AppColors.successLight
                      : AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isConnected
                            ? AppColors.success
                            : AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isConnected ? 'Live' : 'Offline',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isConnected
                            ? const Color(0xFF065F46)
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Front Sensor Card
          _UltrasonicCard(
            title: 'Front Sensor',
            distanceCm: isConnected ? sensors?.frontCm : null,
            healthy: isConnected && (sensors?.frontOk ?? false),
            thresholdCm: threshold,
            isConnected: isConnected,
          ),
          const SizedBox(height: 16),

          // Top-down Radar Visualization
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  SizedBox(
                    height: 180,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _SensorRadarPainter(
                        isConnected: isConnected,
                        sensors: sensors,
                        thresholdCm: threshold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isConnected
                        ? 'Obstacle stop threshold: ${threshold.toInt()} cm'
                        : 'Connect to robot to stream live ultrasonic distances',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Left & Right Sensors
          Row(
            children: [
              Expanded(
                child: _UltrasonicCard(
                  title: 'Left',
                  distanceCm: isConnected ? sensors?.leftCm : null,
                  healthy: isConnected && (sensors?.leftOk ?? false),
                  thresholdCm: threshold,
                  isConnected: isConnected,
                  compact: true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _UltrasonicCard(
                  title: 'Right',
                  distanceCm: isConnected ? sensors?.rightCm : null,
                  healthy: isConnected && (sensors?.rightOk ?? false),
                  thresholdCm: threshold,
                  isConnected: isConnected,
                  compact: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // IR Sensor Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: !isConnected
                          ? AppColors.surfaceMuted
                          : (sensors?.irObstacle == true
                              ? AppColors.dangerLight
                              : AppColors.successLight),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.sensors_rounded,
                      color: !isConnected
                          ? AppColors.textMuted
                          : (sensors?.irObstacle == true
                              ? AppColors.danger
                              : AppColors.success),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'IR Obstacle Sensor',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          !isConnected
                              ? 'Offline'
                              : (sensors?.irOk == false
                                  ? 'Sensor Fault'
                                  : (sensors?.irObstacle == true
                                      ? 'Obstacle Detected Ahead'
                                      : 'Clear')),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: !isConnected
                                ? AppColors.textSecondary
                                : (sensors?.irObstacle == true
                                    ? AppColors.danger
                                    : AppColors.success),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UltrasonicCard extends StatelessWidget {
  const _UltrasonicCard({
    required this.title,
    required this.distanceCm,
    required this.healthy,
    required this.thresholdCm,
    required this.isConnected,
    this.compact = false,
  });

  final String title;
  final double? distanceCm;
  final bool healthy;
  final double thresholdCm;
  final bool isConnected;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final bool danger = healthy && distanceCm != null && distanceCm! <= thresholdCm;
    final bool caution =
        healthy && distanceCm != null && !danger && distanceCm! <= thresholdCm * 1.8;

    final Color statusColor = !isConnected
        ? AppColors.textMuted
        : (!healthy || danger)
            ? AppColors.danger
            : (caution ? AppColors.warning : AppColors.success);

    final String valueText = !isConnected
        ? '-- cm'
        : (!healthy || distanceCm == null)
            ? 'Sensor Fault'
            : '${distanceCm!.toStringAsFixed(0)} cm';

    return Card(
      child: Padding(
        padding: EdgeInsets.all(compact ? 14 : 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: statusColor,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              valueText,
              style: TextStyle(
                fontSize: compact ? 20 : 26,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            if (!compact) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  minHeight: 8,
                  value: (healthy && distanceCm != null)
                      ? (distanceCm! / 150.0).clamp(0.05, 1.0)
                      : 0.0,
                  backgroundColor: AppColors.surfaceMuted,
                  valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SensorRadarPainter extends CustomPainter {
  _SensorRadarPainter({
    required this.isConnected,
    required this.sensors,
    required this.thresholdCm,
  });

  final bool isConnected;
  final SensorTelemetry? sensors;
  final double thresholdCm;

  Color _zoneColor(bool ok, double? cm) {
    if (!isConnected || !ok || cm == null) return AppColors.border;
    if (cm <= thresholdCm) return AppColors.danger.withValues(alpha: 0.55);
    if (cm <= thresholdCm * 1.8) return AppColors.warning.withValues(alpha: 0.55);
    return AppColors.success.withValues(alpha: 0.45);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.58);
    final arcRadius = size.height * 0.52;

    // Front, Left, Right arcs
    final frontRect = Rect.fromCircle(center: center, radius: arcRadius);
    canvas.drawArc(
      frontRect,
      -2.09,
      1.04,
      true,
      Paint()..color = _zoneColor(sensors?.frontOk ?? false, sensors?.frontCm),
    );
    canvas.drawArc(
      frontRect,
      -3.14,
      0.95,
      true,
      Paint()..color = _zoneColor(sensors?.leftOk ?? false, sensors?.leftCm),
    );
    canvas.drawArc(
      frontRect,
      -0.95,
      0.95,
      true,
      Paint()..color = _zoneColor(sensors?.rightOk ?? false, sensors?.rightCm),
    );

    // Center robot puck
    canvas.drawCircle(center, 26, Paint()..color = Colors.white);
    canvas.drawCircle(
      center,
      26,
      Paint()
        ..color = AppColors.textPrimary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawCircle(center, 15, Paint()..color = const Color(0xFF1E293B));
  }

  @override
  bool shouldRepaint(covariant _SensorRadarPainter oldDelegate) =>
      oldDelegate.isConnected != isConnected ||
      oldDelegate.sensors != sensors ||
      oldDelegate.thresholdCm != thresholdCm;
}
