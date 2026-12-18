import '../services/preferences_service.dart';

/// Supabase Configuration Constants for EcoCycle
///
/// Contains the project connection credentials for Supabase Backend-as-a-Service.
/// IMPORTANT SECURITY RULES:
/// 1. Only use the anon/public key in this client application.
/// 2. NEVER expose the `service_role` key or database password in Flutter code.
/// 3. Row Level Security (RLS) is enabled on all tables in Supabase.
class SupabaseConstants {
  SupabaseConstants._();

  static const String _defaultUrl = 'https://vyxmkbolwprfssxpswyr.supabase.co';
  static const String _defaultKey = 'sb_publishable_v-dnE92he6UwMTzrK7fPdw_1KSbKe8I';

  /// Supabase Project URL
  /// Configured here in code or customized at runtime via in-app inspector.
  static String get supabaseUrl {
    final custom = PreferencesService().getCustomSupabaseUrl();
    if (custom != null && custom.isNotEmpty) return custom;
    return _defaultUrl;
  }

  /// Supabase Anon (Public) Key
  /// Configured here in code or customized at runtime via in-app inspector.
  static String get supabaseAnonKey {
    final custom = PreferencesService().getCustomSupabaseKey();
    if (custom != null && custom.isNotEmpty) return custom;
    return _defaultKey;
  }

  /// Returns true only when valid, non-placeholder credentials have been configured.
  /// When false, EcoCycle operates in resilient Demo Mode so the app remains usable.
  static bool get isConfigured {
    final url = supabaseUrl.trim();
    final key = supabaseAnonKey.trim();

    final hasValidUrl = url.isNotEmpty &&
        !url.contains('YOUR_SUPABASE') &&
        url.startsWith('https://');

    final hasValidKey = key.isNotEmpty &&
        !key.contains('YOUR_SUPABASE');

    return hasValidUrl && hasValidKey;
  }
}

