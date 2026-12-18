import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ecocycle_app/models/product.dart';
import 'package:ecocycle_app/services/api_service.dart';
import 'package:ecocycle_app/services/auth_service.dart';
import 'package:ecocycle_app/services/preferences_service.dart';
import 'package:ecocycle_app/services/product_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    ApiService.skipLiveNetwork = true;
    SharedPreferences.setMockInitialValues({});
    await PreferencesService().init();
  });

  group('AuthService Tests', () {
    late AuthService authService;

    setUp(() async {
      authService = AuthService();
      await authService.logout();
    });

    test('Initial auth state is unauthenticated', () {
      expect(authService.isAuthenticated, isFalse);
      expect(authService.currentUser, isNull);
    });

    test('Login with demo credentials succeeds', () async {
      final success = await authService.login(
        email: AuthService.demoEmail,
        password: AuthService.demoPassword,
      );
      expect(success, isTrue);
      expect(authService.isAuthenticated, isTrue);
      expect(authService.currentUser?.name, AuthService.demoName);
      expect(authService.currentUser?.ecoPoints, 840);
    });

    test('Guest login creates valid guest session', () async {
      await authService.loginAsGuest();
      expect(authService.isAuthenticated, isTrue);
      expect(authService.currentUser?.isGuest, isTrue);
      expect(authService.currentUser?.name, 'Eco Explorer');
    });

    test('Register creates new demo account session', () async {
      final success = await authService.register(
        name: 'Sarah Connor',
        email: 'sarah@eco.org',
        password: 'password123',
      );
      expect(success, isTrue);
      expect(authService.isAuthenticated, isTrue);
      expect(authService.currentUser?.name, 'Sarah Connor');
      expect(authService.currentUser?.ecoPoints, 100);
    });

    test('Logout clears session completely', () async {
      await authService.loginAsGuest();
      expect(authService.isAuthenticated, isTrue);
      await authService.logout();
      expect(authService.isAuthenticated, isFalse);
      expect(authService.currentUser, isNull);
    });
  });

  group('ProductService Tests', () {
    late ProductService productService;

    setUp(() {
      productService = ProductService();
    });

    test('Initial sample products loaded', () {
      expect(productService.allProducts.isNotEmpty, isTrue);
      expect(productService.allProducts.length, greaterThanOrEqualTo(10));
    });

    test('Search and filter by category works accurately', () {
      final books = productService.searchAndFilter(category: 'Books');
      expect(books.every((p) => p.category == 'Books'), isTrue);
      expect(books.isNotEmpty, isTrue);
    });

    test('Filter by Free Donations works accurately', () {
      final freeItems = productService.searchAndFilter(typeFilter: 'Free Donations');
      expect(freeItems.every((p) => p.isFree), isTrue);
    });

    test('Wishlist toggle adds and removes product', () async {
      const testId = 'prod_1';
      final initialWishlisted = productService.isWishlisted(testId);

      await productService.toggleWishlist(testId);
      expect(productService.isWishlisted(testId), !initialWishlisted);

      await productService.toggleWishlist(testId);
      expect(productService.isWishlisted(testId), initialWishlisted);
    });

    test('Add new product listing adds to user listings and all products', () async {
      final newProd = Product(
        id: 'test_new_prod_99',
        title: 'Reusable Glass Water Bottle',
        description: 'Eco friendly bottle made of borosilicate glass with bamboo lid.',
        price: 12.00,
        listingType: ListingType.sell,
        category: 'Home',
        condition: ProductCondition.likeNew,
        imageUrl: 'https://example.com/bottle.jpg',
        sellerName: 'Arfa Karim',
        sellerEmail: 'arfa@ecocycle.org',
        postedDate: DateTime.now(),
        isUserListing: true,
      );

      final initialCount = productService.allProducts.length;
      await productService.addProduct(newProd);

      expect(productService.allProducts.length, initialCount + 1);
      expect(productService.myListings.any((p) => p.id == 'test_new_prod_99'), isTrue);
    });

    test('Update product status updates state', () async {
      final product = productService.allProducts.first;
      await productService.updateProductStatus(product.id, ProductStatus.sold);

      final updated = productService.getProductById(product.id);
      expect(updated?.status, ProductStatus.sold);
    });

    test('Request product simulates exchange request', () async {
      final product = productService.allProducts.firstWhere((p) => !p.isUserListing);
      final initialRequests = productService.myExchanges.length;

      await productService.requestProduct(product.id, 'I would love to pick this up!');

      expect(productService.myExchanges.length, initialRequests + 1);
      final updated = productService.getProductById(product.id);
      expect(updated?.status, ProductStatus.requested);
    });

    test('Delete product removes item from all lists', () async {
      final product = productService.myListings.first;
      await productService.deleteProduct(product.id);

      expect(productService.getProductById(product.id), isNull);
      expect(productService.myListings.any((p) => p.id == product.id), isFalse);
    });
  });
}
