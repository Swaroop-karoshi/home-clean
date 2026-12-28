import '../core/constants/app_constants.dart';
import 'robot_telemetry.dart';

class AppSettings {
  const AppSettings({
    this.robotName = AppConstants.defaultRobotName,
    this.robotIp = AppConstants.defaultRobotIp,
    this.wsPort = AppConstants.defaultWsPort,
    this.autoReconnect = true,
    this.defaultMode = CleaningMode.auto,
    this.defaultBrush1 = true,
    this.defaultBrush2 = true,
    this.obstacleThresholdCm = AppConstants.defaultObstacleThresholdCm,
    this.manualTimeoutMs = AppConstants.defaultManualTimeoutMs,
    this.defaultSpeed = AppConstants.defaultDriveSpeed,
    this.onboardingCompleted = false,
  });

  final String robotName;
  final String robotIp;
  final int wsPort;
  final bool autoReconnect;
  final CleaningMode defaultMode;
  final bool defaultBrush1;
  final bool defaultBrush2;
  final int obstacleThresholdCm;
  final int manualTimeoutMs;
  final int defaultSpeed;
  final bool onboardingCompleted;

  String get wsUrl => 'ws://$robotIp:$wsPort/ws';

  AppSettings copyWith({
    String? robotName,
    String? robotIp,
    int? wsPort,
    bool? autoReconnect,
    CleaningMode? defaultMode,
    bool? defaultBrush1,
    bool? defaultBrush2,
    int? obstacleThresholdCm,
    int? manualTimeoutMs,
    int? defaultSpeed,
    bool? onboardingCompleted,
  }) {
    return AppSettings(
      robotName: robotName ?? this.robotName,
      robotIp: robotIp ?? this.robotIp,
      wsPort: wsPort ?? this.wsPort,
      autoReconnect: autoReconnect ?? this.autoReconnect,
      defaultMode: defaultMode ?? this.defaultMode,
      defaultBrush1: defaultBrush1 ?? this.defaultBrush1,
      defaultBrush2: defaultBrush2 ?? this.defaultBrush2,
      obstacleThresholdCm: obstacleThresholdCm ?? this.obstacleThresholdCm,
      manualTimeoutMs: manualTimeoutMs ?? this.manualTimeoutMs,
      defaultSpeed: defaultSpeed ?? this.defaultSpeed,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }
}
