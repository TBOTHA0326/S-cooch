enum RequestStatus { pending, accepted, declined }

class RideRequest {
  final String id;
  final String tripId;
  final String passengerId;
  final String pickupLocation;
  final double? pickupDiversionKm;
  final RequestStatus status;
  final DateTime createdAt;
  final DateTime? respondedAt;
  final String? passengerName;
  final String? passengerNickname;
  final String? passengerAvatarUrl;

  const RideRequest({
    required this.id,
    required this.tripId,
    required this.passengerId,
    required this.pickupLocation,
    this.pickupDiversionKm,
    required this.status,
    required this.createdAt,
    this.respondedAt,
    this.passengerName,
    this.passengerNickname,
    this.passengerAvatarUrl,
  });

  RideRequest copyWith({
    String? id,
    String? tripId,
    String? passengerId,
    String? pickupLocation,
    double? pickupDiversionKm,
    RequestStatus? status,
    DateTime? createdAt,
    DateTime? respondedAt,
    String? passengerName,
    String? passengerNickname,
    String? passengerAvatarUrl,
  }) {
    return RideRequest(
      id: id ?? this.id,
      tripId: tripId ?? this.tripId,
      passengerId: passengerId ?? this.passengerId,
      pickupLocation: pickupLocation ?? this.pickupLocation,
      pickupDiversionKm: pickupDiversionKm ?? this.pickupDiversionKm,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      respondedAt: respondedAt ?? this.respondedAt,
      passengerName: passengerName ?? this.passengerName,
      passengerNickname: passengerNickname ?? this.passengerNickname,
      passengerAvatarUrl: passengerAvatarUrl ?? this.passengerAvatarUrl,
    );
  }

  factory RideRequest.fromMap(Map<String, dynamic> map) {
    return RideRequest(
      id: map['id'] as String,
      tripId: map['trip_id'] as String,
      passengerId: map['passenger_id'] as String,
      pickupLocation: map['pickup_location'] as String,
      pickupDiversionKm: (map['pickup_diversion_km'] as num?)?.toDouble(),
      status: RequestStatus.values.firstWhere(
        (e) => e.name == (map['status'] as String? ?? 'pending'),
        orElse: () => RequestStatus.pending,
      ),
      createdAt: DateTime.parse(map['created_at'] as String),
      respondedAt: map['responded_at'] != null ? DateTime.parse(map['responded_at'] as String) : null,
      passengerName: map['passenger_name'] as String?,
      passengerNickname: map['passenger_nickname'] as String?,
      passengerAvatarUrl: map['passenger_avatar_url'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'trip_id': tripId,
      'passenger_id': passengerId,
      'pickup_location': pickupLocation,
      'pickup_diversion_km': pickupDiversionKm,
      'status': status.name,
      'created_at': createdAt.toIso8601String(),
      'responded_at': respondedAt?.toIso8601String(),
      'passenger_name': passengerName,
      'passenger_nickname': passengerNickname,
      'passenger_avatar_url': passengerAvatarUrl,
    };
  }
}
