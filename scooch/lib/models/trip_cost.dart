enum PaymentStatus { pending, paid }

class TripCost {
  final String id;
  final String groupId;
  final String driverId;
  final double totalCost;
  final double fuelCost;
  final double tollsCost;
  final double otherCost;
  final int passengerCount;
  final String notes;
  final DateTime tripDate;
  final DateTime createdAt;

  const TripCost({
    required this.id,
    required this.groupId,
    required this.driverId,
    required this.totalCost,
    required this.fuelCost,
    required this.tollsCost,
    required this.otherCost,
    required this.passengerCount,
    required this.notes,
    required this.tripDate,
    required this.createdAt,
  });

  double get perPersonCost => passengerCount > 0 ? totalCost / (passengerCount + 1) : totalCost;

  factory TripCost.fromMap(Map<String, dynamic> map) {
    return TripCost(
      id: map['id'] as String,
      groupId: map['group_id'] as String,
      driverId: map['driver_id'] as String,
      totalCost: (map['total_cost'] as num).toDouble(),
      fuelCost: (map['fuel_cost'] as num? ?? 0).toDouble(),
      tollsCost: (map['tolls_cost'] as num? ?? 0).toDouble(),
      otherCost: (map['other_cost'] as num? ?? 0).toDouble(),
      passengerCount: map['passenger_count'] as int? ?? 1,
      notes: map['notes'] as String? ?? '',
      tripDate: DateTime.parse(map['trip_date'] as String),
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'group_id': groupId,
      'driver_id': driverId,
      'total_cost': totalCost,
      'fuel_cost': fuelCost,
      'tolls_cost': tollsCost,
      'other_cost': otherCost,
      'passenger_count': passengerCount,
      'notes': notes,
      'trip_date': tripDate.toIso8601String(),
    };
  }
}

class PassengerPayment {
  final String id;
  final String tripCostId;
  final String passengerId;
  final String passengerName;
  final double amount;
  final PaymentStatus status;
  final DateTime? paidAt;

  const PassengerPayment({
    required this.id,
    required this.tripCostId,
    required this.passengerId,
    required this.passengerName,
    required this.amount,
    required this.status,
    this.paidAt,
  });

  factory PassengerPayment.fromMap(Map<String, dynamic> map) {
    return PassengerPayment(
      id: map['id'] as String,
      tripCostId: map['trip_cost_id'] as String,
      passengerId: map['passenger_id'] as String,
      passengerName: map['passenger_name'] as String? ?? 'Unknown',
      amount: (map['amount'] as num).toDouble(),
      status: map['status'] == 'paid' ? PaymentStatus.paid : PaymentStatus.pending,
      paidAt: map['paid_at'] != null ? DateTime.parse(map['paid_at'] as String) : null,
    );
  }
}
