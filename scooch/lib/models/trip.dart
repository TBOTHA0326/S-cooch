class Trip {
  final String id;
  final String driverId;
  final String name;
  final String homeArea;
  final String destination;
  final double? distanceKm;
  final String schedule;
  final List<String> scheduleDays;
  final String departureTime;
  final String returnTime;
  final DateTime startDate;
  final DateTime? endDate;
  final String? vehicleMake;
  final String? vehicleModel;
  final int? tankCapacityL;
  final String? fuelType;
  final double? consumptionLper100km;
  final bool useAutoCalc;
  final double fuelCost;
  final double tollsCost;
  final double otherCost;
  final double totalCost;
  final double? costPerPassenger;
  final int maxPassengers;
  final bool recurringApproval;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? updatedAt;

  Trip({
    required this.id,
    required this.driverId,
    required this.name,
    required this.homeArea,
    required this.destination,
    this.distanceKm,
    required this.schedule,
    this.scheduleDays = const [],
    required this.departureTime,
    required this.returnTime,
    required this.startDate,
    this.endDate,
    this.vehicleMake,
    this.vehicleModel,
    this.tankCapacityL,
    this.fuelType,
    this.consumptionLper100km,
    this.useAutoCalc = false,
    this.fuelCost = 0,
    this.tollsCost = 0,
    this.otherCost = 0,
    this.totalCost = 0,
    this.costPerPassenger,
    this.maxPassengers = 3,
    this.recurringApproval = false,
    this.isActive = true,
    required this.createdAt,
    this.updatedAt,
  });

  Trip copyWith({
    String? id,
    String? driverId,
    String? name,
    String? homeArea,
    String? destination,
    double? distanceKm,
    String? schedule,
    List<String>? scheduleDays,
    String? departureTime,
    String? returnTime,
    DateTime? startDate,
    DateTime? endDate,
    String? vehicleMake,
    String? vehicleModel,
    int? tankCapacityL,
    String? fuelType,
    double? consumptionLper100km,
    bool? useAutoCalc,
    double? fuelCost,
    double? tollsCost,
    double? otherCost,
    double? totalCost,
    double? costPerPassenger,
    int? maxPassengers,
    bool? recurringApproval,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Trip(
      id: id ?? this.id,
      driverId: driverId ?? this.driverId,
      name: name ?? this.name,
      homeArea: homeArea ?? this.homeArea,
      destination: destination ?? this.destination,
      distanceKm: distanceKm ?? this.distanceKm,
      schedule: schedule ?? this.schedule,
      scheduleDays: scheduleDays ?? this.scheduleDays,
      departureTime: departureTime ?? this.departureTime,
      returnTime: returnTime ?? this.returnTime,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      vehicleMake: vehicleMake ?? this.vehicleMake,
      vehicleModel: vehicleModel ?? this.vehicleModel,
      tankCapacityL: tankCapacityL ?? this.tankCapacityL,
      fuelType: fuelType ?? this.fuelType,
      consumptionLper100km: consumptionLper100km ?? this.consumptionLper100km,
      useAutoCalc: useAutoCalc ?? this.useAutoCalc,
      fuelCost: fuelCost ?? this.fuelCost,
      tollsCost: tollsCost ?? this.tollsCost,
      otherCost: otherCost ?? this.otherCost,
      totalCost: totalCost ?? this.totalCost,
      costPerPassenger: costPerPassenger ?? this.costPerPassenger,
      maxPassengers: maxPassengers ?? this.maxPassengers,
      recurringApproval: recurringApproval ?? this.recurringApproval,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'driver_id': driverId,
      'name': name,
      'home_area': homeArea,
      'destination': destination,
      'distance_km': distanceKm,
      'schedule': schedule,
      'schedule_days': scheduleDays,
      'departure_time': departureTime,
      'return_time': returnTime,
      'start_date': startDate.toIso8601String().split('T')[0],
      'end_date': endDate?.toIso8601String().split('T')[0],
      'vehicle_make': vehicleMake,
      'vehicle_model': vehicleModel,
      'tank_capacity_l': tankCapacityL,
      'fuel_type': fuelType,
      'consumption_l_per_100km': consumptionLper100km,
      'use_auto_calc': useAutoCalc,
      'fuel_cost': fuelCost,
      'tolls_cost': tollsCost,
      'other_cost': otherCost,
      'cost_per_passenger': costPerPassenger,
      'max_passengers': maxPassengers,
      'recurring_approval': recurringApproval,
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  factory Trip.fromMap(Map<String, dynamic> map) {
    return Trip(
      id: map['id'] as String,
      driverId: map['driver_id'] as String,
      name: map['name'] as String,
      homeArea: map['home_area'] as String,
      destination: map['destination'] as String,
      distanceKm: map['distance_km'] as double?,
      schedule: map['schedule'] as String,
      scheduleDays: List<String>.from(map['schedule_days'] as List? ?? []),
      departureTime: map['departure_time'] as String,
      returnTime: map['return_time'] as String,
      startDate: DateTime.parse(map['start_date'] as String),
      endDate: map['end_date'] != null ? DateTime.parse(map['end_date'] as String) : null,
      vehicleMake: map['vehicle_make'] as String?,
      vehicleModel: map['vehicle_model'] as String?,
      tankCapacityL: map['tank_capacity_l'] as int?,
      fuelType: map['fuel_type'] as String?,
      consumptionLper100km: map['consumption_l_per_100km'] as double?,
      useAutoCalc: map['use_auto_calc'] as bool? ?? false,
      fuelCost: (map['fuel_cost'] as num?)?.toDouble() ?? 0,
      tollsCost: (map['tolls_cost'] as num?)?.toDouble() ?? 0,
      otherCost: (map['other_cost'] as num?)?.toDouble() ?? 0,
      totalCost: (map['total_cost'] as num?)?.toDouble() ?? 0,
      costPerPassenger: (map['cost_per_passenger'] as num?)?.toDouble(),
      maxPassengers: map['max_passengers'] as int? ?? 3,
      recurringApproval: map['recurring_approval'] as bool? ?? false,
      isActive: map['is_active'] as bool? ?? true,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: map['updated_at'] != null ? DateTime.parse(map['updated_at'] as String) : null,
    );
  }
}
