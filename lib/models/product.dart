import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

enum ListingType {
  sell,
  donate,
}

enum ProductCondition {
  likeNew,
  good,
  fair,
}

enum ProductStatus {
  available,
  requested,
  sold,
  donated,
}

/// Product model representing an item listed on EcoCycle.
class Product {
  final String id;
  final String title;
  final String description;
  final double price;
  final ListingType listingType;
  final String category;
  final ProductCondition condition;
  final ProductStatus status;
  final String imageUrl;
  final String sellerName;
  final String sellerEmail;
  final String sellerAvatar;
  final double sellerRating;
  final String location;
  final DateTime postedDate;
  final bool isUserListing;
  final int savedCount;

  const Product({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.listingType,
    required this.category,
    required this.condition,
    this.status = ProductStatus.available,
    required this.imageUrl,
    required this.sellerName,
    required this.sellerEmail,
    this.sellerAvatar = '',
    this.sellerRating = 4.9,
    this.location = 'EcoHub Center',
    required this.postedDate,
    this.isUserListing = false,
    this.savedCount = 0,
  });

  /// True if the item is a free donation or priced at zero
  bool get isFree => listingType == ListingType.donate || price <= 0;

  /// User-friendly label for the item condition
  String get conditionLabel {
    switch (condition) {
      case ProductCondition.likeNew:
        return 'Like New';
      case ProductCondition.good:
        return 'Good';
      case ProductCondition.fair:
        return 'Fair';
    }
  }

  /// User-friendly label for the product status
  String get statusLabel {
    switch (status) {
      case ProductStatus.available:
        return 'Available';
      case ProductStatus.requested:
        return 'Requested';
      case ProductStatus.sold:
        return 'Sold';
      case ProductStatus.donated:
        return 'Donated';
    }
  }

  /// Color representing current product status
  Color get statusColor {
    switch (status) {
      case ProductStatus.available:
        return AppColors.available;
      case ProductStatus.requested:
        return AppColors.requested;
      case ProductStatus.sold:
        return AppColors.sold;
      case ProductStatus.donated:
        return AppColors.donated;
    }
  }

  /// Condition badge background color
  Color get conditionBadgeColor {
    switch (condition) {
      case ProductCondition.likeNew:
        return AppColors.secondaryLight;
      case ProductCondition.good:
        return AppColors.primaryContainer;
      case ProductCondition.fair:
        return AppColors.accentLight;
    }
  }

  /// Condition badge text color
  Color get conditionTextColor {
    switch (condition) {
      case ProductCondition.likeNew:
        return AppColors.primaryDark;
      case ProductCondition.good:
        return AppColors.primary;
      case ProductCondition.fair:
        return AppColors.accentDark;
    }
  }

  Product copyWith({
    String? id,
    String? title,
    String? description,
    double? price,
    ListingType? listingType,
    String? category,
    ProductCondition? condition,
    ProductStatus? status,
    String? imageUrl,
    String? sellerName,
    String? sellerEmail,
    String? sellerAvatar,
    double? sellerRating,
    String? location,
    DateTime? postedDate,
    bool? isUserListing,
    int? savedCount,
  }) {
    return Product(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      price: price ?? this.price,
      listingType: listingType ?? this.listingType,
      category: category ?? this.category,
      condition: condition ?? this.condition,
      status: status ?? this.status,
      imageUrl: imageUrl ?? this.imageUrl,
      sellerName: sellerName ?? this.sellerName,
      sellerEmail: sellerEmail ?? this.sellerEmail,
      sellerAvatar: sellerAvatar ?? this.sellerAvatar,
      sellerRating: sellerRating ?? this.sellerRating,
      location: location ?? this.location,
      postedDate: postedDate ?? this.postedDate,
      isUserListing: isUserListing ?? this.isUserListing,
      savedCount: savedCount ?? this.savedCount,
    );
  }

  /// Converts the Product into a JSON Map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'price': price,
      'listingType': listingType.name,
      'category': category,
      'condition': condition.name,
      'status': status.name,
      'imageUrl': imageUrl,
      'sellerName': sellerName,
      'sellerEmail': sellerEmail,
      'sellerAvatar': sellerAvatar,
      'sellerRating': sellerRating,
      'location': location,
      'postedDate': postedDate.toIso8601String(),
      'isUserListing': isUserListing,
      'savedCount': savedCount,
    };
  }

  static int _parseInt(dynamic value, int fallback) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  static double _parseDouble(dynamic value, double fallback) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? fallback;
    return fallback;
  }

  /// Creates a Product defensively from a JSON Map.
  /// Also accepts JSONPlaceholder post fields (`body` instead of `description`).
  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'EcoCycle Item',
      description: json['description']?.toString() ??
          json['body']?.toString() ??
          '',
      price: _parseDouble(json['price'], 0.0),
      listingType: _parseListingType(json['listingType']),
      category: json['category']?.toString() ?? 'General',
      condition: _parseCondition(json['condition']),
      status: _parseStatus(json['status']),
      imageUrl: json['imageUrl']?.toString() ?? '',
      sellerName: json['sellerName']?.toString() ?? 'Community Member',
      sellerEmail: json['sellerEmail']?.toString() ?? '',
      sellerAvatar: json['sellerAvatar']?.toString() ?? '',
      sellerRating: _parseDouble(json['sellerRating'], 4.9),
      location: json['location']?.toString() ?? 'EcoHub Center',
      postedDate: json['postedDate'] != null
          ? DateTime.tryParse(json['postedDate'].toString()) ?? DateTime.now()
          : DateTime.now(),
      isUserListing: json['isUserListing'] == true || json['isUserListing'] == 'true',
      savedCount: _parseInt(json['savedCount'], 0),
    );
  }

  static ListingType _parseListingType(dynamic value) {
    final str = value?.toString().toLowerCase().trim();
    if (str == 'donate' || str == 'free' || str == 'freedonations') {
      return ListingType.donate;
    }
    return ListingType.sell;
  }

  static ProductCondition _parseCondition(dynamic value) {
    final str = value?.toString().toLowerCase().trim();
    if (str == 'likenew' || str == 'like new' || str == 'mint') {
      return ProductCondition.likeNew;
    }
    if (str == 'fair' || str == 'used') {
      return ProductCondition.fair;
    }
    return ProductCondition.good;
  }

  /// Maps a JSONPlaceholder `/posts` item into an EcoCycle recycling listing.
  /// JSONPlaceholder only provides id, userId, title, and body.
  factory Product.fromApiPost(Map<String, dynamic> json) {
    final rawId = _parseInt(json['id'], 0);
    final userId = _parseInt(json['userId'], 1);
    final categories = ['Clothing', 'Electronics', 'Books', 'Home', 'Accessories'];
    final category = categories[rawId % categories.length];
    final isDonate = rawId % 3 == 0;
    final images = [
      'https://images.unsplash.com/photo-1576995853123-5a10305d93c0?w=600&auto=format&fit=crop&q=80',
      'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=600&auto=format&fit=crop&q=80',
      'https://images.unsplash.com/photo-1544716278-ca5e3f4abd8c?w=600&auto=format&fit=crop&q=80',
      'https://images.unsplash.com/photo-1485955900006-10f4d324d411?w=600&auto=format&fit=crop&q=80',
      'https://images.unsplash.com/photo-1553062407-98eeb64c6a62?w=600&auto=format&fit=crop&q=80',
    ];

    final rawTitle = json['title']?.toString() ?? 'Community recycle listing';
    final displayTitle = rawTitle.length > 42 ? '${rawTitle.substring(0, 42)}…' : rawTitle;

    return Product(
      id: 'api_$rawId',
      title: displayTitle,
      description: json['body']?.toString() ??
          'A community recycling listing fetched from the REST API.',
      price: isDonate ? 0 : (8 + (rawId % 40)).toDouble(),
      listingType: isDonate ? ListingType.donate : ListingType.sell,
      category: category,
      condition: rawId % 2 == 0 ? ProductCondition.good : ProductCondition.likeNew,
      imageUrl: images[rawId % images.length],
      sellerName: 'Community Member $userId',
      sellerEmail: 'member$userId@ecocycle.community',
      location: 'EcoHub Pickup Point',
      postedDate: DateTime.now().subtract(Duration(hours: rawId + 2)),
      savedCount: 4 + (rawId % 20),
    );
  }

  /// Numeric id used with JSONPlaceholder `/posts/{id}` endpoints.
  String get remoteApiId {
    if (id.startsWith('api_')) {
      return id.substring(4);
    }
    return '1';
  }

  static ProductStatus _parseStatus(dynamic value) {
    final str = value?.toString().toLowerCase().trim();
    if (str == 'requested' || str == 'pending') {
      return ProductStatus.requested;
    }
    if (str == 'sold') {
      return ProductStatus.sold;
    }
    if (str == 'donated') {
      return ProductStatus.donated;
    }
    return ProductStatus.available;
  }
}
