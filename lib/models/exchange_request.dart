import 'product.dart';

/// ExchangeRequest models an item request in the circular economy flow.
class ExchangeRequest {
  final String id;
  final Product product;
  final DateTime requestDate;
  final String status; // 'Pending', 'Accepted', 'Completed'
  final String note;

  const ExchangeRequest({
    required this.id,
    required this.product,
    required this.requestDate,
    this.status = 'Pending',
    this.note = '',
  });

  ExchangeRequest copyWith({
    String? id,
    Product? product,
    DateTime? requestDate,
    String? status,
    String? note,
  }) {
    return ExchangeRequest(
      id: id ?? this.id,
      product: product ?? this.product,
      requestDate: requestDate ?? this.requestDate,
      status: status ?? this.status,
      note: note ?? this.note,
    );
  }

  /// Converts the ExchangeRequest into a JSON Map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'product': product.toJson(),
      'requestDate': requestDate.toIso8601String(),
      'status': status,
      'note': note,
    };
  }

  /// Creates an ExchangeRequest defensively from a JSON Map
  factory ExchangeRequest.fromJson(Map<String, dynamic> json) {
    return ExchangeRequest(
      id: json['id']?.toString() ?? '',
      product: json['product'] != null && json['product'] is Map<String, dynamic>
          ? Product.fromJson(json['product'] as Map<String, dynamic>)
          : Product(
              id: 'unknown',
              title: 'Eco Product',
              description: '',
              price: 0,
              listingType: ListingType.donate,
              category: 'General',
              condition: ProductCondition.good,
              imageUrl: '',
              sellerName: '',
              sellerEmail: '',
              postedDate: DateTime.now(),
            ),
      requestDate: json['requestDate'] != null
          ? DateTime.tryParse(json['requestDate'].toString()) ?? DateTime.now()
          : DateTime.now(),
      status: json['status'] as String? ?? 'Pending',
      note: json['note'] as String? ?? '',
    );
  }
}
