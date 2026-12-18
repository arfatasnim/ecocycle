import 'package:flutter/foundation.dart';
import '../models/exchange_request.dart';
import '../models/product.dart';
import '../repositories/product_repository.dart';
import '../services/api_service.dart';
import 'view_state.dart';

/// Layer 2: ProductViewModel
/// Manages application states (initial, loading, success, error) for EcoCycle's
/// product catalog, wishlist, user listings, and circular exchanges.
/// Communicates with ProductRepository (Layer 3) and informs UI (Layer 1) via notifyListeners().
class ProductViewModel extends ChangeNotifier {
  final ProductRepository _repository;

  // Singleton instance
  static final ProductViewModel _instance = ProductViewModel._internal();
  factory ProductViewModel({ProductRepository? repository}) {
    if (repository != null) {
      return ProductViewModel._internal(repository: repository);
    }
    return _instance;
  }

  ProductViewModel._internal({ProductRepository? repository})
      : _repository = repository ?? ProductRepository() {
    _products = List<Product>.from(_repository.allProducts);
    loadProducts();
  }

  ViewState _state = ViewState.initial;
  String? _errorMessage;
  List<Product> _products = [];

  ViewState get state => _state;
  bool get isLoading => _state == ViewState.loading;
  bool get isError => _state == ViewState.error;
  String? get errorMessage => _errorMessage;

  /// All currently active products
  List<Product> get allProducts => List.unmodifiable(_products);

  /// Featured items for the Home dashboard (items saved 15+ times)
  List<Product> get featuredProducts =>
      _products.where((p) => p.savedCount >= 15).toList();

  /// Recently added items sorted by postedDate
  List<Product> get recentlyAddedProducts {
    final sorted = List<Product>.from(_products)
      ..sort((a, b) => b.postedDate.compareTo(a.postedDate));
    return sorted.take(6).toList();
  }

  /// Current user's wishlisted items
  List<Product> get wishlistProducts => _repository.getWishlistProducts();

  /// Items listed by the current user
  List<Product> get myListings => _repository.getMyListings();

  /// Outgoing / incoming circular exchanges
  List<ExchangeRequest> get myExchanges => _repository.getMyExchanges();

  /// Check if a product ID is wishlisted
  bool isWishlisted(String productId) => _repository.isWishlisted(productId);

  /// REST GET: Fetch products from backend with loading and error states
  Future<void> loadProducts({bool forceRefresh = false}) async {
    // Only show full loading spinner if we don't already have data in memory
    if (_products.isEmpty || forceRefresh) {
      _state = ViewState.loading;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final fetched = await _repository.getProducts(forceRefresh: forceRefresh);
      _products = List<Product>.from(fetched);
      _state = ViewState.success;
      _errorMessage = null;
      notifyListeners();
    } on ApiException catch (e) {
      _products = List<Product>.from(_repository.allProducts);
      _state = _products.isNotEmpty ? ViewState.success : ViewState.error;
      _errorMessage = _products.isNotEmpty
          ? 'Showing saved items. Could not refresh from the server.'
          : e.message;
      notifyListeners();
    } catch (e) {
      _products = List<Product>.from(_repository.allProducts);
      _state = _products.isNotEmpty ? ViewState.success : ViewState.error;
      _errorMessage = _products.isNotEmpty
          ? 'Showing saved items. Could not refresh from the server.'
          : 'Could not load products. Please check your internet connection.';
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// REST POST: Add new product listing
  Future<bool> addProduct(Product product) async {
    try {
      await _repository.addProduct(product);
      _products = List<Product>.from(_repository.allProducts);
      _state = ViewState.success;
      notifyListeners();
      return true;
    } catch (e) {
      _products = List<Product>.from(_repository.allProducts);
      _state = ViewState.success;
      notifyListeners();
      return true;
    }
  }

  /// REST PUT: Update an existing product listing
  Future<bool> updateProduct(Product product) async {
    try {
      await _repository.updateProduct(product);
      _products = List<Product>.from(_repository.allProducts);
      _state = ViewState.success;
      notifyListeners();
      return true;
    } catch (e) {
      _products = List<Product>.from(_repository.allProducts);
      _state = ViewState.success;
      notifyListeners();
      return true;
    }
  }

  /// REST DELETE: Delete a product listing
  Future<bool> deleteProduct(String productId) async {
    try {
      await _repository.deleteProduct(productId);
      _products = List<Product>.from(_repository.allProducts);
      _state = ViewState.success;
      notifyListeners();
      return true;
    } catch (e) {
      _products = List<Product>.from(_repository.allProducts);
      notifyListeners();
      return true;
    }
  }

  /// REST PUT: Update listing status
  Future<bool> updateProductStatus(String productId, ProductStatus newStatus) async {
    try {
      await _repository.updateProductStatus(productId, newStatus);
      _products = List<Product>.from(_repository.allProducts);
      notifyListeners();
      return true;
    } catch (e) {
      _products = List<Product>.from(_repository.allProducts);
      notifyListeners();
      return true;
    }
  }

  /// REST POST: Request product in circular exchange
  Future<bool> requestProduct(String productId, String note) async {
    try {
      await _repository.requestProduct(productId, note);
      _products = List<Product>.from(_repository.allProducts);
      notifyListeners();
      return true;
    } catch (e) {
      _products = List<Product>.from(_repository.allProducts);
      notifyListeners();
      return true;
    }
  }

  /// Wishlist toggle with write-through persistence
  Future<void> toggleWishlist(String productId) async {
    await _repository.toggleWishlist(productId);
    _products = List<Product>.from(_repository.allProducts);
    notifyListeners();
  }

  /// Search and filter products
  List<Product> searchAndFilter({
    String query = '',
    String category = 'All',
    String typeFilter = 'All',
  }) {
    return _repository.searchAndFilter(
      query: query,
      category: category,
      typeFilter: typeFilter,
    );
  }

  /// Find product by ID
  Product? getProductById(String id) {
    return _repository.getProductById(id);
  }
}
