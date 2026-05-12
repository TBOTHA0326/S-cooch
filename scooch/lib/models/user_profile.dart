class UserProfile {
  final String id;
  final String email;
  final String displayName;
  final String nickname;
  final String role; // 'Driver', 'Passenger', 'Both'
  final String homeArea;
  final String destination;
  final String departureTime;
  final String returnTime;
  final String? vehicleMake;
  final String? vehicleModel;
  final int? vehicleSeats;
  final String? avatarUrl;
  final String? currentMood;
  final int totalRides;
  final double fuelSavedLitres;
  final bool onboardingComplete;
  final DateTime createdAt;
  final double? fuelConsumption;
  final double? fuelPricePerLitre;
  // Community & trust fields
  final String? communityType;    // 'university', 'company', 'estate', etc.
  final String? communityName;    // e.g. 'VUT', 'Sasol', 'Clearwater Estate'
  final bool isVerified;          // ID/employer verified
  final bool womenOnly;           // women-only trips preference
  final String? idVerifiedAt;
  final String? employerVerifiedAt;

  const UserProfile({
    required this.id,
    required this.email,
    required this.displayName,
    required this.nickname,
    required this.role,
    required this.homeArea,
    required this.destination,
    required this.departureTime,
    required this.returnTime,
    this.vehicleMake,
    this.vehicleModel,
    this.vehicleSeats,
    this.avatarUrl,
    this.currentMood,
    this.totalRides = 0,
    this.fuelSavedLitres = 0,
    this.onboardingComplete = false,
    required this.createdAt,
    this.fuelConsumption,
    this.fuelPricePerLitre,
    this.communityType,
    this.communityName,
    this.isVerified = false,
    this.womenOnly = false,
    this.idVerifiedAt,
    this.employerVerifiedAt,
  });

  bool get isDriver => role == 'Driver' || role == 'Both';
  bool get isPassenger => role == 'Passenger' || role == 'Both';

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'] as String,
      email: map['email'] as String,
      displayName: map['display_name'] as String,
      nickname: map['nickname'] as String? ?? '',
      role: map['role'] as String? ?? 'Passenger',
      homeArea: map['home_area'] as String? ?? '',
      destination: map['destination'] as String? ?? '',
      departureTime: map['departure_time'] as String? ?? '07:00',
      returnTime: map['return_time'] as String? ?? '17:00',
      vehicleMake: map['vehicle_make'] as String?,
      vehicleModel: map['vehicle_model'] as String?,
      vehicleSeats: map['vehicle_seats'] as int?,
      avatarUrl: map['avatar_url'] as String?,
      currentMood: map['current_mood'] as String?,
      totalRides: map['total_rides'] as int? ?? 0,
      fuelSavedLitres: (map['fuel_saved_litres'] as num?)?.toDouble() ?? 0,
      onboardingComplete: map['onboarding_complete'] as bool? ?? false,
      createdAt: DateTime.parse(map['created_at'] as String),
      fuelConsumption: (map['fuel_consumption'] as num?)?.toDouble(),
      fuelPricePerLitre: (map['fuel_price_per_litre'] as num?)?.toDouble(),
      communityType: map['community_type'] as String?,
      communityName: map['community_name'] as String?,
      isVerified: map['is_verified'] as bool? ?? false,
      womenOnly: map['women_only'] as bool? ?? false,
      idVerifiedAt: map['id_verified_at'] as String?,
      employerVerifiedAt: map['employer_verified_at'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'email': email,
      'display_name': displayName,
      'nickname': nickname,
      'role': role,
      'home_area': homeArea,
      'destination': destination,
      'departure_time': departureTime,
      'return_time': returnTime,
      'vehicle_make': vehicleMake,
      'vehicle_model': vehicleModel,
      'vehicle_seats': vehicleSeats,
      'avatar_url': avatarUrl,
      'current_mood': currentMood,
      'total_rides': totalRides,
      'fuel_saved_litres': fuelSavedLitres,
      'onboarding_complete': onboardingComplete,
      'fuel_consumption': fuelConsumption,
      'fuel_price_per_litre': fuelPricePerLitre,
      'community_type': communityType,
      'community_name': communityName,
      'is_verified': isVerified,
      'women_only': womenOnly,
      'id_verified_at': idVerifiedAt,
      'employer_verified_at': employerVerifiedAt,
    };
  }

  UserProfile copyWith({
    String? displayName,
    String? nickname,
    String? role,
    String? homeArea,
    String? destination,
    String? departureTime,
    String? returnTime,
    String? vehicleMake,
    String? vehicleModel,
    int? vehicleSeats,
    String? avatarUrl,
    String? currentMood,
    int? totalRides,
    double? fuelSavedLitres,
    bool? onboardingComplete,
    double? fuelConsumption,
    double? fuelPricePerLitre,
    String? communityType,
    String? communityName,
    bool? isVerified,
    bool? womenOnly,
    String? idVerifiedAt,
    String? employerVerifiedAt,
  }) {
    return UserProfile(
      id: id,
      email: email,
      displayName: displayName ?? this.displayName,
      nickname: nickname ?? this.nickname,
      role: role ?? this.role,
      homeArea: homeArea ?? this.homeArea,
      destination: destination ?? this.destination,
      departureTime: departureTime ?? this.departureTime,
      returnTime: returnTime ?? this.returnTime,
      vehicleMake: vehicleMake ?? this.vehicleMake,
      vehicleModel: vehicleModel ?? this.vehicleModel,
      vehicleSeats: vehicleSeats ?? this.vehicleSeats,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      currentMood: currentMood ?? this.currentMood,
      totalRides: totalRides ?? this.totalRides,
      fuelSavedLitres: fuelSavedLitres ?? this.fuelSavedLitres,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      createdAt: createdAt,
      fuelConsumption: fuelConsumption ?? this.fuelConsumption,
      fuelPricePerLitre: fuelPricePerLitre ?? this.fuelPricePerLitre,
      communityType: communityType ?? this.communityType,
      communityName: communityName ?? this.communityName,
      isVerified: isVerified ?? this.isVerified,
      womenOnly: womenOnly ?? this.womenOnly,
      idVerifiedAt: idVerifiedAt ?? this.idVerifiedAt,
      employerVerifiedAt: employerVerifiedAt ?? this.employerVerifiedAt,
    );
  }
}
