enum RobotActivityState {
  idle,
  cleaningAuto,
  cleaningSpot,
  manual,
  paused,
  emergencyStop,
  fault,
  unknown;

  static RobotActivityState fromWire(String? value) {
    switch (value) {
      case 'IDLE':
        return RobotActivityState.idle;
      case 'CLEANING_AUTO':
        return RobotActivityState.cleaningAuto;
      case 'CLEANING_SPOT':
        return RobotActivityState.cleaningSpot;
      case 'MANUAL':
        return RobotActivityState.manual;
      case 'PAUSED':
        return RobotActivityState.paused;
      case 'EMERGENCY_STOP':
        return RobotActivityState.emergencyStop;
      case 'FAULT':
        return RobotActivityState.fault;
      default:
        return RobotActivityState.unknown;
    }
  }

  String get label {
    switch (this) {
      case RobotActivityState.idle:
        return 'Ready to Clean';
      case RobotActivityState.cleaningAuto:
        return 'Auto Cleaning';
      case RobotActivityState.cleaningSpot:
        return 'Spot Cleaning';
      case RobotActivityState.manual:
        return 'Manual Control';
      case RobotActivityState.paused:
        return 'Paused';
      case RobotActivityState.emergencyStop:
        return 'Emergency Stopped';
      case RobotActivityState.fault:
        return 'Safety Fault';
      case RobotActivityState.unknown:
        return 'Unknown';
    }
  }

  bool get isCleaning =>
      this == RobotActivityState.cleaningAuto ||
      this == RobotActivityState.cleaningSpot;
}

enum CleaningMode {
  auto,
  manual,
  spot;

  static CleaningMode fromWire(String? value) {
    switch (value) {
      case 'manual':
        return CleaningMode.manual;
      case 'spot':
        return CleaningMode.spot;
      case 'auto':
      default:
        return CleaningMode.auto;
    }
  }

  String get wireValue => name;

  String get label {
    switch (this) {
      case CleaningMode.auto:
        return 'Automatic';
      case CleaningMode.manual:
        return 'Manual';
      case CleaningMode.spot:
        return 'Spot';
    }
  }
}

enum MoveDirection {
  stop,
  forward,
  backward,
  left,
  right;

  String get wireValue => name;
}

class SensorTelemetry {
  const SensorTelemetry({
    this.frontCm,
    required this.frontOk,
    this.leftCm,
    required this.leftOk,
    this.rightCm,
    required this.rightOk,
    required this.irObstacle,
    required this.irOk,
  });

  final double? frontCm;
  final bool frontOk;
  final double? leftCm;
  final bool leftOk;
  final double? rightCm;
  final bool rightOk;
  final bool irObstacle;
  final bool irOk;

  factory SensorTelemetry.fromJson(Map<String, dynamic> json) {
    return SensorTelemetry(
      frontCm: (json['frontCm'] as num?)?.toDouble(),
      frontOk: json['frontOk'] as bool? ?? false,
      leftCm: (json['leftCm'] as num?)?.toDouble(),
      leftOk: json['leftOk'] as bool? ?? false,
      rightCm: (json['rightCm'] as num?)?.toDouble(),
      rightOk: json['rightOk'] as bool? ?? false,
      irObstacle: json['irObstacle'] as bool? ?? false,
      irOk: json['irOk'] as bool? ?? false,
    );
  }

  bool get allHealthy => frontOk && leftOk && rightOk && irOk;
}

class BrushTelemetry {
  const BrushTelemetry({required this.brush1, required this.brush2});

  final bool brush1;
  final bool brush2;

  factory BrushTelemetry.fromJson(Map<String, dynamic> json) {
    return BrushTelemetry(
      brush1: json['brush1'] as bool? ?? false,
      brush2: json['brush2'] as bool? ?? false,
    );
  }
}

class SessionTelemetry {
  const SessionTelemetry({
    required this.active,
    required this.mode,
    required this.elapsedSec,
  });

  final bool active;
  final CleaningMode mode;
  final int elapsedSec;

  factory SessionTelemetry.fromJson(Map<String, dynamic> json) {
    return SessionTelemetry(
      active: json['active'] as bool? ?? false,
      mode: CleaningMode.fromWire(json['mode'] as String?),
      elapsedSec: (json['elapsedSec'] as num?)?.toInt() ?? 0,
    );
  }
}

class RobotRuntimeConfig {
  const RobotRuntimeConfig({
    required this.obstacleThresholdCm,
    required this.manualTimeoutMs,
    required this.defaultSpeed,
  });

  final int obstacleThresholdCm;
  final int manualTimeoutMs;
  final int defaultSpeed;

  factory RobotRuntimeConfig.fromJson(Map<String, dynamic> json) {
    return RobotRuntimeConfig(
      obstacleThresholdCm: (json['obstacleThresholdCm'] as num?)?.toInt() ?? 25,
      manualTimeoutMs: (json['manualTimeoutMs'] as num?)?.toInt() ?? 600,
      defaultSpeed: (json['defaultSpeed'] as num?)?.toInt() ?? 185,
    );
  }
}

class RobotTelemetry {
  const RobotTelemetry({
    required this.fwVersion,
    required this.uptimeMs,
    required this.state,
    required this.mode,
    required this.estop,
    this.faultReason,
    required this.batterySupported,
    this.batteryPercent,
    required this.brushes,
    required this.sensors,
    required this.session,
    required this.config,
    required this.wifiRssi,
    required this.receivedAt,
  });

  final String fwVersion;
  final int uptimeMs;
  final RobotActivityState state;
  final CleaningMode mode;
  final bool estop;
  final String? faultReason;
  final bool batterySupported;
  final int? batteryPercent;
  final BrushTelemetry brushes;
  final SensorTelemetry sensors;
  final SessionTelemetry session;
  final RobotRuntimeConfig config;
  final int wifiRssi;
  final DateTime receivedAt;

  factory RobotTelemetry.fromJson(Map<String, dynamic> json) {
    return RobotTelemetry(
      fwVersion: json['fwVersion'] as String? ?? 'unknown',
      uptimeMs: (json['uptimeMs'] as num?)?.toInt() ?? 0,
      state: RobotActivityState.fromWire(json['state'] as String?),
      mode: CleaningMode.fromWire(json['mode'] as String?),
      estop: json['estop'] as bool? ?? false,
      faultReason: json['faultReason'] as String?,
      batterySupported: json['batterySupported'] as bool? ?? false,
      batteryPercent: (json['batteryPercent'] as num?)?.toInt(),
      brushes: BrushTelemetry.fromJson(
        (json['brushes'] as Map<String, dynamic>?) ?? const {},
      ),
      sensors: SensorTelemetry.fromJson(
        (json['sensors'] as Map<String, dynamic>?) ?? const {},
      ),
      session: SessionTelemetry.fromJson(
        (json['session'] as Map<String, dynamic>?) ?? const {},
      ),
      config: RobotRuntimeConfig.fromJson(
        (json['config'] as Map<String, dynamic>?) ?? const {},
      ),
      wifiRssi: (json['wifiRssi'] as num?)?.toInt() ?? 0,
      receivedAt: DateTime.now(),
    );
  }
}
