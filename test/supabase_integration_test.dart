import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ecocycle_app/config/supabase_constants.dart';
import 'package:ecocycle_app/repositories/auth_repository.dart';
import 'package:ecocycle_app/services/preferences_service.dart';
import 'package:ecocycle_app/services/supabase_service.dart';
import 'package:ecocycle_app/viewmodels/auth_view_model.dart';
import 'package:ecocycle_app/viewmodels/view_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await PreferencesService().init();
  });

  group('Supabase Configuration & Service Tests', () {
    test('SupabaseConstants has valid credentials or falls back to Demo Mode gracefully', () {
      // Credentials may be real (configured) or placeholders (Demo Mode).
      // Either state is valid — the app handles both without crashing.
      final url = SupabaseConstants.supabaseUrl;
      final key = SupabaseConstants.supabaseAnonKey;
      expect(url, isNotEmpty);
      expect(key, isNotEmpty);
      // isConfigured is true only when both values are real (non-placeholder) https URLs
      if (SupabaseConstants.isConfigured) {
        expect(url, startsWith('https://'));
        expect(url, isNot(contains('YOUR_SUPABASE')));
        expect(key, isNot(contains('YOUR_SUPABASE')));
      } else {
        // Demo Mode — placeholders are acceptable
        expect(SupabaseConstants.isConfigured, isFalse);
      }
    });

    test('SupabaseService handles uninitialized state gracefully (Demo Mode fallback)', () {
      final service = SupabaseService();
      expect(service.isInitialized, isFalse);
      expect(service.currentUser, isNull);
      expect(service.currentSession, isNull);
      expect(service.currentUserEmail, isNull);
      expect(service.currentUserId, isNull);
      expect(service.isAuthenticated, isFalse);
    });

    test('SupabaseService throws friendly error when client accessed without configuration', () {
      final service = SupabaseService();
      expect(
        () => service.requiredClient,
        throwsA(isA<Exception>().having(
          (e) => e.toString(),
          'description',
          contains('Supabase is not initialized'),
        )),
      );
    });
  });

  group('AuthViewModel Lifecycle and Supabase Flow Tests', () {
    late AuthViewModel authViewModel;

    setUp(() async {
      authViewModel = AuthViewModel();
      await authViewModel.logout();
    });

    test('Initial AuthViewModel state reflects Demo Mode when unconfigured', () {
      expect(authViewModel.isLoading, isFalse);
      expect(authViewModel.errorMessage, isNull);
      expect(authViewModel.isAuthenticated, isFalse);
      expect(authViewModel.isCloudConnected, isFalse);
      expect(authViewModel.isDemoMode, isTrue);
    });

    test('Login flow manages isLoading, updates state, and notifies listeners', () async {
      final states = <bool>[];
      authViewModel.addListener(() {
        states.add(authViewModel.isLoading);
      });

      final success = await authViewModel.login(
        email: AuthRepository.demoEmail,
        password: AuthRepository.demoPassword,
      );

      expect(success, isTrue);
      expect(authViewModel.isAuthenticated, isTrue);
      expect(authViewModel.state, ViewState.success);
      expect(authViewModel.currentUser?.email, AuthRepository.demoEmail);
      expect(authViewModel.currentUser?.name, AuthRepository.demoName);
      // Confirmed isLoading was toggled to true then back to false
      expect(states, contains(true));
      expect(authViewModel.isLoading, isFalse);
    });

    test('Login with invalid credentials catches error and updates errorMessage', () async {
      final success = await authViewModel.login(
        email: AuthRepository.demoEmail,
        password: 'wrong_password_999',
      );

      expect(success, isFalse);
      expect(authViewModel.isAuthenticated, isFalse);
      expect(authViewModel.state, ViewState.error);
      expect(authViewModel.errorMessage, isNotNull);
      expect(authViewModel.errorMessage, contains('Invalid email or password'));
      expect(authViewModel.isLoading, isFalse);
    });

    test('Registration flow creates new account and updates session state', () async {
      final success = await authViewModel.register(
        name: 'Jordan Green',
        email: 'jordan@ecocycle.org',
        password: 'securePassword123',
      );

      expect(success, isTrue);
      expect(authViewModel.isAuthenticated, isTrue);
      expect(authViewModel.currentUser?.name, 'Jordan Green');
      expect(authViewModel.currentUser?.email, 'jordan@ecocycle.org');
      expect(authViewModel.isLoading, isFalse);
    });

    test('Logout clears session completely and resets auth state', () async {
      await authViewModel.loginAsGuest();
      expect(authViewModel.isAuthenticated, isTrue);

      await authViewModel.logout();
      expect(authViewModel.isAuthenticated, isFalse);
      expect(authViewModel.currentUser, isNull);
      expect(authViewModel.state, ViewState.initial);
      expect(authViewModel.isLoading, isFalse);
    });

    test('Guest login creates active guest session', () async {
      await authViewModel.loginAsGuest();
      expect(authViewModel.isAuthenticated, isTrue);
      expect(authViewModel.currentUser?.isGuest, isTrue);
      expect(authViewModel.currentUser?.name, 'Eco Explorer');
    });
  });
}

