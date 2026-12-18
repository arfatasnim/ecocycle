import 'package:flutter/material.dart';
import 'navigation/app_routes.dart';
import 'services/preferences_service.dart';
import 'services/supabase_service.dart';
import 'utils/app_theme.dart';

/// EcoCycleApp is the root configuration widget for the EcoCycle Flutter application.
/// It restores previous login session state (Supabase Auth or saved session) upon app launch.
class EcoCycleApp extends StatelessWidget {
  const EcoCycleApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Session restoration / Hydration
    final bool hasActiveSession =
        SupabaseService().isAuthenticated || PreferencesService().hasSession;

    return MaterialApp(
      title: 'EcoCycle',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: hasActiveSession ? AppRoutes.home : AppRoutes.login,
      onGenerateRoute: AppRoutes.onGenerateRoute,
    );
  }
}
