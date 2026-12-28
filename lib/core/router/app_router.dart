import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/settings_provider.dart';
import '../../screens/analytics_screen.dart';
import '../../screens/cleaning_history_screen.dart';
import '../../screens/cleaning_modes_screen.dart';
import '../../screens/connection_screen.dart';
import '../../screens/dashboard_screen.dart';
import '../../screens/onboarding_screen.dart';
import '../../screens/remote_control_screen.dart';
import '../../screens/sensor_monitor_screen.dart';
import '../../screens/settings_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final onboardingDone =
      ref.read(settingsProvider).onboardingCompleted;

  return GoRouter(
    initialLocation: onboardingDone ? '/dashboard' : '/onboarding',
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (_, _) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/dashboard',
        builder: (_, _) => const DashboardScreen(),
      ),
      GoRoute(
        path: '/connection',
        builder: (_, _) => const ConnectionScreen(),
      ),
      GoRoute(
        path: '/remote',
        builder: (_, _) => const RemoteControlScreen(),
      ),
      GoRoute(
        path: '/sensors',
        builder: (_, _) => const SensorMonitorScreen(),
      ),
      GoRoute(
        path: '/modes',
        builder: (_, _) => const CleaningModesScreen(),
      ),
      GoRoute(
        path: '/history',
        builder: (_, _) => const CleaningHistoryScreen(),
      ),
      GoRoute(
        path: '/analytics',
        builder: (_, _) => const AnalyticsScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (_, _) => const SettingsScreen(),
      ),
    ],
  );
});
