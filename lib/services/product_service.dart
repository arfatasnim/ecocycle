import 'package:flutter/foundation.dart';
import '../models/exchange_request.dart';
import '../models/product.dart';
import '../repositories/product_repository.dart';
import '../viewmodels/product_viewmodel.dart';

/// ProductService is maintained as a backward-compatible service facade,
/// delegating directly to ProductRepository (Layer 3) and ProductViewModel (Layer 2).
class ProductService extends ChangeNotifier {
  static final ProductService _instance = ProductService._internal();
  factory ProductService() => _instance;

  final ProductRepository _repository = ProductRepository();
  final ProductViewModel _viewModel = ProductViewModel();

  ProductService._internal() {
    _viewModel.addListener(notifyListeners);
  }

  List<Product> get allProducts => _repository.allProducts;
  List<Product> get featuredProducts => _viewModel.featuredProducts;
  List<Product> get recentlyAddedProducts => _viewModel.recentlyAddedProducts;
  List<Product> get wishlistProducts => _repository.getWishlistProducts();
  List<Product> get myListings => _repository.getMyListings();
  List<ExchangeRequest> get myExchanges => _repository.getMyExchanges();

  bool isWishlisted(String productId) => _repository.isWishlisted(productId);

  Future<void> toggleWishlist(String productId) {
    return _viewModel.toggleWishlist(productId);
  }

  Future<void> addProduct(Product product) async {
    await _viewModel.addProduct(product);
  }

  Future<void> updateProduct(Product updatedProduct) async {
    await _viewModel.updateProduct(updatedProduct);
  }

  Future<void> deleteProduct(String productId) async {
    await _viewModel.deleteProduct(productId);
  }

  Future<void> updateProductStatus(String productId, ProductStatus newStatus) async {
    await _viewModel.updateProductStatus(productId, newStatus);
  }

  Future<void> requestProduct(String productId, String note) async {
    await _viewModel.requestProduct(productId, note);
  }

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

  Product? getProductById(String id) {
    return _repository.getProductById(id);
  }
}
