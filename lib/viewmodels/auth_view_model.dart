import 'package:flutter/foundation.dart';
import '../config/supabase_constants.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';
import '../services/api_service.dart';
import '../services/supabase_service.dart';
import 'view_state.dart';

/// Layer 2: AuthViewModel (Supabase Authentication State Management)
/// Manages authentication lifecycle, session persistence, and error handling.
/// Extends ChangeNotifier and notifies UI listeners on all state transitions.
class AuthViewModel extends ChangeNotifier {
  final AuthRepository _repository;
  final SupabaseService _supabaseService;

  // Singleton pattern
  static final AuthViewModel _instance = AuthViewModel._internal();
  factory AuthViewModel({
    AuthRepository? repository,
    SupabaseService? supabaseService,
  }) {
    if (repository != null || supabaseService != null) {
      return AuthViewModel._internal(
        repository: repository,
        supabaseService: supabaseService,
      );
    }
    return _instance;
  }

  AuthViewModel._internal({
    AuthRepository? repository,
    SupabaseService? supabaseService,
  })  : _repository = repository ?? AuthRepository(),
        _supabaseService = supabaseService ?? SupabaseService() {
    _initSession();
  }

  // ViewModel state
  bool _isLoading = false;
  String? _errorMessage;
  ViewState _state = ViewState.initial;
  UserModel? _currentUser;

  // State accessors
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  ViewState get state => _state;
  bool get isError => _state == ViewState.error;
  UserModel? get currentUser => _currentUser ?? _repository.currentUser;

  /// True if there is an active session (Supabase or local persistence)
  bool get isAuthenticated => _repository.isAuthenticated;

  /// True if Supabase Cloud is actively configured and initialized
  bool get isCloudConnected =>
      SupabaseConstants.isConfigured && _supabaseService.isInitialized;

  /// True if operating in local Demo Mode
  bool get isDemoMode => !isCloudConnected;

  /// Hydrate initial session upon application startup
  void _initSession() {
    _currentUser = _repository.currentUser;
    if (_currentUser != null) {
      _state = ViewState.success;
    }
  }

  /// Manually refresh session from repository
  void restoreSession() {
    _initSession();
    notifyListeners();
  }

  // ==========================================
  // AUTHENTICATION OPERATIONS
  // ==========================================

  /// Authenticate user using email and password
  /// Flow: 1. isLoading = true -> 2. Call repository -> 3. Update auth state ->
  ///       4. Catch errors -> 5. isLoading = false -> 6. notifyListeners()
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _state = ViewState.loading;
    notifyListeners();

    try {
      final user = await _repository.login(email: email, password: password);
      _currentUser = user;
      _state = ViewState.success;
      _errorMessage = null;
      return true;
    } catch (e) {
      _state = ViewState.error;
      _errorMessage = _cleanErrorMessage(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Register a new user with Supabase Auth
  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _state = ViewState.loading;
    notifyListeners();

    try {
      final user = await _repository.register(
        name: name,
        email: email,
        password: password,
      );
      _currentUser = user;
      _state = ViewState.success;
      _errorMessage = null;
      return true;
    } catch (e) {
      _state = ViewState.error;
      _errorMessage = _cleanErrorMessage(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Log out user, clearing Supabase session and local cache
  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _repository.logout();
      _currentUser = null;
      _state = ViewState.initial;
      _errorMessage = null;
    } catch (e) {
      _errorMessage = _cleanErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Guest exploration session
  Future<void> loginAsGuest() async {
    _isLoading = true;
    notifyListeners();

    try {
      final guest = await _repository.loginAsGuest();
      _currentUser = guest;
      _state = ViewState.success;
      _errorMessage = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Update bio in profile
  Future<void> updateBio(String newBio) async {
    await _repository.updateBio(newBio);
    _currentUser = _repository.currentUser;
    notifyListeners();
  }

  /// Clears error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Check live Supabase connection status
  Future<SupabaseConnectionDiagnostics> checkSupabaseConnection() {
    return _supabaseService.checkConnectionStatus();
  }

  /// Connect or re-initialize Supabase credentials at runtime
  Future<bool> reinitializeSupabase({String? url, String? anonKey}) async {
    _isLoading = true;
    notifyListeners();
    try {
      final success = await _supabaseService.reinitialize(url: url, anonKey: anonKey);
      notifyListeners();
      return success;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  static String _cleanErrorMessage(dynamic error) {
    if (error is ApiException) {
      return error.message;
    }
    final str = error.toString();
    final apiMatch = RegExp(r'^ApiException\s*(\(\d+\))?:\s*(.*)$').firstMatch(str);
    if (apiMatch != null) {
      return apiMatch.group(2) ?? str;
    }
    if (str.startsWith('Exception: ')) {
      return str.substring('Exception: '.length);
    }
    if (str.startsWith('AuthException: ')) {
      return str.substring('AuthException: '.length);
    }
    return str;
  }
}

