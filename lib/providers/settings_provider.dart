import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/app_settings.dart';
import '../models/robot_telemetry.dart';
import '../services/preferences_service.dart';

final preferencesServiceProvider = Provider<PreferencesService>((ref) {
  throw UnimplementedError('preferencesServiceProvider must be overridden');
});

class SettingsNotifier extends StateNotifier<AppSettings> {
  SettingsNotifier(this._prefs) : super(_prefs.loadSettings());

  final PreferencesService _prefs;

  Future<void> update(AppSettings next) async {
    state = next;
    await _prefs.saveSettings(next);
  }

  Future<void> setRobotName(String name) =>
      update(state.copyWith(robotName: name.trim()));

  Future<void> setConnection({
    required String ip,
    required int port,
    required bool autoReconnect,
  }) =>
      update(
        state.copyWith(
          robotIp: ip.trim(),
          wsPort: port,
          autoReconnect: autoReconnect,
        ),
      );

  Future<void> setDefaultMode(CleaningMode mode) =>
      update(state.copyWith(defaultMode: mode));

  Future<void> setDefaultBrushes({required bool brush1, required bool brush2}) =>
      update(state.copyWith(defaultBrush1: brush1, defaultBrush2: brush2));

  Future<void> setSafetyConfig({
    required int obstacleThresholdCm,
    required int manualTimeoutMs,
    required int defaultSpeed,
  }) =>
      update(
        state.copyWith(
          obstacleThresholdCm: obstacleThresholdCm,
          manualTimeoutMs: manualTimeoutMs,
          defaultSpeed: defaultSpeed,
        ),
      );

  Future<void> completeOnboarding() =>
      update(state.copyWith(onboardingCompleted: true));
}

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, AppSettings>((ref) {
  final prefs = ref.watch(preferencesServiceProvider);
  return SettingsNotifier(prefs);
});
