import 'package:flutter/material.dart';
import 'app.dart';
import 'config/supabase_constants.dart';
import 'services/preferences_service.dart';
import 'services/supabase_service.dart';

/// EcoCycle Application Entry Point
/// Follows the Supabase Lab & Local Persistence initialization sequence:
/// 1. WidgetsFlutterBinding.ensureInitialized()
/// 2. await PreferencesService().init()
/// 3. await SupabaseService().initialize()
/// 4. runApp()
void main() async {
  // Step 1: Ensure Flutter engine binding is fully ready
  WidgetsFlutterBinding.ensureInitialized();

  // Step 2: Initialize local persistence service prior to building widgets
  await PreferencesService().init();

  // Step 3: Initialize Supabase BaaS if configured (or safe demo fallback)
  if (SupabaseConstants.isConfigured) {
    await SupabaseService().initialize();
  }

  // Step 4: Run root application widget
  runApp(const EcoCycleApp());
}
