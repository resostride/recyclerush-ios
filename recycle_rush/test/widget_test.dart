// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:recycle_rush/main.dart';
import 'package:recycle_rush/screens/settings_screen.dart';
import 'package:flutter/material.dart';

void main() {
  testWidgets('App loads splash screen', (WidgetTester tester) async {
    await tester.pumpWidget(const RecycleRushApp());
    expect(find.byType(RecycleRushApp), findsOneWidget);
  });

  testWidgets('Settings sign out redirects to login screen', (
    WidgetTester tester,
  ) async {
    var signOutCalled = false;

    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          isAuthenticatedOverride: true,
          enablePremiumLoading: false,
          enableHaptics: false,
          onSignOut: () async {
            signOutCalled = true;
          },
          signOutDestinationBuilder: (_) => const _LoginStubScreen(),
        ),
      ),
    );

    expect(find.byKey(const ValueKey('signOutButton')), findsOneWidget);

    final button = tester.widget<ElevatedButton>(
      find.byKey(const ValueKey('signOutButton')),
    );
    button.onPressed!.call();
    await tester.pumpAndSettle();

    expect(signOutCalled, isTrue);
    expect(find.byType(_LoginStubScreen), findsOneWidget);
    expect(find.text('SIGN OUT'), findsNothing);
  });
}

class _LoginStubScreen extends StatelessWidget {
  const _LoginStubScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('Logged out')),
    );
  }
}
