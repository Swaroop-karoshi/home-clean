import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../services/robot_websocket_service.dart';

class ConnectionPill extends StatelessWidget {
  const ConnectionPill({
    super.key,
    required this.status,
    this.onTap,
  });

  final RobotConnectionStatus status;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    switch (status) {
      case RobotConnectionStatus.connected:
        bg = AppColors.successLight;
        fg = const Color(0xFF065F46);
      case RobotConnectionStatus.connecting:
      case RobotConnectionStatus.reconnecting:
        bg = AppColors.warningLight;
        fg = const Color(0xFF92400E);
      case RobotConnectionStatus.error:
        bg = AppColors.dangerLight;
        fg = const Color(0xFF991B1B);
      case RobotConnectionStatus.disconnected:
        bg = AppColors.surfaceMuted;
        fg = AppColors.textSecondary;
    }

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: fg,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                status.label,
                style: TextStyle(
                  color: fg,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
