import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/theme/app_theme.dart';
import '../models/robot_telemetry.dart';
import '../providers/robot_provider.dart';
import '../providers/settings_provider.dart';

class CleaningModesScreen extends ConsumerStatefulWidget {
  const CleaningModesScreen({super.key});

  @override
  ConsumerState<CleaningModesScreen> createState() =>
      _CleaningModesScreenState();
}

class _CleaningModesScreenState extends ConsumerState<CleaningModesScreen> {
  late CleaningMode _selected;

  @override
  void initState() {
    super.initState();
    _selected = ref.read(robotProvider).telemetry?.mode ??
        ref.read(settingsProvider).defaultMode;
  }

  @override
  Widget build(BuildContext context) {
    final robotState = ref.watch(robotProvider);
    final isConnected = robotState.isConnected;

    return Scaffold(
      appBar: AppBar(title: const Text('Cleaning Modes')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _ModeOptionCard(
              icon: Icons.home_rounded,
              title: 'Automatic Cleaning',
              description:
                  'Autonomous reactive navigation with obstacle avoidance and dual brushes active.',
              selected: _selected == CleaningMode.auto,
              onTap: () => setState(() => _selected = CleaningMode.auto),
            ),
            const SizedBox(height: 12),
            _ModeOptionCard(
              icon: Icons.gamepad_rounded,
              title: 'Manual Cleaning',
              description:
                  'Drive the robot directly using the Remote Control D-Pad and toggle brushes manually.',
              selected: _selected == CleaningMode.manual,
              onTap: () => setState(() => _selected = CleaningMode.manual),
            ),
            const SizedBox(height: 12),
            _ModeOptionCard(
              icon: Icons.my_location_rounded,
              title: 'Spot Cleaning',
              description:
                  'Focused 2-minute localized cleaning cycle for concentrated spills or high-traffic spots.',
              selected: _selected == CleaningMode.spot,
              onTap: () => setState(() => _selected = CleaningMode.spot),
            ),
            const Spacer(),
            if (!isConnected)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'Connect to your robot to start cleaning in this mode.',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
              ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isConnected
                    ? () {
                        final notifier = ref.read(robotProvider.notifier);
                        if (_selected == CleaningMode.manual) {
                          notifier.setMode(CleaningMode.manual);
                          context.push('/remote');
                        } else {
                          notifier.startCleaning(_selected);
                          context.pop();
                        }
                      }
                    : null,
                child: Text(
                  _selected == CleaningMode.manual
                      ? 'Open Remote Control'
                      : 'Start ${_selected.label} Mode',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeOptionCard extends StatelessWidget {
  const _ModeOptionCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color:
                      selected ? AppColors.primaryLight : AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: selected ? AppColors.primary : AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      description,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected ? AppColors.primary : AppColors.border,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
