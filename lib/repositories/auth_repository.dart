import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/preferences_service.dart';
import '../services/supabase_service.dart';

/// Layer 3: AuthRepository
/// Single source of truth for authentication and profile state.
/// Seamlessly integrates Supabase Authentication & PostgreSQL profiles,
/// while providing resilient Demo Mode fallback when Supabase credentials
/// are unconfigured or when offline.
class AuthRepository {
  final ApiService _apiService;
  final PreferencesService _prefsService;
  final SupabaseService _supabaseService;

  static final AuthRepository _instance = AuthRepository._internal();
  factory AuthRepository({
    ApiService? apiService,
    PreferencesService? preferencesService,
    SupabaseService? supabaseService,
  }) {
    if (apiService != null || preferencesService != null || supabaseService != null) {
      return AuthRepository._internal(
        apiService: apiService,
        preferencesService: preferencesService,
        supabaseService: supabaseService,
      );
    }
    return _instance;
  }

  AuthRepository._internal({
    ApiService? apiService,
    PreferencesService? preferencesService,
    SupabaseService? supabaseService,
  })  : _apiService = apiService ?? ApiService(),
        _prefsService = preferencesService ?? PreferencesService(),
        _supabaseService = supabaseService ?? SupabaseService();

  static const String demoEmail = 'arfa@ecocycle.org';
  static const String demoPassword = 'password123';
  static const String demoName = 'Arfa Karim';

  /// Currently authenticated user (Supabase or Local Persistence)
  UserModel? get currentUser {
    if (_supabaseService.isAuthenticated && _supabaseService.currentUser != null) {
      final cached = _prefsService.getUser();
      if (cached != null && cached.id == _supabaseService.currentUserId) {
        return cached;
      }
      return UserModel(
        id: _supabaseService.currentUserId!,
        name: _supabaseService.currentUser!.userMetadata?['name'] ??
            _extractNameFromEmail(_supabaseService.currentUserEmail ?? 'Eco Member'),
        email: _supabaseService.currentUserEmail ?? '',
        bio: 'Passionate about zero-waste living and circular reuse. 🌱',
        ecoPoints: 100,
        carbonSavedKg: 5.0,
        isGuest: false,
      );
    }
    return _prefsService.getUser();
  }

  /// True if an active session exists (either Supabase Cloud or Local Session)
  bool get isAuthenticated => _supabaseService.isAuthenticated || _prefsService.hasSession;

  /// True if Supabase Cloud is actively connected
  bool get isCloudConnected => _supabaseService.isInitialized;

  /// Authenticate user via Supabase Auth (or Demo credentials in Demo Mode)
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();

    if (password.length < 6) {
      throw const ApiException('Password must be at least 6 characters.', 400);
    }

    // 1. If Supabase is configured and initialized, authenticate through Supabase BaaS
    if (_supabaseService.isInitialized) {
      try {
        final response = await _supabaseService.signInWithPassword(
          email: cleanEmail,
          password: password,
        );

        final supaUser = response.user;
        if (supaUser == null) {
          throw const ApiException('Authentication failed. No user returned.', 401);
        }

        // Hydrate profile from Supabase profiles table
        final profile = await _supabaseService.getProfile(supaUser.id);
        final user = UserModel(
          id: supaUser.id,
          name: profile?['name'] ??
              supaUser.userMetadata?['name'] ??
              _extractNameFromEmail(cleanEmail),
          email: supaUser.email ?? cleanEmail,
          bio: profile?['bio'] ??
              'Committed to reducing waste through community sharing. 🌱',
          ecoPoints: (profile?['eco_points'] as num?)?.toInt() ?? 100,
          carbonSavedKg: (profile?['carbon_saved_kg'] as num?)?.toDouble() ?? 5.0,
          listedItemsCount: (profile?['listed_items_count'] as num?)?.toInt() ?? 0,
          reusedItemsCount: (profile?['reused_items_count'] as num?)?.toInt() ?? 0,
          donationCount: (profile?['donation_count'] as num?)?.toInt() ?? 0,
          avatarUrl: profile?['avatar_url'] ?? '',
          isGuest: false,
        );

        final token = response.session?.accessToken ?? 'supa_${supaUser.id}';
        await _prefsService.saveAuthToken(token);
        await _prefsService.saveUser(user);
        return user;
      } catch (e) {
        // Fallback for demo credentials so tester is never locked out
        if (cleanEmail == demoEmail.toLowerCase() && password == demoPassword) {
          final user = _demoUser();
          await _prefsService.saveAuthToken('demo_token_${DateTime.now().millisecondsSinceEpoch}');
          await _prefsService.saveUser(user);
          return user;
        }
        if (e is ApiException) rethrow;
        throw ApiException(_translateSupabaseError(e), 401);
      }
    }

    // 2. Fallback Demo Mode (when Supabase is unconfigured or in tests)
    UserModel user;
    if (cleanEmail == demoEmail.toLowerCase()) {
      if (password != demoPassword) {
        throw const ApiException('Invalid email or password. Please try again.', 401);
      }
      user = _demoUser();
    } else {
      final account = _prefsService.findRegisteredAccount(cleanEmail);
      if (account == null) {
        throw const ApiException(
          'No account found for this email. Please create an account first.',
          401,
        );
      }
      if (account['password'] != password) {
        throw const ApiException('Invalid email or password. Please try again.', 401);
      }
      user = UserModel(
        id: 'user_${cleanEmail.hashCode}',
        name: account['name'] ?? _extractNameFromEmail(email),
        email: email.trim(),
        bio: 'Committed to reducing waste through community sharing and circular reuse. 🌱',
        ecoPoints: 250,
        carbonSavedKg: 12.0,
        listedItemsCount: 1,
        reusedItemsCount: 2,
        donationCount: 1,
        isGuest: false,
      );
    }

    // Demonstrate REST POST for lab networking requirement
    try {
      await _apiService.post('posts', body: {
        'email': cleanEmail,
        'action': 'login',
      });
    } on ApiException {
      // Offline-first: valid local credentials may still open a saved session.
    }

    // Record demo token and hydrate local persistence
    final token = 'jwt_token_${DateTime.now().millisecondsSinceEpoch}';
    await _prefsService.saveAuthToken(token);
    await _prefsService.saveUser(user);
    return user;
  }

  /// Register new user with Supabase Auth (or Demo Storage in Demo Mode)
  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim().toLowerCase();

    if (cleanName.isEmpty) {
      throw const ApiException('Full name is required.', 400);
    }
    if (cleanName.length < 2) {
      throw const ApiException('Name must be at least 2 characters.', 400);
    }
    if (!cleanEmail.contains('@') || !cleanEmail.contains('.')) {
      throw const ApiException('Please enter a valid email address.', 400);
    }
    if (password.length < 6) {
      throw const ApiException('Password must be at least 6 characters.', 400);
    }

    // 1. Supabase BaaS Registration
    if (_supabaseService.isInitialized) {
      try {
        final response = await _supabaseService.signUp(
          email: cleanEmail,
          password: password,
          data: {'name': cleanName},
        );

        final supaUser = response.user;
        final userId = supaUser?.id ?? 'user_${DateTime.now().millisecondsSinceEpoch}';

        final user = UserModel(
          id: userId,
          name: cleanName,
          email: cleanEmail,
          bio: 'New eco-conscious member eager to share and reuse! 🌿',
          ecoPoints: 100,
          carbonSavedKg: 5.0,
          listedItemsCount: 0,
          reusedItemsCount: 0,
          donationCount: 0,
          isGuest: false,
        );

        if (response.session != null) {
          await _prefsService.saveAuthToken(response.session!.accessToken);
          await _prefsService.saveUser(user);
        } else {
          // If email confirmation is required by Supabase project settings
          await _prefsService.saveUser(user);
        }

        return user;
      } catch (e) {
        if (e is ApiException) rethrow;
        throw ApiException(_translateSupabaseError(e), 400);
      }
    }

    // 2. Demo Mode Registration
    try {
      await _apiService.post('posts', body: {
        'name': cleanName,
        'email': cleanEmail,
        'action': 'register',
      });
    } on ApiException {
      // Registration still completes locally when the demo API is unreachable.
    }

    await _prefsService.saveRegisteredAccount(
      name: cleanName,
      email: cleanEmail,
      password: password,
    );

    final user = UserModel(
      id: 'user_${DateTime.now().millisecondsSinceEpoch}',
      name: cleanName,
      email: cleanEmail,
      bio: 'New eco-conscious member eager to share and reuse! 🌿',
      ecoPoints: 100,
      carbonSavedKg: 5.0,
      listedItemsCount: 0,
      reusedItemsCount: 0,
      donationCount: 0,
      isGuest: false,
    );

    final token = 'jwt_token_${DateTime.now().millisecondsSinceEpoch}';
    await _prefsService.saveAuthToken(token);
    await _prefsService.saveUser(user);
    return user;
  }

  /// Guest exploration session
  Future<UserModel> loginAsGuest() async {
    const guestUser = UserModel(
      id: 'user_guest',
      name: 'Eco Explorer',
      email: 'guest@ecocycle.local',
      bio: 'Exploring second-hand treasures and donation opportunities. 🍃',
      ecoPoints: 50,
      carbonSavedKg: 2.0,
      listedItemsCount: 0,
      reusedItemsCount: 0,
      donationCount: 0,
      isGuest: true,
    );

    await _prefsService.saveAuthToken('guest_token');
    await _prefsService.saveUser(guestUser);
    return guestUser;
  }

  /// Log out user from Supabase and clear local session
  Future<void> logout() async {
    if (_supabaseService.isInitialized) {
      await _supabaseService.signOut();
    }
    await _prefsService.clearSession();
  }

  /// Update bio in profile
  Future<UserModel?> updateBio(String newBio) async {
    final current = currentUser;
    if (current == null) return null;

    final updated = current.copyWith(bio: newBio);
    await _prefsService.saveUser(updated);

    if (_supabaseService.isInitialized && _supabaseService.currentUserId != null) {
      await _supabaseService.upsertProfile({
        'id': _supabaseService.currentUserId!,
        'bio': newBio,
      });
    }

    return updated;
  }

  Future<UserModel?> incrementListingStats() async {
    final current = currentUser;
    if (current == null) return null;

    final updated = current.copyWith(
      listedItemsCount: current.listedItemsCount + 1,
      ecoPoints: current.ecoPoints + 50,
      carbonSavedKg: current.carbonSavedKg + 3.5,
    );
    await _prefsService.saveUser(updated);

    if (_supabaseService.isInitialized && _supabaseService.currentUserId != null) {
      await _supabaseService.upsertProfile({
        'id': _supabaseService.currentUserId!,
        'listed_items_count': updated.listedItemsCount,
        'eco_points': updated.ecoPoints,
        'carbon_saved_kg': updated.carbonSavedKg,
      });
    }

    return updated;
  }

  Future<UserModel?> incrementDonationStats() async {
    final current = currentUser;
    if (current == null) return null;

    final updated = current.copyWith(
      donationCount: current.donationCount + 1,
      ecoPoints: current.ecoPoints + 80,
      carbonSavedKg: current.carbonSavedKg + 6.0,
    );
    await _prefsService.saveUser(updated);

    if (_supabaseService.isInitialized && _supabaseService.currentUserId != null) {
      await _supabaseService.upsertProfile({
        'id': _supabaseService.currentUserId!,
        'donation_count': updated.donationCount,
        'eco_points': updated.ecoPoints,
        'carbon_saved_kg': updated.carbonSavedKg,
      });
    }

    return updated;
  }

  /// Translates raw Supabase / network errors into friendly user-facing messages.
  static String _translateSupabaseError(Object e) {
    final raw = e.toString().toLowerCase();

    // ── Rate limiting ──────────────────────────────────────────────────────
    if (raw.contains('rate limit') ||
        raw.contains('too many requests') ||
        raw.contains('over_email_send_rate_limit')) {
      return 'Supabase email limit exceeded (free tier allows 3 emails/hr). Please turn OFF "Confirm email" in Supabase Dashboard (Authentication > Providers > Email) to enable instant signups.';
    }

    // ── Duplicate / already registered ────────────────────────────────────
    if (raw.contains('user already registered') ||
        raw.contains('already been registered') ||
        raw.contains('duplicate') ||
        raw.contains('already exists')) {
      return 'An account with this email already exists. Please sign in instead.';
    }

    // ── Invalid credentials ────────────────────────────────────────────────
    if (raw.contains('invalid login credentials') ||
        raw.contains('invalid_credentials') ||
        raw.contains('wrong password')) {
      return 'Incorrect email or password. Please try again.';
    }

    // ── Email not confirmed ────────────────────────────────────────────────
    if (raw.contains('email not confirmed') || raw.contains('not confirmed')) {
      return 'Please confirm your email address before signing in. Check your inbox.';
    }

    // ── Weak password ──────────────────────────────────────────────────────
    if (raw.contains('password') && raw.contains('weak')) {
      return 'Password is too weak. Use at least 6 characters with letters and numbers.';
    }

    // ── Network / connectivity ─────────────────────────────────────────────
    if (raw.contains('socketexception') ||
        raw.contains('network') ||
        raw.contains('connection refused') ||
        raw.contains('failed host lookup')) {
      return 'No internet connection. Please check your network and try again.';
    }

    if (raw.contains('timeoutexception') || raw.contains('timed out')) {
      return 'Request timed out. Please check your connection and try again.';
    }

    // ── Supabase not configured ────────────────────────────────────────────
    if (raw.contains('not initialized') || raw.contains('not configured')) {
      return 'Backend is not configured. Running in Demo Mode.';
    }

    // ── Fallback: strip technical prefixes but keep it readable ───────────
    final cleaned = e
        .toString()
        .replaceAll('AuthException(', '')
        .replaceAll('ApiException:', '')
        .replaceAll('Exception:', '')
        .replaceAll('message:', '')
        .replaceAll('statusCode: null,', '')
        .replaceAll('code: null)', '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    return cleaned.isNotEmpty ? cleaned : 'An unexpected error occurred. Please try again.';
  }

  UserModel _demoUser() {
    return const UserModel(
      id: 'user_arfa_1',
      name: demoName,
      email: demoEmail,
      bio: 'Committed to reducing waste through community sharing and circular reuse. 🌱',
      ecoPoints: 840,
      carbonSavedKg: 42.5,
      listedItemsCount: 4,
      reusedItemsCount: 7,
      donationCount: 3,
      isGuest: false,
    );
  }

  String _extractNameFromEmail(String email) {
    try {
      final part = email.split('@').first;
      final clean = part.replaceAll(RegExp(r'[._\d]'), ' ').trim();
      if (clean.isEmpty) return 'Eco Member';
      return clean
          .split(' ')
          .map((w) => w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1)}' : '')
          .join(' ');
    } catch (_) {
      return 'Eco Member';
    }
  }
}
