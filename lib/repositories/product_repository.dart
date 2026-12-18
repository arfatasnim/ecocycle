import 'dart:async';
import '../data/sample_products.dart';
import '../models/exchange_request.dart';
import '../models/product.dart';
import '../services/api_service.dart';
import '../services/preferences_service.dart';
import '../services/supabase_service.dart';
import 'auth_repository.dart';

/// Layer 3: ProductRepository
/// Acts as the Single Source of Truth for product listings, wishlist favorites,
/// and circular exchanges.
/// Coordinates data flow between Supabase Cloud BaaS (PostgreSQL + RLS),
/// remote REST API Service, and local PreferencesService.
/// Implements offline-first architecture with immediate in-memory responsiveness
/// and asynchronous write-through persistence.
class ProductRepository {
  final ApiService _apiService;
  final PreferencesService _prefsService;
  final AuthRepository _authRepo;
  final SupabaseService _supabaseService;

  // Singleton instance
  static final ProductRepository _instance = ProductRepository._internal();
  factory ProductRepository({
    ApiService? apiService,
    PreferencesService? preferencesService,
    AuthRepository? authRepository,
    SupabaseService? supabaseService,
  }) {
    if (apiService != null ||
        preferencesService != null ||
        authRepository != null ||
        supabaseService != null) {
      return ProductRepository._internal(
        apiService: apiService,
        preferencesService: preferencesService,
        authRepository: authRepository,
        supabaseService: supabaseService,
      );
    }
    return _instance;
  }

  ProductRepository._internal({
    ApiService? apiService,
    PreferencesService? preferencesService,
    AuthRepository? authRepository,
    SupabaseService? supabaseService,
  })  : _apiService = apiService ?? ApiService(),
        _prefsService = preferencesService ?? PreferencesService(),
        _authRepo = authRepository ?? AuthRepository(),
        _supabaseService = supabaseService ?? SupabaseService() {
    _initData();
  }

  // In-memory dataset
  List<Product> _products = [];
  Set<String> _wishlistIds = {};
  List<ExchangeRequest> _exchangeRequests = [];
  bool _hasFetchedRemote = false;

  void _initData() {
    // 1. Initial product dataset
    final cached = _prefsService.getCachedProducts();
    if (cached != null && cached.isNotEmpty) {
      _products = List<Product>.from(cached);
    } else {
      _products = List<Product>.from(initialSampleProducts);
    }

    // 2. Initial wishlist
    final wish = _prefsService.getWishlistIds();
    if (wish.isNotEmpty) {
      _wishlistIds = wish;
    } else {
      _wishlistIds = {'prod_2', 'prod_6'};
    }

    // 3. Initial exchanges
    final cachedEx = _prefsService.getCachedExchanges();
    if (cachedEx != null && cachedEx.isNotEmpty) {
      _exchangeRequests = List<ExchangeRequest>.from(cachedEx);
    } else {
      _exchangeRequests = [
        ExchangeRequest(
          id: 'req_1',
          product: _products.firstWhere(
            (p) => p.id == 'prod_8',
            orElse: () => _products.first,
          ),
          requestDate: DateTime.now().subtract(const Duration(hours: 18)),
          status: 'Pending',
          note: 'Hello! I would love this fleece for my morning bike commutes.',
        ),
      ];
    }
  }

  /// Synchronous in-memory products list
  List<Product> get allProducts => List.unmodifiable(_products);

  /// Fetch products: checks Supabase first if connected, then REST API,
  /// falling back seamlessly to offline local cache.
  Future<List<Product>> getProducts({bool forceRefresh = false}) async {
    if (!forceRefresh && _hasFetchedRemote) {
      return List.unmodifiable(_products);
    }

    // 1. If Supabase is connected, query PostgreSQL products
    if (_supabaseService.isInitialized) {
      try {
        final cloudRows = await _supabaseService.getProducts();
        if (cloudRows.isNotEmpty) {
          final cloudProducts = cloudRows.map((r) => Product.fromJson(r)).toList();
          _products = _mergeLocalAndRemote(cloudProducts);
          _hasFetchedRemote = true;
          await _prefsService.cacheProducts(_products);

          // Also hydrate wishlist from Supabase favorites
          final uid = _supabaseService.currentUserId;
          if (uid != null) {
            final favIds = await _supabaseService.getFavoriteProductIds(uid);
            if (favIds.isNotEmpty) {
              _wishlistIds.addAll(favIds);
              await _prefsService.saveWishlistIds(_wishlistIds);
            }
          }

          return List.unmodifiable(_products);
        }
      } catch (_) {
        // Fall back to REST/Cache if Supabase query encounters issues
      }
    }

    // 2. REST API / Demo fallback
    try {
      final responseData = await _apiService.get(
        'posts',
        queryParams: {'_limit': '8'},
      );
      final remoteProducts = _mapRemotePosts(responseData);
      _products = _mergeLocalAndRemote(remoteProducts);
      _hasFetchedRemote = true;
      await _prefsService.cacheProducts(_products);
      return List.unmodifiable(_products);
    } catch (error) {
      final cached = _prefsService.getCachedProducts();
      if (cached != null && cached.isNotEmpty) {
        _products = List<Product>.from(cached);
        return List.unmodifiable(_products);
      }
      if (_products.isNotEmpty) {
        return List.unmodifiable(_products);
      }
      if (error is ApiException) {
        rethrow;
      }
      throw const ApiException(
        'Could not load products. Please check your internet connection.',
        0,
      );
    }
  }

  List<Product> _mapRemotePosts(dynamic responseData) {
    if (responseData is! List) return [];
    final products = <Product>[];
    for (final item in responseData.take(8)) {
      if (item is Map<String, dynamic>) {
        products.add(Product.fromApiPost(item));
      } else if (item is Map) {
        products.add(Product.fromApiPost(Map<String, dynamic>.from(item)));
      }
    }
    return products;
  }

  /// Keep user-created listings and original sample items, then append remote posts.
  List<Product> _mergeLocalAndRemote(List<Product> remoteProducts) {
    final localKeepers = _products.where((product) {
      return product.isUserListing || product.id.startsWith('prod_');
    }).toList();

    if (localKeepers.isEmpty) {
      localKeepers.addAll(initialSampleProducts);
    }

    final merged = <Product>[...localKeepers];
    for (final remote in remoteProducts) {
      if (!merged.any((product) => product.id == remote.id)) {
        merged.add(remote);
      }
    }
    return merged;
  }

  /// Create new product listing (writes to Supabase PostgreSQL, REST, and cache)
  Future<Product> addProduct(Product product) async {
    // 1. Immediate in-memory addition
    _products.insert(0, product);

    // 2. Write-through to SharedPreferences offline cache
    await _prefsService.cacheProducts(_products);

    // 3. Update user's eco stats
    if (product.listingType == ListingType.donate) {
      await _authRepo.incrementDonationStats();
    } else {
      await _authRepo.incrementListingStats();
    }

    // 4. Supabase BaaS Insert
    if (_supabaseService.isInitialized) {
      try {
        final payload = product.toJson();
        final uid = _supabaseService.currentUserId;
        if (uid != null) {
          payload['user_id'] = uid;
        }
        await _supabaseService.insertProduct(payload);
      } catch (_) {
        // Offline resilience fallback
      }
    }

    // 5. REST API POST fallback
    try {
      await _apiService.post('posts', body: product.toJson());
    } on ApiException {
      // Offline fallback
    }

    return product;
  }

  /// Update an existing product listing
  Future<Product> updateProduct(Product updatedProduct) async {
    // 1. Update in-memory product
    final index = _products.indexWhere((p) => p.id == updatedProduct.id);
    if (index != -1) {
      _products[index] = updatedProduct;
    }

    // 2. Update any active exchanges referencing this product
    for (int i = 0; i < _exchangeRequests.length; i++) {
      if (_exchangeRequests[i].product.id == updatedProduct.id) {
        _exchangeRequests[i] = _exchangeRequests[i].copyWith(product: updatedProduct);
      }
    }

    // 3. Write-through to local cache
    await _prefsService.cacheProducts(_products);
    await _prefsService.cacheExchanges(_exchangeRequests);

    // 4. Supabase BaaS Update
    if (_supabaseService.isInitialized) {
      try {
        await _supabaseService.updateProduct(
          updatedProduct.id,
          updatedProduct.toJson(),
        );
      } catch (_) {
        // Offline resilience fallback
      }
    }

    // 5. REST API PUT
    try {
      await _apiService.put(
        'posts/${updatedProduct.remoteApiId}',
        body: updatedProduct.toJson(),
      );
    } on ApiException {
      // Offline fallback
    }

    return updatedProduct;
  }

  /// Remove an existing product listing
  Future<void> deleteProduct(String productId) async {
    // 1. Remove from in-memory lists
    _products.removeWhere((p) => p.id == productId);
    _wishlistIds.remove(productId);
    _exchangeRequests.removeWhere((r) => r.product.id == productId);

    // 2. Write-through to SharedPreferences
    await _prefsService.cacheProducts(_products);
    await _prefsService.saveWishlistIds(_wishlistIds);
    await _prefsService.cacheExchanges(_exchangeRequests);

    // 3. Supabase BaaS Delete
    if (_supabaseService.isInitialized) {
      try {
        await _supabaseService.deleteProduct(productId);
      } catch (_) {
        // Offline resilience fallback
      }
    }

    // 4. REST API DELETE
    try {
      final remoteId = productId.startsWith('api_') ? productId.substring(4) : '1';
      await _apiService.delete('posts/$remoteId');
    } on ApiException {
      // Offline fallback
    }
  }

  /// Update listing status (Available, Requested, Sold, Donated)
  Future<void> updateProductStatus(String productId, ProductStatus newStatus) async {
    final index = _products.indexWhere((p) => p.id == productId);
    if (index != -1) {
      final updated = _products[index].copyWith(status: newStatus);
      _products[index] = updated;
      await updateProduct(updated);
    }
  }

  /// Request an item from another user in circular exchange
  Future<ExchangeRequest> requestProduct(String productId, String note) async {
    final index = _products.indexWhere((p) => p.id == productId);
    if (index == -1) {
      throw const ApiException('Product not found for exchange request', 404);
    }

    // 1. Mark product as requested
    final updatedProduct = _products[index].copyWith(status: ProductStatus.requested);
    _products[index] = updatedProduct;

    // 2. Create ExchangeRequest
    final request = ExchangeRequest(
      id: 'req_${DateTime.now().millisecondsSinceEpoch}',
      product: updatedProduct,
      requestDate: DateTime.now(),
      status: 'Pending',
      note: note.isNotEmpty ? note : 'Interested in requesting this sustainable item.',
    );

    // 3. Update in-memory list & local cache
    _exchangeRequests.insert(0, request);
    await _prefsService.cacheProducts(_products);
    await _prefsService.cacheExchanges(_exchangeRequests);

    // 4. Supabase BaaS Insert
    if (_supabaseService.isInitialized) {
      try {
        await _supabaseService.insertExchangeRequest({
          'id': request.id,
          'product_id': updatedProduct.id,
          'product_title': updatedProduct.title,
          'note': request.note,
          'status': request.status,
        });
      } catch (_) {
        // Offline resilience fallback
      }
    }

    // 5. REST API POST
    try {
      await _apiService.post('posts', body: request.toJson());
    } on ApiException {
      // Offline fallback
    }

    return request;
  }

  // ==========================================
  // WISHLIST & FAVORITES (WRITE-THROUGH)
  // ==========================================

  /// Check if a product ID is wishlisted
  bool isWishlisted(String productId) {
    return _wishlistIds.contains(productId);
  }

  /// Toggle item in wishlist with write-through persistence
  Future<bool> toggleWishlist(String productId) async {
    final bool isAdded;
    if (_wishlistIds.contains(productId)) {
      _wishlistIds.remove(productId);
      isAdded = false;
      if (_supabaseService.isInitialized) {
        _supabaseService.removeFavorite(productId);
      }
    } else {
      _wishlistIds.add(productId);
      isAdded = true;
      if (_supabaseService.isInitialized) {
        _supabaseService.addFavorite(productId);
      }
    }

    // Update in-memory product savedCount
    final index = _products.indexWhere((p) => p.id == productId);
    if (index != -1) {
      final currentCount = _products[index].savedCount;
      _products[index] = _products[index].copyWith(
        savedCount: isAdded ? currentCount + 1 : (currentCount > 0 ? currentCount - 1 : 0),
      );
    }

    // Persist to local cache
    await _prefsService.saveWishlistIds(_wishlistIds);
    await _prefsService.cacheProducts(_products);

    return isAdded;
  }

  /// Retrieve all wishlisted products
  List<Product> getWishlistProducts() {
    return _products.where((p) => _wishlistIds.contains(p.id)).toList();
  }

  /// Retrieve all user's listings
  List<Product> getMyListings() {
    final currentUid = _supabaseService.currentUserId;
    if (currentUid != null) {
      return _products.where((p) => p.isUserListing || p.sellerEmail == _authRepo.currentUser?.email).toList();
    }
    return _products.where((p) => p.isUserListing).toList();
  }

  /// Retrieve all exchange requests
  List<ExchangeRequest> getMyExchanges() {
    return List.unmodifiable(_exchangeRequests);
  }

  /// Find single product by ID
  Product? getProductById(String id) {
    try {
      return _products.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Filter and search products
  List<Product> searchAndFilter({
    String query = '',
    String category = 'All',
    String typeFilter = 'All',
  }) {
    return _products.where((product) {
      final cleanQuery = query.trim().toLowerCase();
      final matchesQuery = cleanQuery.isEmpty ||
          product.title.toLowerCase().contains(cleanQuery) ||
          product.description.toLowerCase().contains(cleanQuery) ||
          product.category.toLowerCase().contains(cleanQuery) ||
          product.sellerName.toLowerCase().contains(cleanQuery);

      if (!matchesQuery) return false;

      if (category != 'All' &&
          product.category.toLowerCase() != category.toLowerCase()) {
        return false;
      }

      final cleanType = typeFilter.toLowerCase();
      if ((cleanType == 'for sale' || cleanType == 'sell') &&
          product.listingType != ListingType.sell) {
        return false;
      }
      if ((cleanType == 'free donations' || cleanType == 'donation' || cleanType == 'donate') &&
          product.listingType != ListingType.donate) {
        return false;
      }

      return true;
    }).toList();
  }
}
