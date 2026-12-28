import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../models/robot_telemetry.dart';
import '../providers/robot_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/connection_pill.dart';
import '../widgets/robot_visual_card.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final robotState = ref.watch(robotProvider);
    final settings = ref.watch(settingsProvider);
    final telemetry = robotState.telemetry;
    final isConnected = robotState.isConnected;
    final activityState = telemetry?.state ?? RobotActivityState.unknown;

    final String batteryLabel;
    if (!isConnected || telemetry == null) {
      batteryLabel = 'Offline';
    } else if (!telemetry.batterySupported || telemetry.batteryPercent == null) {
      batteryLabel = 'Not Supported';
    } else {
      batteryLabel = '${telemetry.batteryPercent}%';
    }

    final modeLabel = isConnected && telemetry != null
        ? '${telemetry.mode.label} Mode'
        : '${settings.defaultMode.label} Mode';

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.home_rounded, color: AppColors.primary, size: 22),
            const SizedBox(width: 8),
            Text(settings.robotName.isEmpty
                ? AppConstants.appName
                : settings.robotName),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Connection Settings',
            icon: const Icon(Icons.wifi_rounded),
            onPressed: () => context.push('/connection'),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(robotProvider.notifier).connect(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Center(
              child: ConnectionPill(
                status: robotState.connectionStatus,
                onTap: () => context.push('/connection'),
              ),
            ),
            const SizedBox(height: 16),

            // Hero Robot Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    RobotHeroGraphic(
                      isConnected: isConnected,
                      state: activityState,
                    ),
                    const SizedBox(height: 14),
                    _StatusBanner(
                      isConnected: isConnected,
                      state: activityState,
                      faultReason: telemetry?.faultReason,
                      elapsedSec: telemetry?.session.elapsedSec ?? 0,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _MetricTile(
                            icon: Icons.battery_unknown_rounded,
                            iconColor: telemetry?.batterySupported == true
                                ? AppColors.success
                                : AppColors.textMuted,
                            label: 'Battery',
                            value: batteryLabel,
                            subtitle: telemetry?.batterySupported == false
                                ? 'Requires voltage sensor'
                                : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _MetricTile(
                            icon: Icons.cleaning_services_rounded,
                            iconColor: AppColors.info,
                            label: 'Mode',
                            value: modeLabel,
                            onTap: () => context.push('/modes'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _PrimaryControls(
                      isConnected: isConnected,
                      state: activityState,
                      onConnect: () => context.push('/connection'),
                      onStart: () =>
                          ref.read(robotProvider.notifier).startCleaning(),
                      onPause: () =>
                          ref.read(robotProvider.notifier).pauseCleaning(),
                      onStop: () =>
                          ref.read(robotProvider.notifier).stopCleaning(),
                      onResetEstop: () =>
                          ref.read(robotProvider.notifier).resetEmergencyStop(),
                    ),
                  ],
                ),
              ),
            ),

            if (robotState.lastError != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.dangerLight,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: AppColors.danger),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        robotState.lastError!,
                        style: const TextStyle(
                          color: Color(0xFF991B1B),
                          fontSize: 13,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () =>
                          ref.read(robotProvider.notifier).clearError(),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 20),
            const Text(
              'Quick Access',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.0,
              children: [
                _QuickActionTile(
                  icon: Icons.gamepad_rounded,
                  label: 'Remote\nControl',
                  onTap: () => context.push('/remote'),
                ),
                _QuickActionTile(
                  icon: Icons.sensors_rounded,
                  label: 'Sensors',
                  onTap: () => context.push('/sensors'),
                ),
                _QuickActionTile(
                  icon: Icons.auto_awesome_rounded,
                  label: 'Cleaning\nModes',
                  onTap: () => context.push('/modes'),
                ),
                _QuickActionTile(
                  icon: Icons.history_rounded,
                  label: 'History',
                  onTap: () => context.push('/history'),
                ),
                _QuickActionTile(
                  icon: Icons.bar_chart_rounded,
                  label: 'Analytics',
                  onTap: () => context.push('/analytics'),
                ),
                _QuickActionTile(
                  icon: Icons.wifi_tethering_rounded,
                  label: 'Connect\nRobot',
                  onTap: () => context.push('/connection'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.isConnected,
    required this.state,
    this.faultReason,
    required this.elapsedSec,
  });

  final bool isConnected;
  final RobotActivityState state;
  final String? faultReason;
  final int elapsedSec;

  @override
  Widget build(BuildContext context) {
    final IconData icon;
    final Color color;
    final String title;
    final String subtitle;

    if (!isConnected) {
      icon = Icons.wifi_off_rounded;
      color = AppColors.textMuted;
      title = 'Robot Offline';
      subtitle = 'Connect to your robot over local Wi-Fi to begin';
    } else if (state == RobotActivityState.emergencyStop) {
      icon = Icons.emergency_rounded;
      color = AppColors.danger;
      title = 'Emergency Stopped';
      subtitle = faultReason ?? 'Motors and brushes are locked off';
    } else if (state == RobotActivityState.fault) {
      icon = Icons.warning_amber_rounded;
      color = AppColors.danger;
      title = 'Safety Fault';
      subtitle = faultReason ?? 'Check sensors before resuming';
    } else if (state.isCleaning) {
      icon = Icons.autorenew_rounded;
      color = AppColors.primary;
      title = state.label;
      final mins = (elapsedSec ~/ 60).toString().padLeft(2, '0');
      final secs = (elapsedSec % 60).toString().padLeft(2, '0');
      subtitle = 'Active session • $mins:$secs';
    } else if (state == RobotActivityState.paused) {
      icon = Icons.pause_circle_filled_rounded;
      color = AppColors.warning;
      title = 'Cleaning Paused';
      subtitle = 'Press Resume or Stop to end session';
    } else {
      icon = Icons.check_circle_rounded;
      color = AppColors.success;
      title = state.label;
      subtitle = 'Press Start Cleaning to begin';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceMuted,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(icon, color: iconColor, size: 26),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PrimaryControls extends StatelessWidget {
  const _PrimaryControls({
    required this.isConnected,
    required this.state,
    required this.onConnect,
    required this.onStart,
    required this.onPause,
    required this.onStop,
    required this.onResetEstop,
  });

  final bool isConnected;
  final RobotActivityState state;
  final VoidCallback onConnect;
  final VoidCallback onStart;
  final VoidCallback onPause;
  final VoidCallback onStop;
  final VoidCallback onResetEstop;

  @override
  Widget build(BuildContext context) {
    if (!isConnected) {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: onConnect,
          icon: const Icon(Icons.wifi_rounded),
          label: const Text('Connect to Robot'),
        ),
      );
    }

    if (state == RobotActivityState.emergencyStop ||
        state == RobotActivityState.fault) {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: onResetEstop,
          icon: const Icon(Icons.lock_open_rounded),
          label: const Text('Clear Safety Lock'),
        ),
      );
    }

    if (state.isCleaning) {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: onPause,
              icon: const Icon(Icons.pause_rounded),
              label: const Text('Pause'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: onStop,
              icon: const Icon(Icons.stop_rounded),
              label: const Text('Stop'),
            ),
          ),
        ],
      );
    }

    if (state == RobotActivityState.paused) {
      return Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: onStart,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Resume'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: onStop,
              icon: const Icon(Icons.stop_rounded),
              label: const Text('Stop'),
            ),
          ),
        ],
      );
    }

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: onStart,
        icon: const Icon(Icons.play_arrow_rounded),
        label: const Text('Start Cleaning'),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.primary, size: 22),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
