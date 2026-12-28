import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../core/constants/app_constants.dart';
import '../models/cleaning_session.dart';
import '../models/robot_telemetry.dart';
import '../services/robot_websocket_service.dart';
import '../services/supabase_sync_service.dart';
import 'history_provider.dart';
import 'settings_provider.dart';

class RobotControllerState {
  const RobotControllerState({
    this.connectionStatus = RobotConnectionStatus.disconnected,
    this.telemetry,
    this.lastError,
    this.latencyMs,
    this.activeSessionId,
    this.activeSessionStartedAt,
    this.activeSessionMode,
  });

  final RobotConnectionStatus connectionStatus;
  final RobotTelemetry? telemetry;
  final String? lastError;
  final int? latencyMs;

  final String? activeSessionId;
  final DateTime? activeSessionStartedAt;
  final CleaningMode? activeSessionMode;

  bool get isConnected => connectionStatus.isConnected;

  RobotControllerState copyWith({
    RobotConnectionStatus? connectionStatus,
    RobotTelemetry? telemetry,
    String? lastError,
    bool clearError = false,
    int? latencyMs,
    String? activeSessionId,
    DateTime? activeSessionStartedAt,
    CleaningMode? activeSessionMode,
    bool clearActiveSession = false,
  }) {
    return RobotControllerState(
      connectionStatus: connectionStatus ?? this.connectionStatus,
      telemetry: telemetry ?? this.telemetry,
      lastError: clearError ? null : (lastError ?? this.lastError),
      latencyMs: latencyMs ?? this.latencyMs,
      activeSessionId:
          clearActiveSession ? null : (activeSessionId ?? this.activeSessionId),
      activeSessionStartedAt: clearActiveSession
          ? null
          : (activeSessionStartedAt ?? this.activeSessionStartedAt),
      activeSessionMode: clearActiveSession
          ? null
          : (activeSessionMode ?? this.activeSessionMode),
    );
  }
}

class RobotNotifier extends StateNotifier<RobotControllerState> {
  RobotNotifier(this._ref) : super(const RobotControllerState()) {
    _ws.onStatusChanged = _handleStatusChanged;
    _ws.onTelemetry = _handleTelemetry;
    _ws.onRobotError = _handleRobotError;
    _ws.onLatencyUpdated = (ms) => state = state.copyWith(latencyMs: ms);
  }

  final Ref _ref;
  final RobotWebSocketService _ws = RobotWebSocketService();
  final Uuid _uuid = const Uuid();
  Timer? _manualKeepaliveTimer;

  Future<void> connect() async {
    final settings = _ref.read(settingsProvider);
    state = state.copyWith(clearError: true);
    await _ws.connect(
      settings.wsUrl,
      autoReconnect: settings.autoReconnect,
    );
  }

  Future<void> disconnect() async {
    stopManualHold();
    _finalizeActiveSessionIfAny(SessionStatus.interruptedDisconnect);
    await _ws.disconnect();
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  void startCleaning([CleaningMode? mode]) {
    final settings = _ref.read(settingsProvider);
    final targetMode = mode ?? settings.defaultMode;
    if (targetMode == CleaningMode.manual) {
      setMode(CleaningMode.manual);
      return;
    }

    _ws.sendCommand({
      'type': 'start',
      'mode': targetMode.wireValue,
    });

    if (state.activeSessionId == null) {
      state = state.copyWith(
        activeSessionId: _uuid.v4(),
        activeSessionStartedAt: DateTime.now(),
        activeSessionMode: targetMode,
      );
    }
  }

  void pauseCleaning() {
    _ws.sendCommand({'type': 'pause'});
  }

  void stopCleaning() {
    stopManualHold();
    _ws.sendCommand({'type': 'stop'});
    _finalizeActiveSessionIfAny(SessionStatus.stoppedByUser);
  }

  void setMode(CleaningMode mode) {
    stopManualHold();
    _ws.sendCommand({
      'type': 'set_mode',
      'mode': mode.wireValue,
    });
    if (mode == CleaningMode.manual && state.activeSessionId == null) {
      state = state.copyWith(
        activeSessionId: _uuid.v4(),
        activeSessionStartedAt: DateTime.now(),
        activeSessionMode: CleaningMode.manual,
      );
    }
  }

  void startManualHold(MoveDirection dir) {
    if (dir == MoveDirection.stop) {
      stopManualHold();
      return;
    }
    final settings = _ref.read(settingsProvider);
    // Ensure robot is in manual mode before sending drive commands
    if (state.telemetry?.state != RobotActivityState.manual) {
      setMode(CleaningMode.manual);
    }

    void sendMove() {
      _ws.sendCommand({
        'type': 'move',
        'dir': dir.wireValue,
        'speed': settings.defaultSpeed,
      });
    }

    sendMove();
    _manualKeepaliveTimer?.cancel();
    _manualKeepaliveTimer = Timer.periodic(
      AppConstants.manualKeepaliveInterval,
      (_) => sendMove(),
    );
  }

  void stopManualHold() {
    _manualKeepaliveTimer?.cancel();
    _manualKeepaliveTimer = null;
    _ws.sendCommand({'type': 'move', 'dir': 'stop', 'speed': 0});
  }

  void setBrushes({required bool brush1, required bool brush2}) {
    _ws.sendCommand({
      'type': 'set_brushes',
      'brush1': brush1,
      'brush2': brush2,
    });
  }

  void emergencyStop() {
    stopManualHold();
    _ws.sendCommand({'type': 'estop'});
    _finalizeActiveSessionIfAny(SessionStatus.interruptedEstop);
    SupabaseSyncService.instance.logRobotEvent(
      eventType: 'emergency_stop',
      severity: 'critical',
      message: 'Emergency stop triggered from mobile app',
    );
  }

  void resetEmergencyStop() {
    _ws.sendCommand({'type': 'reset_estop'});
  }

  void pushRuntimeConfig({
    required int obstacleThresholdCm,
    required int manualTimeoutMs,
    required int defaultSpeed,
  }) {
    _ws.sendCommand({
      'type': 'set_config',
      'obstacleThresholdCm': obstacleThresholdCm,
      'manualTimeoutMs': manualTimeoutMs,
      'defaultSpeed': defaultSpeed,
    });
  }

  void _handleStatusChanged(RobotConnectionStatus status, String? error) {
    state = state.copyWith(
      connectionStatus: status,
      lastError: error,
      clearError: error == null,
    );
    if (status == RobotConnectionStatus.disconnected ||
        status == RobotConnectionStatus.error) {
      _manualKeepaliveTimer?.cancel();
    }
  }

  void _handleTelemetry(RobotTelemetry telemetry) {
    final prevState = state.telemetry?.state;
    state = state.copyWith(telemetry: telemetry);

    // Detect autonomous Spot completion or safety faults from firmware
    if (prevState == RobotActivityState.cleaningSpot &&
        telemetry.state == RobotActivityState.idle) {
      _finalizeActiveSessionIfAny(SessionStatus.completed);
    } else if (telemetry.state == RobotActivityState.fault &&
        prevState != RobotActivityState.fault) {
      _finalizeActiveSessionIfAny(SessionStatus.interruptedFault);
      SupabaseSyncService.instance.logRobotEvent(
        eventType: 'robot_fault',
        severity: 'critical',
        message: telemetry.faultReason ?? 'Safety fault reported by robot',
      );
    } else if (telemetry.state == RobotActivityState.emergencyStop &&
        prevState != RobotActivityState.emergencyStop) {
      _finalizeActiveSessionIfAny(SessionStatus.interruptedEstop);
    }
  }

  void _handleRobotError(String code, String message) {
    state = state.copyWith(lastError: '$code: $message');
  }

  void _finalizeActiveSessionIfAny(SessionStatus status) {
    final id = state.activeSessionId;
    final startedAt = state.activeSessionStartedAt;
    final mode = state.activeSessionMode;
    if (id == null || startedAt == null || mode == null) return;

    final endedAt = DateTime.now();
    final durationSec = endedAt.difference(startedAt).inSeconds;
    state = state.copyWith(clearActiveSession: true);

    if (durationSec < 2) return; // Ignore accidental instant taps

    final settings = _ref.read(settingsProvider);
    final session = CleaningSession(
      id: id,
      robotName: settings.robotName,
      mode: mode,
      status: status,
      startedAt: startedAt,
      endedAt: endedAt,
      durationSeconds: durationSec,
    );
    _ref.read(historyProvider.notifier).recordSession(session);
  }

  @override
  void dispose() {
    _manualKeepaliveTimer?.cancel();
    _ws.dispose();
    super.dispose();
  }
}

final robotProvider =
    StateNotifierProvider<RobotNotifier, RobotControllerState>((ref) {
  return RobotNotifier(ref);
});
