class PassengerPost {
  final String id;
  final String passengerId;
  final String passengerName;
  final String homeArea;
  final String destination;
  final String departureTime;
  final String returnTime;
  final String? notes;
  final bool isActive;
  final DateTime createdAt;

  // Optional joined fields
  final String? avatarUrl;
  final String? nickname;

  const PassengerPost({
    required this.id,
    required this.passengerId,
    required this.passengerName,
    required this.homeArea,
    required this.destination,
    required this.departureTime,
    required this.returnTime,
    this.notes,
    required this.isActive,
    required this.createdAt,
    this.avatarUrl,
    this.nickname,
  });

  factory PassengerPost.fromMap(Map<String, dynamic> map) {
    final profile = map['profiles'] as Map<String, dynamic>?;
    return PassengerPost(
      id: map['id'] as String,
      passengerId: map['passenger_id'] as String,
      passengerName: profile?['display_name'] as String? ?? map['passenger_name'] as String,
      homeArea: map['home_area'] as String,
      destination: map['destination'] as String,
      departureTime: map['departure_time'] as String,
      returnTime: map['return_time'] as String? ?? '17:00',
      notes: map['notes'] as String?,
      isActive: map['is_active'] as bool? ?? true,
      createdAt: DateTime.parse(map['created_at'] as String),
      avatarUrl: profile?['avatar_url'] as String?,
      nickname: profile?['nickname'] as String?,
    );
  }

  Map<String, dynamic> toInsertMap() {
    return {
      'passenger_id': passengerId,
      'passenger_name': passengerName,
      'home_area': homeArea,
      'destination': destination,
      'departure_time': departureTime,
      'return_time': returnTime,
      'notes': notes,
    };
  }

  String get displayName => (nickname != null && nickname!.isNotEmpty) ? nickname! : passengerName;
}
