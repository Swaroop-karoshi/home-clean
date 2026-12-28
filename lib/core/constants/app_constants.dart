class AppConstants {
  static const String appName = 'HomeClean';
  static const String appTagline = 'A Smarter Way to Clean.';
  static const String appVersion = '1.0.0';

  static const String defaultRobotName = 'HomeClean Bot';
  static const String defaultRobotIp = '192.168.1.100';
  static const int defaultWsPort = 81;

  static const int defaultObstacleThresholdCm = 25;
  static const int defaultManualTimeoutMs = 600;
  static const int defaultDriveSpeed = 185;

  static const Duration wsConnectTimeout = Duration(seconds: 6);
  static const Duration wsHeartbeatInterval = Duration(seconds: 3);
  static const Duration wsReconnectDelay = Duration(seconds: 4);
  static const Duration manualKeepaliveInterval = Duration(milliseconds: 220);

  // Provided at build/run time via --dart-define
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
