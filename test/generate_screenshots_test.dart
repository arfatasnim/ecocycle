import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ecocycle_app/data/sample_products.dart';
import 'package:ecocycle_app/screens/auth/login_screen.dart';
import 'package:ecocycle_app/screens/auth/registration_screen.dart';
import 'package:ecocycle_app/screens/home/home_screen.dart';
import 'package:ecocycle_app/screens/products/add_edit_product_screen.dart';
import 'package:ecocycle_app/screens/products/product_details_screen.dart';
import 'package:ecocycle_app/services/auth_service.dart';
import 'package:ecocycle_app/utils/app_theme.dart';

Future<void> captureScreen(WidgetTester tester, String filename) async {
  await tester.runAsync(() async {
    final boundaryFinder = find.byKey(const Key('screenshot_boundary'));
    final boundary = tester.renderObject<RenderRepaintBoundary>(boundaryFinder);
    final ui.Image image = await boundary.toImage(pixelRatio: 1.5);
    final ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData != null) {
      final buffer = byteData.buffer.asUint8List();
      final file = File('screenshots/$filename');
      file.parent.createSync(recursive: true);
      file.writeAsBytesSync(buffer);
    }
  });
}

Widget wrapWithApp({required Widget child}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.lightTheme,
    home: RepaintBoundary(
      key: const Key('screenshot_boundary'),
      child: child,
    ),
  );
}

void main() {
  testWidgets('Generate all 10 required screenshots for EcoCycle',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412 * 2.0, 900 * 2.0);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    // 1. Login Screen
    AuthService().logout();
    await tester.pumpWidget(wrapWithApp(child: const LoginScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await captureScreen(tester, '1_login_screen.png');

    // 2. Registration Screen
    await tester.pumpWidget(wrapWithApp(child: const RegistrationScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await captureScreen(tester, '2_registration_screen.png');

    // Authenticate demo user inside runAsync
    await tester.runAsync(() async {
      await AuthService().login(
        email: AuthService.demoEmail,
        password: AuthService.demoPassword,
      );
    });

    // 3. Home Tab
    await tester.pumpWidget(wrapWithApp(child: const HomeScreen(initialIndex: 0)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await captureScreen(tester, '3_home_tab.png');

    // 4. Explore Tab
    await tester.pumpWidget(wrapWithApp(child: const HomeScreen(initialIndex: 1)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await captureScreen(tester, '4_explore_tab.png');

    // 5. Product Details Screen
    final sampleProd = initialSampleProducts.first;
    await tester.pumpWidget(wrapWithApp(
      child: ProductDetailsScreen(product: sampleProd),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await captureScreen(tester, '5_product_details_screen.png');

    // 6. Wishlist Tab
    await tester.pumpWidget(wrapWithApp(child: const HomeScreen(initialIndex: 2)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await captureScreen(tester, '6_wishlist_tab.png');

    // 7. My Items Tab
    await tester.pumpWidget(wrapWithApp(child: const HomeScreen(initialIndex: 3)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await captureScreen(tester, '7_my_items_tab.png');

    // 8. Add/Edit Product Screen
    await tester.pumpWidget(wrapWithApp(child: const AddEditProductScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await captureScreen(tester, '8_add_edit_product_screen.png');

    // 9. Profile Tab
    await tester.pumpWidget(wrapWithApp(child: const HomeScreen(initialIndex: 4)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await captureScreen(tester, '9_profile_tab.png');

    // 10. Logout Confirmation Dialog
    final logoutBtn = find.text('Log Out of EcoCycle');
    await tester.ensureVisible(logoutBtn);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(logoutBtn);
    await tester.pump(const Duration(milliseconds: 300));
    await captureScreen(tester, '10_logout_confirmation_dialog.png');
  });
}
