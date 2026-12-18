import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_constants.dart';
import 'preferences_service.dart';

/// Service Layer for Supabase Backend-as-a-Service (BaaS)
/// Manages Supabase client initialization, authentication (sign up, sign in, sign out),
/// session persistence, and PostgreSQL database CRUD operations with Row Level Security.
class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  SupabaseClient? _client;
  bool _isInitialized = false;

  /// True if Supabase client has been successfully initialized
  bool get isInitialized => _isInitialized && _client != null;

  /// The active Supabase client instance (or null if unconfigured/in demo mode)
  SupabaseClient? get client => _client;

  /// Safe accessor throwing friendly error if client is used without initialization
  SupabaseClient get requiredClient {
    if (_client == null) {
      throw const AuthException(
        'Supabase is not initialized. Please configure valid credentials in supabase_constants.dart.',
      );
    }
    return _client!;
  }

  // ==========================================
  // 1. INITIALIZATION
  // ==========================================

  /// Initializes the Supabase SDK before the Flutter app runs.
  /// Called once from main() before runApp().
  Future<void> initialize() async {
    if (!SupabaseConstants.isConfigured) {
      if (kDebugMode) {
        print('SupabaseService: Supabase is not configured. Running in Demo Mode.');
      }
      return;
    }

    try {
      await Supabase.initialize(
        url: SupabaseConstants.supabaseUrl,
        // ignore: deprecated_member_use
        anonKey: SupabaseConstants.supabaseAnonKey,
        authOptions: const FlutterAuthClientOptions(
          authFlowType: AuthFlowType.pkce,
        ),
      );
      _client = Supabase.instance.client;
      _isInitialized = true;
      if (kDebugMode) {
        print('SupabaseService: Initialized successfully with ${SupabaseConstants.supabaseUrl}');
      }
    } catch (e) {
      _isInitialized = false;
      _client = null;
      if (kDebugMode) {
        print('SupabaseService: Initialization failed ($e). Operating in Demo Mode.');
      }
    }
  }

  /// Connect or re-initialize with provided credentials at runtime
  Future<bool> reinitialize({String? url, String? anonKey}) async {
    if (url != null) {
      await PreferencesService().setCustomSupabaseUrl(url.trim());
    }
    if (anonKey != null) {
      await PreferencesService().setCustomSupabaseKey(anonKey.trim());
    }

    if (!SupabaseConstants.isConfigured) {
      _isInitialized = false;
      _client = null;
      return false;
    }

    try {
      await Supabase.initialize(
        url: SupabaseConstants.supabaseUrl,
        // ignore: deprecated_member_use
        anonKey: SupabaseConstants.supabaseAnonKey,
        authOptions: const FlutterAuthClientOptions(
          authFlowType: AuthFlowType.pkce,
        ),
      );
      _client = Supabase.instance.client;
      _isInitialized = true;
      return true;
    } catch (_) {
      try {
        _client = Supabase.instance.client;
        _isInitialized = _client != null;
        return _isInitialized;
      } catch (_) {
        _isInitialized = false;
        _client = null;
        return false;
      }
    }
  }

  // ==========================================
  // 2. AUTHENTICATION PROPERTIES
  // ==========================================

  /// Current authenticated user (or null)
  User? get currentUser {
    if (!_isInitialized || _client == null) return null;
    return _client!.auth.currentUser;
  }

  /// Current session (or null)
  Session? get currentSession {
    if (!_isInitialized || _client == null) return null;
    return _client!.auth.currentSession;
  }

  /// Current authenticated user's email
  String? get currentUserEmail => currentUser?.email;

  /// Current authenticated user's UUID
  String? get currentUserId => currentUser?.id;

  /// True if there is an active authenticated Supabase session
  bool get isAuthenticated {
    if (!_isInitialized || _client == null) return false;
    return _client!.auth.currentUser != null;
  }

  /// Stream of authentication state changes (SIGNED_IN, SIGNED_OUT, TOKEN_REFRESHED)
  Stream<AuthState>? get authStateChanges {
    if (!_isInitialized || _client == null) return null;
    return _client!.auth.onAuthStateChange;
  }

  // ==========================================
  // 3. AUTHENTICATION ACTIONS
  // ==========================================

  /// Registers a new user with email and password in Supabase Authentication.
  /// Handles validation, duplicate emails, and creates metadata for the user profile.
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    Map<String, dynamic>? data,
  }) async {
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty) {
      throw const AuthException('Email address cannot be empty.');
    }
    if (password.length < 6) {
      throw const AuthException('Password must be at least 6 characters long.');
    }

    try {
      final response = await requiredClient.auth.signUp(
        email: cleanEmail,
        password: password,
        data: data,
      );

      // If user was created, also insert or update profile row
      if (response.user != null && data != null) {
        try {
          await upsertProfile({
            'id': response.user!.id,
            'email': cleanEmail,
            'name': data['name'] ?? 'Eco Member',
            'bio': 'Passionate about zero-waste living and circular reuse. 🌱',
            'eco_points': 100,
            'carbon_saved_kg': 5.0,
          });
        } catch (_) {
          // Profile trigger in DB may handle this automatically
        }
      }

      return response;
    } on AuthException catch (e) {
      throw AuthException(_formatAuthErrorMessage(e.message));
    } catch (e) {
      throw AuthException('Registration failed: ${e.toString()}');
    }
  }

  /// Authenticates an existing user using email and password.
  Future<AuthResponse> signInWithPassword({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty) {
      throw const AuthException('Please enter your email address.');
    }
    if (password.isEmpty) {
      throw const AuthException('Please enter your password.');
    }

    try {
      final response = await requiredClient.auth.signInWithPassword(
        email: cleanEmail,
        password: password,
      );
      return response;
    } on AuthException catch (e) {
      throw AuthException(_formatAuthErrorMessage(e.message));
    } catch (e) {
      throw AuthException('Login failed: ${e.toString()}');
    }
  }

  /// Signs the user out of Supabase Auth and clears the persistent session.
  Future<void> signOut() async {
    if (!_isInitialized || _client == null) return;
    try {
      await _client!.auth.signOut();
    } catch (e) {
      if (kDebugMode) {
        print('SupabaseService: Error during signOut ($e)');
      }
    }
  }

  // ==========================================
  // 4. DATABASE OPERATIONS (PostgreSQL + RLS)
  // ==========================================

  // --- Profiles Table ---

  /// Retrieve profile for a given user ID
  Future<Map<String, dynamic>?> getProfile(String userId) async {
    if (!_isInitialized || _client == null) return null;
    try {
      final data = await _client!
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();
      return data;
    } catch (e) {
      if (kDebugMode) {
        print('SupabaseService.getProfile error: $e');
      }
      return null;
    }
  }

  /// Upsert (insert or update) user profile
  Future<void> upsertProfile(Map<String, dynamic> profileData) async {
    if (!_isInitialized || _client == null) return;
    profileData['updated_at'] = DateTime.now().toIso8601String();
    await _client!.from('profiles').upsert(profileData);
  }

  // --- Products Table ---

  /// Retrieve all marketplace products
  Future<List<Map<String, dynamic>>> getProducts() async {
    if (!_isInitialized || _client == null) return [];
    try {
      final data = await _client!
          .from('products')
          .select()
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      if (kDebugMode) {
        print('SupabaseService.getProducts error: $e');
      }
      return [];
    }
  }

  /// Create a new product listing (enforces auth.uid() = user_id via RLS)
  Future<Map<String, dynamic>?> insertProduct(Map<String, dynamic> productData) async {
    if (!_isInitialized || _client == null) return null;
    final uid = currentUserId;
    if (uid != null) {
      productData['user_id'] = uid;
    }
    final response = await _client!
        .from('products')
        .insert(productData)
        .select()
        .single();
    return response;
  }

  /// Update an existing product (enforces RLS ownership)
  Future<void> updateProduct(String productId, Map<String, dynamic> updates) async {
    if (!_isInitialized || _client == null) return;
    await _client!
        .from('products')
        .update(updates)
        .eq('id', productId);
  }

  /// Delete a product (enforces RLS ownership)
  Future<void> deleteProduct(String productId) async {
    if (!_isInitialized || _client == null) return;
    await _client!
        .from('products')
        .delete()
        .eq('id', productId);
  }

  // --- Favorites / Wishlist Table ---

  /// Retrieve favorite product IDs for a user
  Future<List<String>> getFavoriteProductIds(String userId) async {
    if (!_isInitialized || _client == null) return [];
    try {
      final data = await _client!
          .from('favorites')
          .select('product_id')
          .eq('user_id', userId);
      return (data as List).map((row) => row['product_id'].toString()).toList();
    } catch (e) {
      return [];
    }
  }

  /// Add a product to favorites
  Future<void> addFavorite(String productId) async {
    final uid = currentUserId;
    if (!_isInitialized || _client == null || uid == null) return;
    await _client!.from('favorites').upsert({
      'user_id': uid,
      'product_id': productId,
    });
  }

  /// Remove a product from favorites
  Future<void> removeFavorite(String productId) async {
    final uid = currentUserId;
    if (!_isInitialized || _client == null || uid == null) return;
    await _client!
        .from('favorites')
        .delete()
        .eq('user_id', uid)
        .eq('product_id', productId);
  }

  // --- Exchange Requests Table ---

  /// Retrieve exchange requests for the user (as requester or listing owner)
  Future<List<Map<String, dynamic>>> getExchangeRequests() async {
    if (!_isInitialized || _client == null) return [];
    try {
      final data = await _client!
          .from('exchange_requests')
          .select()
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      return [];
    }
  }

  /// Create an exchange request
  Future<Map<String, dynamic>?> insertExchangeRequest(Map<String, dynamic> requestData) async {
    if (!_isInitialized || _client == null) return null;
    final uid = currentUserId;
    if (uid != null) {
      requestData['requester_id'] = uid;
    }
    final response = await _client!
        .from('exchange_requests')
        .insert(requestData)
        .select()
        .single();
    return response;
  }

  // ==========================================
  // 5. HELPER: FRIENDLY ERROR FORMATTING
  // ==========================================

  static String _formatAuthErrorMessage(String rawMessage) {
    final lower = rawMessage.toLowerCase();
    if (lower.contains('rate limit') || lower.contains('too many requests')) {
      return 'Email rate limit reached. Please wait a few minutes, or disable "Confirm email" in Supabase Dashboard (Authentication > Providers > Email).';
    }
    if (lower.contains('invalid login credentials') ||
        lower.contains('invalid_credentials')) {
      return 'Incorrect email or password. Please try again.';
    }
    if (lower.contains('user already registered') ||
        lower.contains('already exists')) {
      return 'An account with this email already exists. Please log in.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Please verify your email address before logging in (check your inbox).';
    }
    if (lower.contains('password should be at least')) {
      return 'Password must be at least 6 characters long.';
    }
    if (lower.contains('network') || lower.contains('socket') || lower.contains('connection')) {
      return 'Cannot reach Supabase. Please check your internet connection.';
    }
    return rawMessage;
  }

  // ==========================================
  // 6. LIVE CONNECTION DIAGNOSTICS & PING TEST
  // ==========================================

  /// Tests live connection to Supabase and returns a diagnostic status report.
  Future<SupabaseConnectionDiagnostics> checkConnectionStatus() async {
    if (!SupabaseConstants.isConfigured) {
      return const SupabaseConnectionDiagnostics(
        isConfigured: false,
        isInitialized: false,
        isOnline: false,
        statusSummary: 'Demo Mode (Unconfigured)',
        detailedMessage:
            'Supabase credentials have not been configured in lib/config/supabase_constants.dart.\n\n'
            'The application is actively operating in Demo Mode using the REST API (JSONPlaceholder) and local SharedPreferences persistence.',
        urlDisplay: 'Using placeholder credentials',
      );
    }

    if (!_isInitialized || _client == null) {
      return SupabaseConnectionDiagnostics(
        isConfigured: true,
        isInitialized: false,
        isOnline: false,
        statusSummary: 'Initialization Failed',
        detailedMessage:
            'Supabase credentials are present, but SDK initialization did not complete.\nPlease check your Project URL and anon key.',
        urlDisplay: SupabaseConstants.supabaseUrl,
      );
    }

    final stopwatch = Stopwatch()..start();
    try {
      // Ping PostgreSQL database
      await _client!.from('profiles').select('id').limit(1);
      stopwatch.stop();

      return SupabaseConnectionDiagnostics(
        isConfigured: true,
        isInitialized: true,
        isOnline: true,
        latencyMs: stopwatch.elapsedMilliseconds,
        statusSummary: 'Connected to Supabase Cloud',
        detailedMessage:
            'Successfully connected to your Supabase PostgreSQL cloud database! (Response time: ${stopwatch.elapsedMilliseconds} ms)',
        urlDisplay: SupabaseConstants.supabaseUrl,
      );
    } on PostgrestException catch (e) {
      stopwatch.stop();
      // Server reached, even if table is not yet created
      return SupabaseConnectionDiagnostics(
        isConfigured: true,
        isInitialized: true,
        isOnline: true,
        latencyMs: stopwatch.elapsedMilliseconds,
        statusSummary: 'Connected to Supabase Server',
        detailedMessage:
            'Supabase server responded (${e.message}).\nMake sure to run supabase_schema.sql in your Supabase SQL Editor.',
        urlDisplay: SupabaseConstants.supabaseUrl,
      );
    } catch (e) {
      stopwatch.stop();
      return SupabaseConnectionDiagnostics(
        isConfigured: true,
        isInitialized: true,
        isOnline: false,
        latencyMs: stopwatch.elapsedMilliseconds,
        statusSummary: 'Server Unreachable',
        detailedMessage:
            'Could not reach Supabase server. Please verify your internet connection.\nDetails: $e',
        urlDisplay: SupabaseConstants.supabaseUrl,
      );
    }
  }
}

/// Diagnostic report containing details of the Supabase connection test.
class SupabaseConnectionDiagnostics {
  final bool isConfigured;
  final bool isInitialized;
  final bool isOnline;
  final String statusSummary;
  final String detailedMessage;
  final int? latencyMs;
  final String urlDisplay;

  const SupabaseConnectionDiagnostics({
    required this.isConfigured,
    required this.isInitialized,
    required this.isOnline,
    required this.statusSummary,
    required this.detailedMessage,
    this.latencyMs,
    required this.urlDisplay,
  });
}
