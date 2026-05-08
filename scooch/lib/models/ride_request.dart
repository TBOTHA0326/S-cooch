enum RequestStatus { pending, accepted, declined }

class RideRequest {
  final String id;
  final String groupId;
  final String passengerId;
  final String passengerName;
  final RequestStatus status;
  final DateTime createdAt;

  const RideRequest({
    required this.id,
    required this.groupId,
    required this.passengerId,
    required this.passengerName,
    required this.status,
    required this.createdAt,
  });

  factory RideRequest.fromMap(Map<String, dynamic> map) {
    return RideRequest(
      id: map['id'] as String,
      groupId: map['group_id'] as String,
      passengerId: map['passenger_id'] as String,
      passengerName: map['passenger_name'] as String? ?? 'Unknown',
      status: RequestStatus.values.firstWhere(
        (e) => e.name == (map['status'] as String? ?? 'pending'),
        orElse: () => RequestStatus.pending,
      ),
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'group_id': groupId,
      'passenger_id': passengerId,
      'passenger_name': passengerName,
      'status': status.name,
    };
  }
}
