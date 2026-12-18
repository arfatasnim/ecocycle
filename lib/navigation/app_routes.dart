import 'package:flutter/material.dart';
import '../models/product.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/registration_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/products/add_edit_product_screen.dart';
import '../screens/products/product_details_screen.dart';

/// AppRoutes defines named route identifiers and centralized route generation.
class AppRoutes {
  static const String login = '/login';
  static const String registration = '/registration';
  static const String home = '/home';
  static const String productDetails = '/product-details';
  static const String addEditProduct = '/add-edit-product';

  /// Central route generator with smooth page transitions
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case login:
        return _buildRoute(const LoginScreen(), settings);

      case registration:
        return _buildRoute(const RegistrationScreen(), settings);

      case home:
        final initialTab = settings.arguments is int ? settings.arguments as int : 0;
        return _buildRoute(HomeScreen(initialIndex: initialTab), settings);

      case productDetails:
        if (settings.arguments is Product) {
          final product = settings.arguments as Product;
          return _buildRoute(ProductDetailsScreen(product: product), settings);
        }
        return _errorRoute('Missing product for details');

      case addEditProduct:
        final productToEdit =
            settings.arguments is Product ? settings.arguments as Product : null;
        return _buildRoute(
          AddEditProductScreen(productToEdit: productToEdit),
          settings,
        );

      default:
        return _buildRoute(const LoginScreen(), settings);
    }
  }

  static PageRouteBuilder _buildRoute(Widget page, RouteSettings settings) {
    return PageRouteBuilder(
      settings: settings,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const begin = Offset(0.04, 0.0);
        const end = Offset.zero;
        final curve = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        final tween = Tween(begin: begin, end: end);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: tween.animate(curve),
            child: child,
          ),
        );
      },
      transitionDuration: const Duration(milliseconds: 250),
    );
  }

  static Route<dynamic> _errorRoute(String message) {
    return MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Error')),
        body: Center(
          child: Text(
            message,
            style: const TextStyle(fontSize: 16),
          ),
        ),
      ),
    );
  }
}
