import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../core/constants/app_constants.dart';
import '../models/robot_telemetry.dart';

enum RobotConnectionStatus {
  disconnected,
  connecting,
  connected,
  reconnecting,
  error;

  bool get isConnected => this == RobotConnectionStatus.connected;

  String get label {
    switch (this) {
      case RobotConnectionStatus.disconnected:
        return 'Disconnected';
      case RobotConnectionStatus.connecting:
        return 'Connecting...';
      case RobotConnectionStatus.connected:
        return 'Connected';
      case RobotConnectionStatus.reconnecting:
        return 'Reconnecting...';
      case RobotConnectionStatus.error:
        return 'Connection Failed';
    }
  }
}

class RobotWebSocketService {
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _heartbeatTimer;
  Timer? _reconnectTimer;

  String? _currentUrl;
  bool _manualDisconnect = false;
  bool _autoReconnect = true;
  int _lastPingSentMs = 0;

  void Function(RobotConnectionStatus status, String? error)? onStatusChanged;
  void Function(RobotTelemetry telemetry)? onTelemetry;
  void Function(String code, String message)? onRobotError;
  void Function(int latencyMs)? onLatencyUpdated;

  Future<void> connect(
    String url, {
    bool autoReconnect = true,
    bool isReconnectAttempt = false,
  }) async {
    _currentUrl = url;
    _autoReconnect = autoReconnect;
    _manualDisconnect = false;
    _reconnectTimer?.cancel();

    await _closeSocketOnly();
    onStatusChanged?.call(
      isReconnectAttempt
          ? RobotConnectionStatus.reconnecting
          : RobotConnectionStatus.connecting,
      null,
    );

    try {
      final uri = Uri.parse(url);
      final channel = WebSocketChannel.connect(uri);
      _channel = channel;

      await channel.ready.timeout(AppConstants.wsConnectTimeout);

      onStatusChanged?.call(RobotConnectionStatus.connected, null);
      _startHeartbeat();
      sendCommand({'type': 'get_status'});

      _subscription = channel.stream.listen(
        _handleMessage,
        onError: (Object err) {
          _handleDisconnect('WebSocket error: $err');
        },
        onDone: () {
          _handleDisconnect('Connection closed by robot');
        },
        cancelOnError: true,
      );
    } catch (e) {
      await _closeSocketOnly();
      _handleDisconnect('Unable to reach $url ($e)');
    }
  }

  Future<void> disconnect() async {
    _manualDisconnect = true;
    _reconnectTimer?.cancel();
    _heartbeatTimer?.cancel();
    await _closeSocketOnly();
    onStatusChanged?.call(RobotConnectionStatus.disconnected, null);
  }

  bool sendCommand(Map<String, dynamic> payload) {
    final ch = _channel;
    if (ch == null) return false;
    try {
      ch.sink.add(jsonEncode(payload));
      return true;
    } catch (_) {
      return false;
    }
  }

  void _handleMessage(dynamic raw) {
    if (raw is! String) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;
      final type = decoded['type'] as String?;
      if (type == 'telemetry') {
        onTelemetry?.call(RobotTelemetry.fromJson(decoded));
      } else if (type == 'pong') {
        if (_lastPingSentMs > 0) {
          final rtt = DateTime.now().millisecondsSinceEpoch - _lastPingSentMs;
          onLatencyUpdated?.call(rtt.clamp(0, 9999));
        }
      } else if (type == 'error') {
        onRobotError?.call(
          decoded['code'] as String? ?? 'ERROR',
          decoded['message'] as String? ?? 'Unknown robot error',
        );
      }
    } catch (_) {
      // Ignore malformed frames safely
    }
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(AppConstants.wsHeartbeatInterval, (_) {
      _lastPingSentMs = DateTime.now().millisecondsSinceEpoch;
      sendCommand({'type': 'ping', 'ts': _lastPingSentMs});
    });
  }

  void _handleDisconnect(String reason) {
    _heartbeatTimer?.cancel();
    _subscription?.cancel();
    _subscription = null;
    _channel = null;

    if (_manualDisconnect) {
      onStatusChanged?.call(RobotConnectionStatus.disconnected, null);
      return;
    }

    onStatusChanged?.call(RobotConnectionStatus.error, reason);

    if (_autoReconnect && _currentUrl != null) {
      _reconnectTimer?.cancel();
      _reconnectTimer = Timer(AppConstants.wsReconnectDelay, () {
        if (!_manualDisconnect && _currentUrl != null) {
          connect(
            _currentUrl!,
            autoReconnect: _autoReconnect,
            isReconnectAttempt: true,
          );
        }
      });
    }
  }

  Future<void> _closeSocketOnly() async {
    _heartbeatTimer?.cancel();
    await _subscription?.cancel();
    _subscription = null;
    await _channel?.sink.close();
    _channel = null;
  }

  void dispose() {
    _manualDisconnect = true;
    _reconnectTimer?.cancel();
    _heartbeatTimer?.cancel();
    _subscription?.cancel();
    _channel?.sink.close();
  }
}
