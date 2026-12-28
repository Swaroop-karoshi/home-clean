import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/app_theme.dart';
import '../models/robot_telemetry.dart';
import '../providers/robot_provider.dart';
import '../widgets/connection_pill.dart';

class RemoteControlScreen extends ConsumerWidget {
  const RemoteControlScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final robotState = ref.watch(robotProvider);
    final telemetry = robotState.telemetry;
    final isConnected = robotState.isConnected;
    final isEstop = telemetry?.state == RobotActivityState.emergencyStop ||
        telemetry?.state == RobotActivityState.fault;
    final brush1 = telemetry?.brushes.brush1 ?? false;
    final brush2 = telemetry?.brushes.brush2 ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Remote Control'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: ConnectionPill(status: robotState.connectionStatus),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (!isConnected)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.warningLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                children: [
                  Icon(Icons.wifi_off_rounded, color: Color(0xFF92400E)),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Robot is offline. Connect over Wi-Fi to enable manual driving.',
                      style: TextStyle(color: Color(0xFF92400E), fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          if (isEstop)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.dangerLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(Icons.emergency_rounded, color: AppColors.danger),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Emergency Stop is latched. Clear safety lock before moving.',
                      style: TextStyle(color: Color(0xFF991B1B), fontSize: 13),
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        ref.read(robotProvider.notifier).resetEmergencyStop(),
                    child: const Text('Reset'),
                  ),
                ],
              ),
            ),

          // D-Pad Card
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
              child: Column(
                children: [
                  const Text(
                    'Hold direction to move • Release to stop',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _DirectionButton(
                    icon: Icons.keyboard_arrow_up_rounded,
                    label: 'Forward',
                    enabled: isConnected && !isEstop,
                    onHoldStart: () => ref
                        .read(robotProvider.notifier)
                        .startManualHold(MoveDirection.forward),
                    onHoldEnd: () =>
                        ref.read(robotProvider.notifier).stopManualHold(),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _DirectionButton(
                        icon: Icons.keyboard_arrow_left_rounded,
                        label: 'Left',
                        enabled: isConnected && !isEstop,
                        onHoldStart: () => ref
                            .read(robotProvider.notifier)
                            .startManualHold(MoveDirection.left),
                        onHoldEnd: () =>
                            ref.read(robotProvider.notifier).stopManualHold(),
                      ),
                      const SizedBox(width: 18),
                      Material(
                        color: isConnected
                            ? AppColors.primary
                            : AppColors.surfaceMuted,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: isConnected
                              ? () => ref
                                  .read(robotProvider.notifier)
                                  .stopManualHold()
                              : null,
                          child: SizedBox(
                            width: 72,
                            height: 72,
                            child: Icon(
                              Icons.stop_rounded,
                              size: 34,
                              color: isConnected
                                  ? Colors.white
                                  : AppColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 18),
                      _DirectionButton(
                        icon: Icons.keyboard_arrow_right_rounded,
                        label: 'Right',
                        enabled: isConnected && !isEstop,
                        onHoldStart: () => ref
                            .read(robotProvider.notifier)
                            .startManualHold(MoveDirection.right),
                        onHoldEnd: () =>
                            ref.read(robotProvider.notifier).stopManualHold(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _DirectionButton(
                    icon: Icons.keyboard_arrow_down_rounded,
                    label: 'Backward',
                    enabled: isConnected && !isEstop,
                    onHoldStart: () => ref
                        .read(robotProvider.notifier)
                        .startManualHold(MoveDirection.backward),
                    onHoldEnd: () =>
                        ref.read(robotProvider.notifier).stopManualHold(),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Emergency Stop
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: isConnected
                  ? () => ref.read(robotProvider.notifier).emergencyStop()
                  : null,
              icon: const Icon(Icons.warning_amber_rounded),
              label: const Text(
                'Emergency Stop',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Brush Controls
          Row(
            children: [
              Expanded(
                child: _BrushToggleCard(
                  title: 'Brush 1',
                  active: brush1,
                  enabled: isConnected && !isEstop,
                  onToggle: () => ref
                      .read(robotProvider.notifier)
                      .setBrushes(brush1: !brush1, brush2: brush2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _BrushToggleCard(
                  title: 'Brush 2',
                  active: brush2,
                  enabled: isConnected && !isEstop,
                  onToggle: () => ref
                      .read(robotProvider.notifier)
                      .setBrushes(brush1: brush1, brush2: !brush2),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DirectionButton extends StatelessWidget {
  const _DirectionButton({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onHoldStart,
    required this.onHoldEnd,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onHoldStart;
  final VoidCallback onHoldEnd;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      button: true,
      child: GestureDetector(
        onTapDown: enabled ? (_) => onHoldStart() : null,
        onTapUp: enabled ? (_) => onHoldEnd() : null,
        onTapCancel: enabled ? onHoldEnd : null,
        child: Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            color: enabled ? AppColors.surfaceMuted : AppColors.background,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
          ),
          child: Icon(
            icon,
            size: 36,
            color: enabled ? AppColors.textPrimary : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _BrushToggleCard extends StatelessWidget {
  const _BrushToggleCard({
    required this.title,
    required this.active,
    required this.enabled,
    required this.onToggle,
  });

  final String title;
  final bool active;
  final bool enabled;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: active ? AppColors.primaryLight : AppColors.surface,
      child: InkWell(
        onTap: enabled ? onToggle : null,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
          child: Column(
            children: [
              Icon(
                Icons.cyclone_rounded,
                size: 30,
                color: active ? AppColors.primary : AppColors.textMuted,
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                !enabled ? 'OFFLINE' : (active ? 'ON' : 'OFF'),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: active ? AppColors.primaryDark : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
