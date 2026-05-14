class RideGroup {
  final String id;
  final String name;
  final String driverId;
  final String driverName;
  final String homeArea;
  final String destination;
  final String departureTime;
  final String returnTime;
  final int maxSeats;
  final int currentMembers;
  final bool isActive;
  final DateTime createdAt;
  final String? communityId;

  const RideGroup({
    required this.id,
    required this.name,
    required this.driverId,
    required this.driverName,
    required this.homeArea,
    required this.destination,
    required this.departureTime,
    required this.returnTime,
    required this.maxSeats,
    required this.currentMembers,
    required this.isActive,
    required this.createdAt,
    this.communityId,
  });

  bool get isFull => currentMembers >= maxSeats;
  int get availableSeats => maxSeats - currentMembers;

  factory RideGroup.fromMap(Map<String, dynamic> map) {
    return RideGroup(
      id: map['id'] as String,
      name: map['name'] as String,
      driverId: map['driver_id'] as String,
      driverName: map['driver_name'] as String? ?? 'Unknown Driver',
      homeArea: map['home_area'] as String,
      destination: map['destination'] as String,
      departureTime: map['departure_time'] as String,
      returnTime: map['return_time'] as String? ?? '17:00',
      maxSeats: map['max_seats'] as int? ?? 3,
      currentMembers: map['current_members'] as int? ?? 1,
      isActive: map['is_active'] as bool? ?? true,
      createdAt: DateTime.parse(map['created_at'] as String),
      communityId: map['community_id'] as String?,
    );
  }

  RideGroup copyWith({int? currentMembers}) {
    return RideGroup(
      id: id, name: name, driverId: driverId, driverName: driverName,
      homeArea: homeArea, destination: destination, departureTime: departureTime,
      returnTime: returnTime, maxSeats: maxSeats,
      currentMembers: currentMembers ?? this.currentMembers,
      isActive: isActive, createdAt: createdAt, communityId: communityId,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'driver_id': driverId,
      'driver_name': driverName,
      'home_area': homeArea,
      'destination': destination,
      'departure_time': departureTime,
      'return_time': returnTime,
      'max_seats': maxSeats,
      'current_members': currentMembers,
      'is_active': isActive,
      if (communityId != null) 'community_id': communityId,
    };
  }
}
