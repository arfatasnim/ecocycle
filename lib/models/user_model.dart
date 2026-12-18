/// UserModel stores the authenticated user's profile and sustainability stats.
class UserModel {
  final String id;
  final String name;
  final String email;
  final String bio;
  final int ecoPoints;
  final double carbonSavedKg;
  final int listedItemsCount;
  final int reusedItemsCount;
  final int donationCount;
  final String avatarUrl;
  final bool isGuest;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.bio = 'Passionate about zero-waste living, circular economy, and giving pre-loved goods a second life. 🌱',
    this.ecoPoints = 840,
    this.carbonSavedKg = 42.5,
    this.listedItemsCount = 4,
    this.reusedItemsCount = 7,
    this.donationCount = 3,
    this.avatarUrl = '',
    this.isGuest = false,
  });

  /// Sustainability impact tier based on Eco Points
  String get impactLevel {
    if (ecoPoints >= 1000) return 'Eco Champion 🌍';
    if (ecoPoints >= 600) return 'Planet Guardian 🌱';
    if (ecoPoints >= 300) return 'Green Pioneer 🌿';
    return 'Eco Explorer 🍃';
  }

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? bio,
    int? ecoPoints,
    double? carbonSavedKg,
    int? listedItemsCount,
    int? reusedItemsCount,
    int? donationCount,
    String? avatarUrl,
    bool? isGuest,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      bio: bio ?? this.bio,
      ecoPoints: ecoPoints ?? this.ecoPoints,
      carbonSavedKg: carbonSavedKg ?? this.carbonSavedKg,
      listedItemsCount: listedItemsCount ?? this.listedItemsCount,
      reusedItemsCount: reusedItemsCount ?? this.reusedItemsCount,
      donationCount: donationCount ?? this.donationCount,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isGuest: isGuest ?? this.isGuest,
    );
  }

  /// Converts the UserModel into a JSON Map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'bio': bio,
      'ecoPoints': ecoPoints,
      'carbonSavedKg': carbonSavedKg,
      'listedItemsCount': listedItemsCount,
      'reusedItemsCount': reusedItemsCount,
      'donationCount': donationCount,
      'avatarUrl': avatarUrl,
      'isGuest': isGuest,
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

  /// Creates a UserModel defensively from a JSON Map
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Eco Member',
      email: json['email']?.toString() ?? '',
      bio: json['bio'] as String? ??
          'Passionate about zero-waste living, circular economy, and giving pre-loved goods a second life. 🌱',
      ecoPoints: _parseInt(json['ecoPoints'], 100),
      carbonSavedKg: _parseDouble(json['carbonSavedKg'], 5.0),
      listedItemsCount: _parseInt(json['listedItemsCount'], 0),
      reusedItemsCount: _parseInt(json['reusedItemsCount'], 0),
      donationCount: _parseInt(json['donationCount'], 0),
      avatarUrl: json['avatarUrl'] as String? ?? '',
      isGuest: json['isGuest'] == true || json['isGuest'] == 'true',
    );
  }
}
