import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/exchange_request.dart';
import '../models/product.dart';
import '../models/user_model.dart';

/// Layer 4/Persistence: PreferencesService
/// Implements local persistence and offline-first storage using SharedPreferences.
/// Adheres strictly to the concepts of:
/// 1. Initialization (WidgetsFlutterBinding.ensureInitialized -> PreferencesService.init -> runApp)
/// 2. Hydration (restoring auth session, preferences, and wishlist at app launch)
/// 3. Write-Through (updating in-memory state and writing asynchronously to disk)
/// 4. Serialization (defensive jsonEncode/jsonDecode with try/catch for corrupted data)
class PreferencesService {
  // Singleton pattern for accessible global instance
  static final PreferencesService _instance = PreferencesService._internal();
  factory PreferencesService() => _instance;
  PreferencesService._internal();

  SharedPreferences? _prefs;

  // In-memory cache for immediate, zero-latency access & test environment resilience
  String? _inMemoryToken;
  UserModel? _inMemoryUser;
  Set<String>? _inMemoryWishlist;
  List<Product>? _inMemoryProducts;
  List<ExchangeRequest>? _inMemoryExchanges;
  String _inMemoryTheme = 'light';

  // Storage keys
  static const String _keyAuthToken = 'ecocycle_auth_token';
  static const String _keyUserData = 'ecocycle_user_data';
  static const String _keyWishlist = 'ecocycle_wishlist_ids';
  static const String _keyCachedProducts = 'ecocycle_cached_products';
  static const String _keyCachedExchanges = 'ecocycle_cached_exchanges';
  static const String _keyThemeMode = 'ecocycle_theme_mode';
  static const String _keyRegisteredUsers = 'ecocycle_registered_users';
  static const String _keyCustomSupabaseUrl = 'ecocycle_custom_supabase_url';
  static const String _keyCustomSupabaseKey = 'ecocycle_custom_supabase_key';

  /// Asynchronous initialization in main.dart prior to runApp
  Future<void> init({SharedPreferences? mockPrefs}) async {
    _prefs = mockPrefs ?? await SharedPreferences.getInstance();
    _isExplicitlyLoggedOut = false;

    // Hydrate in-memory state from disk storage
    _inMemoryToken = _prefs?.getString(_keyAuthToken);

    _inMemoryUser = null;
    final userJson = _prefs?.getString(_keyUserData);
    if (userJson != null && userJson.isNotEmpty) {
      try {
        _inMemoryUser = UserModel.fromJson(jsonDecode(userJson));
      } catch (_) {
        _inMemoryUser = null;
      }
    }

    final wishlist = _prefs?.getStringList(_keyWishlist);
    if (wishlist != null) {
      _inMemoryWishlist = wishlist.toSet();
    } else {
      _inMemoryWishlist = null;
    }

    _inMemoryTheme = _prefs?.getString(_keyThemeMode) ?? 'light';
  }

  // ==========================================
  // 1. AUTHENTICATION SESSION PERSISTENCE
  // ==========================================

  bool _isExplicitlyLoggedOut = false;

  /// Save authentication session token
  Future<void> saveAuthToken(String token) async {
    _isExplicitlyLoggedOut = false;
    _inMemoryToken = token;
    await _prefs?.setString(_keyAuthToken, token);
  }

  /// Retrieve stored authentication session token
  String? getAuthToken() {
    if (_isExplicitlyLoggedOut) return null;
    return _inMemoryToken ?? _prefs?.getString(_keyAuthToken);
  }

  /// Serialize and save authenticated UserModel
  Future<void> saveUser(UserModel user) async {
    _isExplicitlyLoggedOut = false;
    _inMemoryUser = user;
    try {
      final jsonString = jsonEncode(user.toJson());
      await _prefs?.setString(_keyUserData, jsonString);
    } catch (e) {
      // ignore: avoid_print
      print('PreferencesService: Error saving user data ($e)');
    }
  }

  /// Hydrate and deserialize saved UserModel with defensive try/catch
  UserModel? getUser() {
    if (_isExplicitlyLoggedOut) return null;
    if (_inMemoryUser != null) return _inMemoryUser;

    final jsonString = _prefs?.getString(_keyUserData);
    if (jsonString == null || jsonString.isEmpty) return null;

    try {
      final Map<String, dynamic> map = jsonDecode(jsonString);
      _inMemoryUser = UserModel.fromJson(map);
      return _inMemoryUser;
    } catch (e) {
      // ignore: avoid_print
      print('PreferencesService: Corrupted user data detected, clearing ($e)');
      _prefs?.remove(_keyUserData);
      _inMemoryUser = null;
      return null;
    }
  }

  /// Checks whether an active, valid login session is currently saved
  bool get hasSession {
    if (_isExplicitlyLoggedOut) return false;
    return getAuthToken() != null && getUser() != null;
  }

  /// Clears user session upon logout. Wishlist and cached listings remain.
  Future<void> clearSession() async {
    _isExplicitlyLoggedOut = true;
    _inMemoryToken = null;
    _inMemoryUser = null;
    await _prefs?.remove(_keyAuthToken);
    await _prefs?.remove(_keyUserData);
  }

  // ==========================================
  // 1b. REGISTERED ACCOUNT CREDENTIALS
  // Stored locally because JSONPlaceholder cannot authenticate users.
  // ==========================================

  /// Persist a locally registered account (email + password + name).
  Future<void> saveRegisteredAccount({
    required String name,
    required String email,
    required String password,
  }) async {
    final accounts = getRegisteredAccounts();
    final cleanEmail = email.trim().toLowerCase();
    accounts.removeWhere(
      (account) => (account['email'] ?? '').toLowerCase() == cleanEmail,
    );
    accounts.add({
      'name': name.trim(),
      'email': cleanEmail,
      'password': password,
    });
    try {
      await _prefs?.setString(_keyRegisteredUsers, jsonEncode(accounts));
    } catch (e) {
      // ignore: avoid_print
      print('PreferencesService: Error saving registered account ($e)');
    }
  }

  /// Load locally registered accounts with defensive JSON parsing.
  List<Map<String, String>> getRegisteredAccounts() {
    final jsonString = _prefs?.getString(_keyRegisteredUsers);
    if (jsonString == null || jsonString.isEmpty) return [];

    try {
      final decoded = jsonDecode(jsonString);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map(
            (item) => {
              'name': item['name']?.toString() ?? 'Eco Member',
              'email': item['email']?.toString() ?? '',
              'password': item['password']?.toString() ?? '',
            },
          )
          .toList();
    } catch (e) {
      // ignore: avoid_print
      print('PreferencesService: Corrupted registered accounts ($e)');
      return [];
    }
  }

  /// Find a registered account by email (case-insensitive).
  Map<String, String>? findRegisteredAccount(String email) {
    final cleanEmail = email.trim().toLowerCase();
    try {
      return getRegisteredAccounts().firstWhere(
        (account) => account['email'] == cleanEmail,
      );
    } catch (_) {
      return null;
    }
  }

  // ==========================================
  // 2. FAVORITES / WISHLIST PERSISTENCE
  // ==========================================

  /// Hydrate saved wishlist product IDs
  Set<String> getWishlistIds() {
    if (_inMemoryWishlist != null) return _inMemoryWishlist!;

    final list = _prefs?.getStringList(_keyWishlist);
    if (list != null && list.isNotEmpty) {
      _inMemoryWishlist = list.toSet();
      return _inMemoryWishlist!;
    }
    _inMemoryWishlist = <String>{};
    return _inMemoryWishlist!;
  }

  /// Persist wishlist product IDs
  Future<void> saveWishlistIds(Set<String> ids) async {
    _inMemoryWishlist = ids.toSet();
    await _prefs?.setStringList(_keyWishlist, ids.toList());
  }

  /// Check if a product ID is currently wishlisted
  bool isWishlisted(String productId) {
    return getWishlistIds().contains(productId);
  }

  /// Write-through toggle for a single item ID in the wishlist
  Future<bool> toggleWishlistId(String productId) async {
    final current = getWishlistIds();
    final bool isNowAdded;
    if (current.contains(productId)) {
      current.remove(productId);
      isNowAdded = false;
    } else {
      current.add(productId);
      isNowAdded = true;
    }
    await saveWishlistIds(current);
    return isNowAdded;
  }

  // ==========================================
  // 3. OFFLINE-FIRST CACHE FOR PRODUCTS
  // ==========================================

  /// Cache products locally for offline fallback
  Future<void> cacheProducts(List<Product> products) async {
    _inMemoryProducts = List<Product>.from(products);
    try {
      final listMap = products.map((p) => p.toJson()).toList();
      final jsonString = jsonEncode(listMap);
      await _prefs?.setString(_keyCachedProducts, jsonString);
    } catch (e) {
      // ignore: avoid_print
      print('PreferencesService: Error caching products ($e)');
    }
  }

  /// Retrieve cached products when offline or network fails
  List<Product>? getCachedProducts() {
    if (_inMemoryProducts != null && _inMemoryProducts!.isNotEmpty) {
      return _inMemoryProducts;
    }

    final jsonString = _prefs?.getString(_keyCachedProducts);
    if (jsonString == null || jsonString.isEmpty) return null;

    try {
      final decoded = jsonDecode(jsonString);
      if (decoded is List) {
        _inMemoryProducts = decoded
            .map((item) => Product.fromJson(item as Map<String, dynamic>))
            .toList();
        return _inMemoryProducts;
      }
    } catch (e) {
      // ignore: avoid_print
      print('PreferencesService: Corrupted cached products ($e)');
    }
    return null;
  }

  // ==========================================
  // 4. OFFLINE-FIRST CACHE FOR EXCHANGES
  // ==========================================

  /// Cache exchange requests locally
  Future<void> cacheExchanges(List<ExchangeRequest> requests) async {
    _inMemoryExchanges = List<ExchangeRequest>.from(requests);
    try {
      final listMap = requests.map((r) => r.toJson()).toList();
      final jsonString = jsonEncode(listMap);
      await _prefs?.setString(_keyCachedExchanges, jsonString);
    } catch (e) {
      // ignore: avoid_print
      print('PreferencesService: Error caching exchanges ($e)');
    }
  }

  /// Retrieve cached exchange requests
  List<ExchangeRequest>? getCachedExchanges() {
    if (_inMemoryExchanges != null && _inMemoryExchanges!.isNotEmpty) {
      return _inMemoryExchanges;
    }

    final jsonString = _prefs?.getString(_keyCachedExchanges);
    if (jsonString == null || jsonString.isEmpty) return null;

    try {
      final decoded = jsonDecode(jsonString);
      if (decoded is List) {
        _inMemoryExchanges = decoded
            .map((item) => ExchangeRequest.fromJson(item as Map<String, dynamic>))
            .toList();
        return _inMemoryExchanges;
      }
    } catch (e) {
      // ignore: avoid_print
      print('PreferencesService: Corrupted cached exchanges ($e)');
    }
    return null;
  }

  // ==========================================
  // 5. USER PREFERENCES (THEME)
  // ==========================================

  /// Retrieve saved theme preference (light/dark/system)
  String getThemeMode() {
    return _prefs?.getString(_keyThemeMode) ?? _inMemoryTheme;
  }

  /// Save theme preference
  Future<void> saveThemeMode(String mode) async {
    _inMemoryTheme = mode;
    await _prefs?.setString(_keyThemeMode, mode);
  }

  /// Custom Supabase URL configured at runtime via in-app inspector
  String? getCustomSupabaseUrl() => _prefs?.getString(_keyCustomSupabaseUrl);
  Future<void> setCustomSupabaseUrl(String? url) async {
    if (url == null || url.trim().isEmpty) {
      await _prefs?.remove(_keyCustomSupabaseUrl);
    } else {
      await _prefs?.setString(_keyCustomSupabaseUrl, url.trim());
    }
  }

  /// Custom Supabase Anon Key configured at runtime via in-app inspector
  String? getCustomSupabaseKey() => _prefs?.getString(_keyCustomSupabaseKey);
  Future<void> setCustomSupabaseKey(String? key) async {
    if (key == null || key.trim().isEmpty) {
      await _prefs?.remove(_keyCustomSupabaseKey);
    } else {
      await _prefs?.setString(_keyCustomSupabaseKey, key.trim());
    }
  }

  /// Clear all EcoCycle stored preferences (for testing/reset)
  Future<void> clearAll() async {
    _inMemoryToken = null;
    _inMemoryUser = null;
    _inMemoryWishlist = null;
    _inMemoryProducts = null;
    _inMemoryExchanges = null;
    await _prefs?.clear();
  }
}
