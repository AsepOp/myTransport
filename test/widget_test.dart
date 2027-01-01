import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_transport/main.dart';
import 'package:my_transport/screens/profile_screen.dart';
import 'package:my_transport/services/demo_backend_service.dart';

void main() {
  testWidgets('Login validation prevents invalid submission and demo login opens Home', (
    WidgetTester tester,
  ) async {
    final demoBackend = DemoBackendService();
    addTearDown(demoBackend.dispose);

    await tester.pumpWidget(MyTransportApp(backend: demoBackend));

    // SplashScreen appears first, then transitions to CardOnboardingScreen.
    expect(find.text('myTransport'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    // Proceed from onboarding to LoginScreen.
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    // T02: Invalid login form triggers validation feedback.
    await tester.tap(find.widgetWithText(FilledButton, 'Login'));
    await tester.pumpAndSettle();
    expect(find.text('Email address is required.'), findsOneWidget);
    expect(find.text('Password is required.'), findsOneWidget);

    // T03: Valid demo credentials sign in and navigate to Home Dashboard.
    await tester.tap(find.text('Fill Demo Credentials'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Login'));
    await tester.pumpAndSettle();

    expect(find.text('Live Buses'), findsOneWidget);
    expect(find.text('View all (4)'), findsOneWidget);
    expect(find.byTooltip('Routes'), findsOneWidget);

    // T04: Navigate to Routes tab and verify dynamic route catalog list.
    await tester.tap(find.byIcon(Icons.directions_bus_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Route Catalog'), findsOneWidget);
    expect(find.textContaining('Kampus (UMT)'), findsOneWidget);

    // T05: Navigate to Profile tab, toggle Dark/Light theme, and scroll to Logout.
    await tester.tap(find.byIcon(Icons.person_outline_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OLED Dark Theme'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('profile_logout_button')),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ProfileScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Logout'), findsOneWidget);
  });
}
