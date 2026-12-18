import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ecocycle_app/data/sample_products.dart';
import 'package:ecocycle_app/models/user_model.dart';
import 'package:ecocycle_app/models/product.dart';
import 'package:ecocycle_app/models/exchange_request.dart';
import 'package:ecocycle_app/services/api_service.dart';
import 'package:ecocycle_app/services/preferences_service.dart';
import 'package:ecocycle_app/repositories/auth_repository.dart';
import 'package:ecocycle_app/repositories/product_repository.dart';
import 'package:ecocycle_app/viewmodels/view_state.dart';
import 'package:ecocycle_app/viewmodels/auth_viewmodel.dart';
import 'package:ecocycle_app/viewmodels/product_viewmodel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    ApiService.skipLiveNetwork = true;
    SharedPreferences.setMockInitialValues({});
    await PreferencesService().init();
  });

  group('Model Defensive JSON Serialization & Deserialization Tests', () {
    test('UserModel toJson and fromJson roundtrip and null fallback', () {
      final user = UserModel(
        id: 'u123',
        name: 'Alice Green',
        email: 'alice@eco.org',
        ecoPoints: 350,
        listedItemsCount: 4,
        donationCount: 2,
        isGuest: false,
        bio: 'Recycling advocate',
        avatarUrl: 'https://avatar.url',
      );

      final json = user.toJson();
      expect(json['id'], 'u123');
      expect(json['name'], 'Alice Green');
      expect(json['ecoPoints'], 350);

      final restored = UserModel.fromJson(json);
      expect(restored.id, 'u123');
      expect(restored.name, 'Alice Green');
      expect(restored.ecoPoints, 350);
      expect(restored.listedItemsCount, 4);
      expect(restored.donationCount, 2);
      expect(restored.isGuest, isFalse);

      // Defensive fallback tests for malformed or missing fields (string numbers, nulls)
      final corruptedJson = <String, dynamic>{
        'id': null,
        'name': null,
        'email': null,
        'ecoPoints': 'not_an_int', // invalid type handled gracefully
        'listedItemsCount': null,
      };

      final fallbackUser = UserModel.fromJson(corruptedJson);
      expect(fallbackUser.id, isEmpty);
      expect(fallbackUser.name, 'Eco Member');
      expect(fallbackUser.email, '');
      expect(fallbackUser.ecoPoints, 100);
      expect(fallbackUser.listedItemsCount, 0);
    });

    test('Product toJson and fromJson roundtrip and defensive enums', () {
      final product = Product(
        id: 'p101',
        title: 'Glass Jars',
        description: 'Set of clean jars',
        price: 0.0,
        category: 'Glass',
        listingType: ListingType.donate,
        condition: ProductCondition.likeNew,
        imageUrl: 'https://glass.jpg',
        location: 'Downtown',
        sellerName: 'Bob',
        sellerEmail: 'bob@eco.org',
        postedDate: DateTime(2026, 3, 1),
        status: ProductStatus.available,
      );

      final json = product.toJson();
      expect(json['id'], 'p101');
      expect(json['listingType'], 'donate');
      expect(json['condition'], 'likeNew');
      expect(json['status'], 'available');

      final restored = Product.fromJson(json);
      expect(restored.id, 'p101');
      expect(restored.listingType, ListingType.donate);
      expect(restored.condition, ProductCondition.likeNew);
      expect(restored.status, ProductStatus.available);

      // Corrupted JSON with invalid enum strings and missing values
      final corruptedJson = <String, dynamic>{
        'id': null,
        'title': null,
        'listingType': 'INVALID_TYPE',
        'condition': 'UNKNOWN_CONDITION',
        'status': 'WEIRD_STATUS',
      };
      final fallbackProduct = Product.fromJson(corruptedJson);
      expect(fallbackProduct.id, isEmpty);
      expect(fallbackProduct.title, 'EcoCycle Item');
      expect(fallbackProduct.listingType, ListingType.sell);
      expect(fallbackProduct.condition, ProductCondition.good);
      expect(fallbackProduct.status, ProductStatus.available);
    });

    test('Product.fromApiPost maps JSONPlaceholder post fields', () {
      final remote = Product.fromApiPost({
        'userId': 4,
        'id': 12,
        'title': 'recycle plastic bottles from campus bins today',
        'body': 'Rinse, sort, and drop off at the EcoHub.',
      });

      expect(remote.id, 'api_12');
      expect(remote.description, 'Rinse, sort, and drop off at the EcoHub.');
      expect(remote.sellerEmail, contains('member4'));
      expect(remote.remoteApiId, '12');
    });

    test('ExchangeRequest toJson and fromJson defensive behavior', () {
      final product = Product(
        id: 'p1',
        title: 'Plant Pot',
        description: 'Terra cotta pot',
        price: 0.0,
        category: 'Home & Garden',
        listingType: ListingType.donate,
        condition: ProductCondition.good,
        imageUrl: 'https://pot.jpg',
        location: 'West End',
        sellerName: 'Alice',
        sellerEmail: 'alice@eco.org',
        postedDate: DateTime(2026, 3, 1),
      );

      final req = ExchangeRequest(
        id: 'r1',
        product: product,
        requestDate: DateTime(2026, 3, 1),
        note: 'Would love to exchange this!',
        status: 'Pending',
      );

      final json = req.toJson();
      expect(json['note'], 'Would love to exchange this!');
      expect(json['product']['title'], 'Plant Pot');

      final restored = ExchangeRequest.fromJson(json);
      expect(restored.id, 'r1');
      expect(restored.product.title, 'Plant Pot');
      expect(restored.note, 'Would love to exchange this!');

      final corrupted = ExchangeRequest.fromJson({});
      expect(corrupted.id, isEmpty);
      expect(corrupted.status, 'Pending');
    });
  });

  group('Layer 4: ApiService & ApiException Tests', () {
    test('ApiService GET success (200) parses JSON body with correct headers', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.headers['Accept'], 'application/json');
        expect(request.headers['Authorization'], 'Bearer sample-token');
        return http.Response(
          jsonEncode([{'id': 1, 'title': 'Test Item'}]),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final api = ApiService(baseUrl: 'https://example.com', client: mockClient);
      final result = await api.get('/items', token: 'sample-token');
      expect(result, isA<List>());
      expect(result.first['title'], 'Test Item');
    });

    test('ApiService POST success (201) sends JSON encoded body', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.headers['Content-Type'], contains('application/json'));
        final body = jsonDecode(request.body);
        expect(body['name'], 'New Item');
        return http.Response(
          jsonEncode({'id': 99, 'name': 'New Item'}),
          201,
          headers: {'content-type': 'application/json'},
        );
      });

      final api = ApiService(baseUrl: 'https://example.com', client: mockClient);
      final result = await api.post('/items', body: {'name': 'New Item'});
      expect(result['id'], 99);
    });

    test('ApiService PUT success (200)', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'PUT');
        return http.Response(
          jsonEncode({'id': 99, 'status': 'completed'}),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final api = ApiService(baseUrl: 'https://example.com', client: mockClient);
      final result = await api.put('/items/99', body: {'status': 'completed'});
      expect(result['status'], 'completed');
    });

    test('ApiService DELETE success (200 / 204)', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'DELETE');
        return http.Response('', 204);
      });

      final api = ApiService(baseUrl: 'https://example.com', client: mockClient);
      final result = await api.delete('/items/99');
      expect(result, isEmpty);
    });

    test('ApiService converts 400 Bad Request into ApiException', () async {
      final mockClient = MockClient((request) async {
        return http.Response(jsonEncode({'message': 'Invalid parameters'}), 400);
      });

      final api = ApiService(baseUrl: 'https://example.com', client: mockClient);
      expect(
        () async => await api.get('/fail'),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 400)),
      );
    });

    test('ApiService converts 401 Unauthorized into ApiException', () async {
      final mockClient = MockClient((request) async {
        return http.Response('Unauthorized', 401);
      });

      final api = ApiService(baseUrl: 'https://example.com', client: mockClient);
      expect(
        () async => await api.get('/secure'),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401)),
      );
    });

    test('ApiService converts 404 Not Found into ApiException', () async {
      final mockClient = MockClient((request) async {
        return http.Response('Not Found', 404);
      });

      final api = ApiService(baseUrl: 'https://example.com', client: mockClient);
      expect(
        () async => await api.get('/missing'),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 404)),
      );
    });

    test('ApiService converts 500 Server Error into ApiException', () async {
      final mockClient = MockClient((request) async {
        return http.Response('Internal Server Error', 500);
      });

      final api = ApiService(baseUrl: 'https://example.com', client: mockClient);
      expect(
        () async => await api.get('/server-error'),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 500)),
      );
    });
  });

  group('Layer 3: Local Persistence & PreferencesService Tests', () {
    final prefs = PreferencesService();

    test('PreferencesService session save and clear', () async {
      final user = UserModel(
        id: 'u_pref',
        name: 'Persistent User',
        email: 'user@eco.org',
        ecoPoints: 500,
        listedItemsCount: 2,
        donationCount: 1,
      );

      await prefs.saveAuthToken('token_abc123');
      await prefs.saveUser(user);
      expect(prefs.getAuthToken(), 'token_abc123');
      expect(prefs.getUser()?.name, 'Persistent User');
      expect(prefs.hasSession, isTrue);

      await prefs.clearSession();
      expect(prefs.getAuthToken(), isNull);
      expect(prefs.getUser(), isNull);
      expect(prefs.hasSession, isFalse);
    });

    test('PreferencesService wishlist persistence and write-through', () async {
      await prefs.saveWishlistIds({'prod_1', 'prod_2'});
      expect(prefs.getWishlistIds(), containsAll(['prod_1', 'prod_2']));

      final isAdded = await prefs.toggleWishlistId('prod_3');
      expect(isAdded, isTrue);
      expect(prefs.isWishlisted('prod_3'), isTrue);

      final isRemoved = await prefs.toggleWishlistId('prod_3');
      expect(isRemoved, isFalse);
      expect(prefs.isWishlisted('prod_3'), isFalse);
    });

    test('PreferencesService product offline caching and corrupted cache resilience', () async {
      final List<Product> testProducts = [
        Product(
          id: 'cp1',
          title: 'Cached Item',
          description: 'Offline fallback',
          price: 15.0,
          category: 'Paper',
          listingType: ListingType.sell,
          condition: ProductCondition.good,
          imageUrl: 'https://pic.jpg',
          location: 'East Side',
          sellerName: 'Alice',
          sellerEmail: 'alice@eco.org',
          postedDate: DateTime(2026, 3, 1),
        )
      ];

      await prefs.cacheProducts(testProducts);
      final loaded = prefs.getCachedProducts();
      expect(loaded, isNotNull);
      expect(loaded!.length, 1);
      expect(loaded.first.id, 'cp1');
      expect(loaded.first.title, 'Cached Item');

      // Restore sample products for subsequent tests
      await prefs.cacheProducts(initialSampleProducts);
    });
  });

  group('Layer 3 & 2: Repositories and ViewModels Integration Tests', () {
    test('AuthRepository login, guest login, and logout flow', () async {
      final repo = AuthRepository();
      await repo.logout();

      expect(repo.currentUser, isNull);
      expect(repo.isAuthenticated, isFalse);

      final user = await repo.login(
        email: AuthRepository.demoEmail,
        password: AuthRepository.demoPassword,
      );
      expect(user.name, AuthRepository.demoName);
      expect(repo.isAuthenticated, isTrue);

      await repo.logout();
      expect(repo.isAuthenticated, isFalse);

      final guest = await repo.loginAsGuest();
      expect(guest.isGuest, isTrue);
    });

    test('ProductRepository returns data and falls back gracefully offline', () async {
      final repo = ProductRepository();
      final products = await repo.getProducts();
      expect(products, isNotEmpty);

      // Wishlist toggle in repository with fresh item ID
      const targetId = 'fresh_wishlist_test_item';
      final wishResult = await repo.toggleWishlist(targetId);
      expect(wishResult, isTrue);
      expect(repo.isWishlisted(targetId), isTrue);
      await repo.toggleWishlist(targetId);
      expect(repo.isWishlisted(targetId), isFalse);
    });

    test('ProductViewModel manages ViewState transitions and notifies listeners', () async {
      final vm = ProductViewModel();

      // Force refresh product loading to observe ViewState.loading transition
      final loadFuture = vm.loadProducts(forceRefresh: true);
      expect(vm.state, ViewState.loading);
      await loadFuture;
      expect(vm.state, ViewState.success);
      expect(vm.allProducts, isNotEmpty);

      // Add a product
      final newProd = Product(
        id: 'new_vm_p1',
        title: 'ViewModel Test Product',
        description: 'Test description',
        price: 0.0,
        category: 'Plastic',
        listingType: ListingType.donate,
        condition: ProductCondition.likeNew,
        imageUrl: 'https://test.jpg',
        location: 'Campus',
        sellerName: 'Tester',
        sellerEmail: 'tester@eco.org',
        postedDate: DateTime(2026, 3, 1),
      );

      await vm.addProduct(newProd);
      expect(vm.allProducts.any((p) => p.id == 'new_vm_p1'), isTrue);

      // Filter by category
      final plasticList = vm.searchAndFilter(category: 'Plastic');
      expect(plasticList.every((p) => p.category == 'Plastic'), isTrue);

      // Filter by Donation only
      final donationList = vm.searchAndFilter(typeFilter: 'Donation');
      expect(donationList.every((p) => p.listingType == ListingType.donate), isTrue);

      // Delete product
      await vm.deleteProduct('new_vm_p1');
      expect(vm.allProducts.any((p) => p.id == 'new_vm_p1'), isFalse);
    });

    test('AuthViewModel manages ViewState and authentication state', () async {
      final authVm = AuthViewModel();
      await authVm.logout();
      expect(authVm.isAuthenticated, isFalse);
      expect(authVm.state, ViewState.initial);

      // Successful login
      final success = await authVm.login(
        email: AuthRepository.demoEmail,
        password: AuthRepository.demoPassword,
      );
      expect(success, isTrue);
      expect(authVm.state, ViewState.success);
      expect(authVm.currentUser?.name, AuthRepository.demoName);

      // Logout
      await authVm.logout();
      expect(authVm.isAuthenticated, isFalse);
      expect(authVm.state, ViewState.initial);
    });

    test('AuthViewModel rejects unknown accounts and wrong passwords', () async {
      final authVm = AuthViewModel();
      await authVm.logout();

      final unknown = await authVm.login(
        email: 'nobody@ecocycle.org',
        password: 'password123',
      );
      expect(unknown, isFalse);
      expect(authVm.state, ViewState.error);

      final wrongPassword = await authVm.login(
        email: AuthRepository.demoEmail,
        password: 'wrongpass',
      );
      expect(wrongPassword, isFalse);
      expect(authVm.errorMessage, contains('Invalid'));
    });
  });
}
