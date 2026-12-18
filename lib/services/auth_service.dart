import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';
import '../viewmodels/auth_viewmodel.dart';

/// AuthService is maintained as a backward-compatible service facade,
/// delegating directly to AuthRepository and AuthViewModel.
class AuthService extends ChangeNotifier {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;

  final AuthRepository _repository = AuthRepository();
  final AuthViewModel _viewModel = AuthViewModel();

  AuthService._internal() {
    _viewModel.addListener(notifyListeners);
  }

  /// Returns the current logged-in user, or null if unauthenticated.
  UserModel? get currentUser => _repository.isAuthenticated ? _repository.currentUser : null;

  /// Returns true if a user session is active.
  bool get isAuthenticated => _repository.isAuthenticated;

  static const String demoEmail = AuthRepository.demoEmail;
  static const String demoPassword = AuthRepository.demoPassword;
  static const String demoName = AuthRepository.demoName;

  /// Authenticate user credentials
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    final success = await _viewModel.login(email: email, password: password);
    notifyListeners();
    return success;
  }

  /// Register new user
  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final success = await _viewModel.register(
      name: name,
      email: email,
      password: password,
    );
    notifyListeners();
    return success;
  }

  /// Login as guest
  Future<void> loginAsGuest() async {
    await _viewModel.loginAsGuest();
    notifyListeners();
  }

  /// Logout of session
  Future<void> logout() async {
    await _viewModel.logout();
    notifyListeners();
  }

  /// Update user profile bio
  void updateBio(String newBio) {
    _viewModel.updateBio(newBio);
  }

  /// Increment stats when user performs eco actions
  void incrementListingStats() {
    _repository.incrementListingStats().then((_) => notifyListeners());
  }

  void incrementDonationStats() {
    _repository.incrementDonationStats().then((_) => notifyListeners());
  }
}
