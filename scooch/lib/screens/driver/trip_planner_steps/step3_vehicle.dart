import 'package:flutter/material.dart';
import '../../../core/theme.dart';
import '../../../models/trip.dart';

class Step3Vehicle extends StatefulWidget {
  final Trip trip;
  final Function(Trip) onUpdate;

  const Step3Vehicle({required this.trip, required this.onUpdate, super.key});

  @override
  State<Step3Vehicle> createState() => _Step3VehicleState();
}

class _Step3VehicleState extends State<Step3Vehicle> {
  late TextEditingController _makeCtrl;
  late TextEditingController _modelCtrl;
  late TextEditingController _tankCtrl;
  late TextEditingController _consumptionCtrl;
  late String _fuelType;
  late bool _useAutoCalc;

  final _fuelTypes = ['Petrol 95', 'Petrol 98', 'Diesel', 'E10', 'LPG'];

  @override
  void initState() {
    super.initState();
    _makeCtrl = TextEditingController(text: widget.trip.vehicleMake ?? '');
    _modelCtrl = TextEditingController(text: widget.trip.vehicleModel ?? '');
    _tankCtrl = TextEditingController(text: widget.trip.tankCapacityL?.toString() ?? '');
    _consumptionCtrl = TextEditingController(text: widget.trip.consumptionLper100km?.toString() ?? '');
    _fuelType = widget.trip.fuelType ?? 'Petrol 95';
    _useAutoCalc = widget.trip.useAutoCalc;
  }

  @override
  void dispose() {
    _makeCtrl.dispose();
    _modelCtrl.dispose();
    _tankCtrl.dispose();
    _consumptionCtrl.dispose();
    super.dispose();
  }

  void _updateTrip() {
    widget.onUpdate(widget.trip.copyWith(
      vehicleMake: _makeCtrl.text.isEmpty ? null : _makeCtrl.text,
      vehicleModel: _modelCtrl.text.isEmpty ? null : _modelCtrl.text,
      tankCapacityL: _tankCtrl.text.isEmpty ? null : int.tryParse(_tankCtrl.text),
      consumptionLper100km: _consumptionCtrl.text.isEmpty ? null : double.tryParse(_consumptionCtrl.text),
      fuelType: _fuelType,
      useAutoCalc: _useAutoCalc,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Vehicle & Fuel (Optional)', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(
          'Add vehicle details to enable auto-cost calculation',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 24),
        TextFormField(
          controller: _makeCtrl,
          decoration: const InputDecoration(labelText: 'Vehicle make', hintText: 'e.g., Toyota', prefixIcon: Icon(Icons.directions_car_outlined)),
          onChanged: (_) => _updateTrip(),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _modelCtrl,
          decoration: const InputDecoration(labelText: 'Vehicle model', hintText: 'e.g., Fortuner', prefixIcon: Icon(Icons.directions_car_outlined)),
          onChanged: (_) => _updateTrip(),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          value: _fuelType,
          decoration: const InputDecoration(labelText: 'Fuel type', prefixIcon: Icon(Icons.local_gas_station_outlined)),
          items: _fuelTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
          onChanged: (val) => setState(() {
            _fuelType = val!;
            _updateTrip();
          }),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _tankCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Tank capacity (L)', hintText: 'e.g., 60', prefixIcon: Icon(Icons.water_drop_outlined)),
                onChanged: (_) => _updateTrip(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _consumptionCtrl,
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Consumption (L/100km)', hintText: 'e.g., 8.5', prefixIcon: Icon(Icons.trending_down)),
                onChanged: (_) => _updateTrip(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Icon(Icons.check_circle_outline, color: AppColors.success, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'All fields are optional. You can skip and enter costs manually.',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.success),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
