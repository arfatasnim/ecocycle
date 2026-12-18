import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ecocycle_app/app.dart';
import 'package:ecocycle_app/services/api_service.dart';
import 'package:ecocycle_app/services/auth_service.dart';
import 'package:ecocycle_app/services/preferences_service.dart';

void main() {
  setUp(() async {
    ApiService.skipLiveNetwork = true;
    SharedPreferences.setMockInitialValues({});
    await PreferencesService().init();
    await AuthService().logout();
  });

  testWidgets('Full EcoCycle demo flow: Login, Tab switching, and Logout confirmation',
      (WidgetTester tester) async {
    // 1. Load the app
    await tester.pumpWidget(const EcoCycleApp());
    await tester.pumpAndSettle();

    // Verify Login Screen
    expect(find.text('EcoCycle'), findsOneWidget);
    expect(find.text('Sign In to EcoCycle'), findsOneWidget);

    // Tap Login button
    await tester.tap(find.text('Sign In to EcoCycle'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    // Verify we landed on Home Screen with personalized greeting
    expect(find.text('Categories'), findsOneWidget);
    expect(find.text('Featured Finds'), findsOneWidget);
    expect(find.text('Recently Added'), findsOneWidget);

    // Verify BottomNavigationBar contains 5 items
    final navBarFinder = find.byType(BottomNavigationBar);
    expect(navBarFinder, findsOneWidget);

    Finder navItem(String label) =>
        find.descendant(of: navBarFinder, matching: find.text(label));

    expect(navItem('Home'), findsOneWidget);
    expect(navItem('Explore'), findsOneWidget);
    expect(navItem('Wishlist'), findsOneWidget);
    expect(navItem('My Items'), findsOneWidget);
    expect(navItem('Profile'), findsOneWidget);

    // 2. Switch to Explore Tab
    await tester.tap(navItem('Explore'));
    await tester.pumpAndSettle();
    expect(find.text('Explore Circular Marketplace'), findsOneWidget);
    expect(find.text('Free Donations'), findsOneWidget);

    // 3. Switch to Wishlist Tab
    await tester.tap(navItem('Wishlist'));
    await tester.pumpAndSettle();
    expect(find.text('My Wishlist'), findsOneWidget);

    // 4. Switch to My Items Tab
    await tester.tap(navItem('My Items'));
    await tester.pumpAndSettle();
    expect(find.text('My Items & Exchanges'), findsOneWidget);
    expect(find.text('My Listings'), findsOneWidget);
    expect(find.text('My Exchanges'), findsOneWidget);
    expect(find.text('Add New Item'), findsOneWidget);

    // 5. Switch to Profile Tab
    await tester.tap(navItem('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Eco Profile & Impact'), findsOneWidget);
    expect(find.text('Eco Points'), findsOneWidget);
    expect(find.text('Listed Items'), findsOneWidget);
    expect(find.text('Log Out of EcoCycle'), findsOneWidget);

    // 6. Test Logout confirmation dialog
    final logoutBtn = find.text('Log Out of EcoCycle');
    await tester.ensureVisible(logoutBtn);
    await tester.pumpAndSettle();
    await tester.tap(logoutBtn);
    await tester.pumpAndSettle();
    expect(
      find.text('Are you sure you want to log out of EcoCycle? Your saved login session will be cleared.'),
      findsOneWidget,
    );
    expect(find.text('Confirm Logout'), findsOneWidget);

    // Tap Confirm Logout
    await tester.tap(find.text('Confirm Logout'));
    await tester.pumpAndSettle();

    // Verify returned to Login Screen
    expect(find.text('EcoCycle'), findsOneWidget);
    expect(find.text('Sign In to EcoCycle'), findsOneWidget);
  });
}
