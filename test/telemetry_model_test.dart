import 'package:flutter_test/flutter_test.dart';
import 'package:homeclean/models/cleaning_session.dart';
import 'package:homeclean/models/robot_telemetry.dart';

void main() {
  group('RobotTelemetry.fromJson', () {
    test('parses valid telemetry with honest batterySupported=false', () {
      final telemetry = RobotTelemetry.fromJson({
        'type': 'telemetry',
        'fwVersion': '1.0.0',
        'uptimeMs': 12000,
        'state': 'CLEANING_AUTO',
        'mode': 'auto',
        'estop': false,
        'faultReason': null,
        'batterySupported': false,
        'batteryPercent': null,
        'brushes': {'brush1': true, 'brush2': false},
        'sensors': {
          'frontCm': 42.5,
          'frontOk': true,
          'leftCm': 78.0,
          'leftOk': true,
          'rightCm': null,
          'rightOk': false,
          'irObstacle': false,
          'irOk': true,
        },
        'session': {'active': true, 'mode': 'auto', 'elapsedSec': 95},
        'config': {
          'obstacleThresholdCm': 25,
          'manualTimeoutMs': 600,
          'defaultSpeed': 185,
        },
        'wifiRssi': -54,
      });

      expect(telemetry.fwVersion, '1.0.0');
      expect(telemetry.state, RobotActivityState.cleaningAuto);
      expect(telemetry.state.isCleaning, isTrue);
      expect(telemetry.batterySupported, isFalse);
      expect(telemetry.batteryPercent, isNull);
      expect(telemetry.brushes.brush1, isTrue);
      expect(telemetry.brushes.brush2, isFalse);
      expect(telemetry.sensors.frontCm, 42.5);
      expect(telemetry.sensors.rightOk, isFalse);
      expect(telemetry.sensors.allHealthy, isFalse);
      expect(telemetry.session.elapsedSec, 95);
    });

    test('parses EMERGENCY_STOP and FAULT states', () {
      final estop = RobotTelemetry.fromJson({'state': 'EMERGENCY_STOP', 'estop': true});
      expect(estop.state, RobotActivityState.emergencyStop);
      expect(estop.estop, isTrue);

      final fault = RobotTelemetry.fromJson({
        'state': 'FAULT',
        'faultReason': 'Front ultrasonic sensor failure/timeout',
      });
      expect(fault.state, RobotActivityState.fault);
      expect(fault.faultReason, 'Front ultrasonic sensor failure/timeout');
    });
  });

  group('CleaningSession serialization', () {
    test('roundtrips local JSON and Supabase row', () {
      final start = DateTime.utc(2026, 12, 28, 10, 0, 0);
      final end = DateTime.utc(2026, 12, 28, 10, 28, 0);
      final session = CleaningSession(
        id: 'session-123',
        robotName: 'HomeClean Bot',
        mode: CleaningMode.spot,
        status: SessionStatus.completed,
        startedAt: start,
        endedAt: end,
        durationSeconds: 1680,
      );

      final local = CleaningSession.fromLocalJson(session.toLocalJson());
      expect(local.id, 'session-123');
      expect(local.mode, CleaningMode.spot);
      expect(local.status, SessionStatus.completed);
      expect(local.durationSeconds, 1680);

      final supaRow = session.toSupabaseRow('user-abc');
      expect(supaRow['user_id'], 'user-abc');
      final fromSupa = CleaningSession.fromSupabaseRow(supaRow);
      expect(fromSupa.synced, isTrue);
      expect(fromSupa.mode, CleaningMode.spot);
    });
  });
}
