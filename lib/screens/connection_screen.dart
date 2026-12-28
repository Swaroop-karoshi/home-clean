import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/app_theme.dart';
import '../providers/robot_provider.dart';
import '../providers/settings_provider.dart';
import '../services/robot_websocket_service.dart';
import '../widgets/connection_pill.dart';

class ConnectionScreen extends ConsumerStatefulWidget {
  const ConnectionScreen({super.key});

  @override
  ConsumerState<ConnectionScreen> createState() => _ConnectionScreenState();
}

class _ConnectionScreenState extends ConsumerState<ConnectionScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _ipController;
  late final TextEditingController _portController;
  late bool _autoReconnect;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsProvider);
    _ipController = TextEditingController(text: settings.robotIp);
    _portController = TextEditingController(text: settings.wsPort.toString());
    _autoReconnect = settings.autoReconnect;
  }

  @override
  void dispose() {
    _ipController.dispose();
    _portController.dispose();
    super.dispose();
  }

  Future<void> _saveAndConnect() async {
    if (!_formKey.currentState!.validate()) return;
    final ip = _ipController.text.trim();
    final port = int.parse(_portController.text.trim());
    await ref.read(settingsProvider.notifier).setConnection(
          ip: ip,
          port: port,
          autoReconnect: _autoReconnect,
        );
    await ref.read(robotProvider.notifier).connect();
  }

  String? _validateIp(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter robot IP address';
    final parts = text.split('.');
    if (parts.length != 4) return 'Enter a valid IPv4 address (e.g. 192.168.1.100)';
    for (final p in parts) {
      final n = int.tryParse(p);
      if (n == null || n < 0 || n > 255) {
        return 'Each octet must be 0-255';
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final robotState = ref.watch(robotProvider);
    final isConnected = robotState.isConnected;
    final isBusy =
        robotState.connectionStatus == RobotConnectionStatus.connecting ||
            robotState.connectionStatus == RobotConnectionStatus.reconnecting;
    final telemetry = robotState.telemetry;

    return Scaffold(
      appBar: AppBar(title: const Text('Robot Connection')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Connection Status',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      ConnectionPill(status: robotState.connectionStatus),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _InfoRow(
                    label: 'WebSocket Endpoint',
                    value:
                        'ws://${_ipController.text.trim()}:${_portController.text.trim()}/ws',
                  ),
                  _InfoRow(
                    label: 'Firmware Version',
                    value: isConnected && telemetry != null
                        ? 'v${telemetry.fwVersion}'
                        : 'Unavailable',
                  ),
                  _InfoRow(
                    label: 'Ping Latency',
                    value: isConnected && robotState.latencyMs != null
                        ? '${robotState.latencyMs} ms'
                        : '--',
                  ),
                  _InfoRow(
                    label: 'Wi-Fi Signal (RSSI)',
                    value: isConnected && telemetry != null && telemetry.wifiRssi != 0
                        ? '${telemetry.wifiRssi} dBm'
                        : '--',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Local Wi-Fi Configuration',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Real-time control runs directly over your local Wi-Fi network without internet or cloud dependency.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _ipController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Robot IP Address',
                        hintText: '192.168.1.100',
                        prefixIcon: Icon(Icons.router_outlined),
                      ),
                      validator: _validateIp,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _portController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'WebSocket Port',
                        hintText: '81',
                        prefixIcon: Icon(Icons.settings_ethernet_rounded),
                      ),
                      validator: (v) {
                        final n = int.tryParse(v?.trim() ?? '');
                        if (n == null || n < 1 || n > 65535) {
                          return 'Enter a valid port (1-65535)';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Auto-Reconnect'),
                      subtitle: const Text(
                        'Automatically retry if local Wi-Fi drops',
                        style: TextStyle(fontSize: 12.5),
                      ),
                      value: _autoReconnect,
                      onChanged: (val) => setState(() => _autoReconnect = val),
                    ),
                    const SizedBox(height: 12),
                    if (robotState.lastError != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.dangerLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          robotState.lastError!,
                          style: const TextStyle(
                            color: Color(0xFF991B1B),
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: isBusy ? null : _saveAndConnect,
                            icon: isBusy
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.link_rounded),
                            label: Text(isConnected ? 'Reconnect' : 'Connect'),
                          ),
                        ),
                        if (isConnected) ...[
                          const SizedBox(width: 12),
                          OutlinedButton.icon(
                            onPressed: () =>
                                ref.read(robotProvider.notifier).disconnect(),
                            icon: const Icon(Icons.link_off_rounded),
                            label: const Text('Disconnect'),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Quick Setup Tip',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'If your ESP32 could not join your home router, it starts a fallback hotspot named "HomeClean-Robot" with IP 192.168.4.1 on port 81.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
