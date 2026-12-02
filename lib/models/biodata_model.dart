class BiodataModel {
  final int id;
  final String playerCode;
  final String displayName;
  final String businessName;
  final String categoryCode;
  final String categoryName;
  final String? bio;
  final int level;
  final int exp;
  final int cash;
  final int reputation;
  final int? businessListingId;
  final String? tagline;
  final String? districtZone;
  final int? seatingCapacity;
  final bool isOpen;
  final int businessLevel;
  final int playerLevel;
  final double balance;
  final double qrisBalance;
  final double debitBalance;
  final int cupsSold;
  final int dayCount;
  final int stamina;
  final int maxStamina;

  BiodataModel({
    required this.id,
    required this.playerCode,
    required this.displayName,
    required this.businessName,
    required this.categoryCode,
    required this.categoryName,
    this.bio,
    required this.level,
    required this.exp,
    required this.cash,
    required this.reputation,
    this.businessListingId,
    this.tagline,
    this.districtZone,
    this.seatingCapacity,
    required this.isOpen,
    required this.businessLevel,
    required this.playerLevel,
    required this.balance,
    this.qrisBalance = 0,
    this.debitBalance = 0,
    required this.cupsSold,
    required this.dayCount,
    required this.stamina,
    required this.maxStamina,
  });

  factory BiodataModel.fromJson(Map<String, dynamic> json) {
    return BiodataModel(
      id: _toInt(json['id']),
      playerCode: json['player_code']?.toString() ?? '',
      displayName: json['display_name']?.toString() ?? '',
      businessName: json['business_name']?.toString() ?? '',
      categoryCode: json['category_code']?.toString() ?? 'coffee_shop',
      categoryName: json['category_name']?.toString() ?? 'Coffee Shop Simulator',
      bio: json['bio']?.toString(),
      level: _toInt(json['level'], fallback: 1),
      exp: _toInt(json['exp']),
      cash: _toInt(json['cash']),
      reputation: _toInt(json['reputation']),
      businessListingId: json['business_listing_id'] == null
          ? null
          : _toInt(json['business_listing_id']),
      tagline: json['tagline']?.toString(),
      districtZone: json['district_zone']?.toString(),
      seatingCapacity: json['seating_capacity'] == null
          ? null
          : _toInt(json['seating_capacity']),
      isOpen: json['is_open'] == true,
      businessLevel: _toInt(json['business_level'], fallback: 1),
      playerLevel: _toInt(json['player_level'], fallback: 1),
      balance: _toDouble(json['balance']),
      qrisBalance: _toDouble(json['qris_balance']),
      debitBalance: _toDouble(json['debit_balance']),
      cupsSold: _toInt(json['cups_sold']),
      dayCount: _toInt(json['day_count'], fallback: 1),
      stamina: _toInt(json['stamina'], fallback: 100),
      maxStamina: _toInt(json['max_stamina'], fallback: 100),
    );
  }

  BiodataModel copyWith({
    int? level,
    int? exp,
    int? cash,
    int? reputation,
    bool? isOpen,
    int? businessLevel,
    int? playerLevel,
    double? balance,
    double? qrisBalance,
    double? debitBalance,
    int? cupsSold,
    int? dayCount,
    int? stamina,
    int? maxStamina,
  }) {
    return BiodataModel(
      id: id,
      playerCode: playerCode,
      displayName: displayName,
      businessName: businessName,
      categoryCode: categoryCode,
      categoryName: categoryName,
      bio: bio,
      level: level ?? this.level,
      exp: exp ?? this.exp,
      cash: cash ?? this.cash,
      reputation: reputation ?? this.reputation,
      businessListingId: businessListingId,
      tagline: tagline,
      districtZone: districtZone,
      seatingCapacity: seatingCapacity,
      isOpen: isOpen ?? this.isOpen,
      businessLevel: businessLevel ?? this.businessLevel,
      playerLevel: playerLevel ?? this.playerLevel,
      balance: balance ?? this.balance,
      qrisBalance: qrisBalance ?? this.qrisBalance,
      debitBalance: debitBalance ?? this.debitBalance,
      cupsSold: cupsSold ?? this.cupsSold,
      dayCount: dayCount ?? this.dayCount,
      stamina: stamina ?? this.stamina,
      maxStamina: maxStamina ?? this.maxStamina,
    );
  }

  static int _toInt(dynamic val, {int fallback = 0}) {
    if (val == null) return fallback;
    if (val is int) return val;
    if (val is num) return val.toInt();
    return int.tryParse(val.toString()) ?? fallback;
  }

  static double _toDouble(dynamic val, {double fallback = 0.0}) {
    if (val == null) return fallback;
    if (val is double) return val;
    if (val is num) return val.toDouble();
    return double.tryParse(val.toString()) ?? fallback;
  }
}
