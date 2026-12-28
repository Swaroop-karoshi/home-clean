import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_constants.dart';
import '../models/app_settings.dart';
import '../models/cleaning_session.dart';
import '../models/robot_telemetry.dart';

class PreferencesService {
  PreferencesService(this._prefs);

  final SharedPreferences _prefs;

  static const _kRobotName = 'robot_name';
  static const _kRobotIp = 'robot_ip';
  static const _kWsPort = 'ws_port';
  static const _kAutoReconnect = 'auto_reconnect';
  static const _kDefaultMode = 'default_mode';
  static const _kDefaultBrush1 = 'default_brush1';
  static const _kDefaultBrush2 = 'default_brush2';
  static const _kObstacleThreshold = 'obstacle_threshold_cm';
  static const _kManualTimeout = 'manual_timeout_ms';
  static const _kDefaultSpeed = 'default_speed';
  static const _kOnboardingCompleted = 'onboarding_completed';
  static const _kLocalSessions = 'local_cleaning_sessions';

  AppSettings loadSettings() {
    return AppSettings(
      robotName: _prefs.getString(_kRobotName) ?? AppConstants.defaultRobotName,
      robotIp: _prefs.getString(_kRobotIp) ?? AppConstants.defaultRobotIp,
      wsPort: _prefs.getInt(_kWsPort) ?? AppConstants.defaultWsPort,
      autoReconnect: _prefs.getBool(_kAutoReconnect) ?? true,
      defaultMode: CleaningMode.fromWire(_prefs.getString(_kDefaultMode)),
      defaultBrush1: _prefs.getBool(_kDefaultBrush1) ?? true,
      defaultBrush2: _prefs.getBool(_kDefaultBrush2) ?? true,
      obstacleThresholdCm:
          _prefs.getInt(_kObstacleThreshold) ?? AppConstants.defaultObstacleThresholdCm,
      manualTimeoutMs:
          _prefs.getInt(_kManualTimeout) ?? AppConstants.defaultManualTimeoutMs,
      defaultSpeed: _prefs.getInt(_kDefaultSpeed) ?? AppConstants.defaultDriveSpeed,
      onboardingCompleted: _prefs.getBool(_kOnboardingCompleted) ?? false,
    );
  }

  Future<void> saveSettings(AppSettings settings) async {
    await _prefs.setString(_kRobotName, settings.robotName);
    await _prefs.setString(_kRobotIp, settings.robotIp);
    await _prefs.setInt(_kWsPort, settings.wsPort);
    await _prefs.setBool(_kAutoReconnect, settings.autoReconnect);
    await _prefs.setString(_kDefaultMode, settings.defaultMode.wireValue);
    await _prefs.setBool(_kDefaultBrush1, settings.defaultBrush1);
    await _prefs.setBool(_kDefaultBrush2, settings.defaultBrush2);
    await _prefs.setInt(_kObstacleThreshold, settings.obstacleThresholdCm);
    await _prefs.setInt(_kManualTimeout, settings.manualTimeoutMs);
    await _prefs.setInt(_kDefaultSpeed, settings.defaultSpeed);
    await _prefs.setBool(_kOnboardingCompleted, settings.onboardingCompleted);
  }

  List<CleaningSession> loadLocalSessions() {
    final raw = _prefs.getString(_kLocalSessions);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(CleaningSession.fromLocalJson)
          .toList()
        ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveLocalSessions(List<CleaningSession> sessions) async {
    final encoded = jsonEncode(sessions.map((s) => s.toLocalJson()).toList());
    await _prefs.setString(_kLocalSessions, encoded);
  }
}
