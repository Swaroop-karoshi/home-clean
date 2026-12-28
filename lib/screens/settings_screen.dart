import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../models/robot_telemetry.dart';
import '../providers/robot_provider.dart';
import '../providers/settings_provider.dart';
import '../services/supabase_sync_service.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  Future<void> _editRobotName(String currentName) async {
    final ctrl = TextEditingController(text: currentName);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Robot Name'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'HomeClean Bot'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result != null && result.trim().isNotEmpty) {
      await ref.read(settingsProvider.notifier).setRobotName(result);
    }
  }

  Future<void> _showCloudAuthDialog() async {
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    bool isSignUp = false;
    String? errorMsg;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isSignUp ? 'Create Cloud Account' : 'Sign In to Supabase'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: passCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password'),
              ),
              if (errorMsg != null) ...[
                const SizedBox(height: 10),
                Text(
                  errorMsg!,
                  style: const TextStyle(color: AppColors.danger, fontSize: 12),
                ),
              ],
              TextButton(
                onPressed: () => setDialogState(() => isSignUp = !isSignUp),
                child: Text(
                  isSignUp
                      ? 'Already have an account? Sign In'
                      : 'Need an account? Sign Up',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  final supa = SupabaseSyncService.instance;
                  if (isSignUp) {
                    await supa.signUpWithEmail(
                      emailCtrl.text.trim(),
                      passCtrl.text,
                    );
                  } else {
                    await supa.signInWithEmail(
                      emailCtrl.text.trim(),
                      passCtrl.text,
                    );
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) setState(() {});
                } catch (e) {
                  setDialogState(() => errorMsg = e.toString());
                }
              },
              child: Text(isSignUp ? 'Sign Up' : 'Sign In'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final robotState = ref.watch(robotProvider);
    final isConnected = robotState.isConnected;
    final supa = SupabaseSyncService.instance;
    final user = supa.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const _SectionTitle('Robot Settings'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.smart_toy_outlined),
                  title: const Text('Robot Name'),
                  subtitle: Text(settings.robotName),
                  trailing: const Icon(Icons.edit_outlined, size: 18),
                  onTap: () => _editRobotName(settings.robotName),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.wifi_rounded),
                  title: const Text('IP Address & Port'),
                  subtitle: Text('${settings.robotIp}:${settings.wsPort}'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/connection'),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          const _SectionTitle('Cleaning Preferences'),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.cleaning_services_outlined),
                    title: const Text('Default Mode'),
                    trailing: DropdownButton<CleaningMode>(
                      value: settings.defaultMode,
                      underline: const SizedBox.shrink(),
                      onChanged: (val) {
                        if (val != null) {
                          ref
                              .read(settingsProvider.notifier)
                              .setDefaultMode(val);
                        }
                      },
                      items: CleaningMode.values
                          .map(
                            (m) => DropdownMenuItem(
                              value: m,
                              child: Text(m.label),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Obstacle Stop Distance',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            Text('${settings.obstacleThresholdCm} cm'),
                          ],
                        ),
                        Slider(
                          min: 10,
                          max: 60,
                          divisions: 10,
                          value: settings.obstacleThresholdCm
                              .clamp(10, 60)
                              .toDouble(),
                          onChanged: (v) => ref
                              .read(settingsProvider.notifier)
                              .setSafetyConfig(
                                obstacleThresholdCm: v.round(),
                                manualTimeoutMs: settings.manualTimeoutMs,
                                defaultSpeed: settings.defaultSpeed,
                              ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Manual Dead-Man Timeout',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            Text('${settings.manualTimeoutMs} ms'),
                          ],
                        ),
                        Slider(
                          min: 200,
                          max: 1500,
                          divisions: 13,
                          value: settings.manualTimeoutMs
                              .clamp(200, 1500)
                              .toDouble(),
                          onChanged: (v) => ref
                              .read(settingsProvider.notifier)
                              .setSafetyConfig(
                                obstacleThresholdCm:
                                    settings.obstacleThresholdCm,
                                manualTimeoutMs: v.round(),
                                defaultSpeed: settings.defaultSpeed,
                              ),
                        ),
                        if (isConnected)
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: () {
                                ref
                                    .read(robotProvider.notifier)
                                    .pushRuntimeConfig(
                                      obstacleThresholdCm:
                                          settings.obstacleThresholdCm,
                                      manualTimeoutMs: settings.manualTimeoutMs,
                                      defaultSpeed: settings.defaultSpeed,
                                    );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Safety config sent to robot'),
                                  ),
                                );
                              },
                              child: const Text('Apply Config to Robot'),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),
          const _SectionTitle('Safety & Cloud'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.emergency_outlined,
                    color: AppColors.danger,
                  ),
                  title: const Text('Emergency Stop Latch'),
                  subtitle: Text(
                    robotState.telemetry?.estop == true
                        ? 'Active — Tap to clear'
                        : 'Inactive',
                  ),
                  trailing: robotState.telemetry?.estop == true
                      ? TextButton(
                          onPressed: () => ref
                              .read(robotProvider.notifier)
                              .resetEmergencyStop(),
                          child: const Text('Reset'),
                        )
                      : null,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.cloud_outlined),
                  title: const Text('Supabase Cloud Sync'),
                  subtitle: Text(
                    !supa.isAvailable
                        ? 'Local-only mode (no Supabase keys configured)'
                        : (user == null
                            ? 'Not signed in'
                            : 'Signed in as ${user.email ?? user.id}'),
                  ),
                  trailing: !supa.isAvailable
                      ? null
                      : TextButton(
                          onPressed: () async {
                            if (user == null) {
                              await _showCloudAuthDialog();
                            } else {
                              await supa.signOut();
                              if (mounted) setState(() {});
                            }
                          },
                          child: Text(user == null ? 'Sign In' : 'Sign Out'),
                        ),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.info_outline_rounded),
                  title: Text('About HomeClean'),
                  subtitle: Text('Version ${AppConstants.appVersion}'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}
