import 'robot_telemetry.dart';

enum SessionStatus {
  completed,
  stoppedByUser,
  interruptedEstop,
  interruptedFault,
  interruptedDisconnect;

  String get wireValue {
    switch (this) {
      case SessionStatus.completed:
        return 'completed';
      case SessionStatus.stoppedByUser:
        return 'stopped_by_user';
      case SessionStatus.interruptedEstop:
        return 'interrupted_estop';
      case SessionStatus.interruptedFault:
        return 'interrupted_fault';
      case SessionStatus.interruptedDisconnect:
        return 'interrupted_disconnect';
    }
  }

  String get label {
    switch (this) {
      case SessionStatus.completed:
        return 'Completed';
      case SessionStatus.stoppedByUser:
        return 'Stopped by User';
      case SessionStatus.interruptedEstop:
        return 'Emergency Stopped';
      case SessionStatus.interruptedFault:
        return 'Safety Fault';
      case SessionStatus.interruptedDisconnect:
        return 'Disconnected';
    }
  }

  static SessionStatus fromWire(String? value) {
    switch (value) {
      case 'completed':
        return SessionStatus.completed;
      case 'stopped_by_user':
        return SessionStatus.stoppedByUser;
      case 'interrupted_estop':
        return SessionStatus.interruptedEstop;
      case 'interrupted_fault':
        return SessionStatus.interruptedFault;
      case 'interrupted_disconnect':
        return SessionStatus.interruptedDisconnect;
      default:
        return SessionStatus.completed;
    }
  }
}

class CleaningSession {
  const CleaningSession({
    required this.id,
    required this.robotName,
    required this.mode,
    required this.status,
    required this.startedAt,
    required this.endedAt,
    required this.durationSeconds,
    this.synced = false,
    this.notes,
  });

  final String id;
  final String robotName;
  final CleaningMode mode;
  final SessionStatus status;
  final DateTime startedAt;
  final DateTime endedAt;
  final int durationSeconds;
  final bool synced;
  final String? notes;

  CleaningSession copyWith({bool? synced}) {
    return CleaningSession(
      id: id,
      robotName: robotName,
      mode: mode,
      status: status,
      startedAt: startedAt,
      endedAt: endedAt,
      durationSeconds: durationSeconds,
      synced: synced ?? this.synced,
      notes: notes,
    );
  }

  Map<String, dynamic> toLocalJson() => {
    'id': id,
    'robotName': robotName,
    'mode': mode.wireValue,
    'status': status.wireValue,
    'startedAt': startedAt.toIso8601String(),
    'endedAt': endedAt.toIso8601String(),
    'durationSeconds': durationSeconds,
    'synced': synced,
    'notes': notes,
  };

  factory CleaningSession.fromLocalJson(Map<String, dynamic> json) {
    return CleaningSession(
      id: json['id'] as String,
      robotName: json['robotName'] as String? ?? 'HomeClean Bot',
      mode: CleaningMode.fromWire(json['mode'] as String?),
      status: SessionStatus.fromWire(json['status'] as String?),
      startedAt: DateTime.parse(json['startedAt'] as String),
      endedAt: DateTime.parse(json['endedAt'] as String),
      durationSeconds: (json['durationSeconds'] as num).toInt(),
      synced: json['synced'] as bool? ?? false,
      notes: json['notes'] as String?,
    );
  }

  Map<String, dynamic> toSupabaseRow(String userId) => {
    'id': id,
    'user_id': userId,
    'robot_name': robotName,
    'mode': mode.wireValue,
    'status': status.wireValue,
    'started_at': startedAt.toUtc().toIso8601String(),
    'ended_at': endedAt.toUtc().toIso8601String(),
    'duration_seconds': durationSeconds,
    'notes': notes,
  };

  factory CleaningSession.fromSupabaseRow(Map<String, dynamic> row) {
    return CleaningSession(
      id: row['id'] as String,
      robotName: row['robot_name'] as String? ?? 'HomeClean Bot',
      mode: CleaningMode.fromWire(row['mode'] as String?),
      status: SessionStatus.fromWire(row['status'] as String?),
      startedAt: DateTime.parse(row['started_at'] as String).toLocal(),
      endedAt: DateTime.parse(row['ended_at'] as String).toLocal(),
      durationSeconds: (row['duration_seconds'] as num).toInt(),
      synced: true,
      notes: row['notes'] as String?,
    );
  }
}
