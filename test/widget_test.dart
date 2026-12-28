import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:homeclean/main.dart';
import 'package:homeclean/providers/settings_provider.dart';
import 'package:homeclean/services/preferences_service.dart';

void main() {
  testWidgets('Onboarding skips to Dashboard and shows honest offline state',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          preferencesServiceProvider.overrideWithValue(PreferencesService(prefs)),
        ],
        child: const HomeCleanApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Smart Cleaning'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.text('Robot Offline'), findsOneWidget);
    expect(find.text('Disconnected'), findsOneWidget);
    expect(find.text('Connect to Robot'), findsOneWidget);
  });
}
