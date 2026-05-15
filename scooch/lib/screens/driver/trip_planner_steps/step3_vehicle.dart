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
  late int _maxPassengers;

  static const _fuelTypes = ['Petrol 95', 'Petrol 98', 'Diesel', 'E10', 'LPG'];

  @override
  void initState() {
    super.initState();
    _makeCtrl = TextEditingController(text: widget.trip.vehicleMake ?? '');
    _modelCtrl = TextEditingController(text: widget.trip.vehicleModel ?? '');
    _tankCtrl = TextEditingController(text: widget.trip.tankCapacityL?.toString() ?? '');
    _consumptionCtrl = TextEditingController(text: widget.trip.consumptionLper100km?.toString() ?? '');
    _fuelType = widget.trip.fuelType ?? 'Petrol 95';
    _useAutoCalc = widget.trip.useAutoCalc;
    _maxPassengers = widget.trip.maxPassengers;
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
      maxPassengers: _maxPassengers,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Vehicle & Capacity', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 6),
        Text(
          'Set your seat count and optionally add vehicle details for auto-cost calculation.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 24),

        // ── Max passengers ────────────────────────────────────────────────
        Text('Passengers you can take', style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.divider),
          ),
          child: Row(
            children: [
              const Icon(Icons.airline_seat_recline_normal_rounded, color: AppColors.primary, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$_maxPassengers passenger${_maxPassengers == 1 ? '' : 's'}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'Total car: ${_maxPassengers + 1} people (incl. you)',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  _CounterButton(
                    icon: Icons.remove,
                    onTap: _maxPassengers > 1
                        ? () => setState(() { _maxPassengers--; _updateTrip(); })
                        : null,
                  ),
                  const SizedBox(width: 6),
                  _CounterButton(
                    icon: Icons.add,
                    onTap: _maxPassengers < 7
                        ? () => setState(() { _maxPassengers++; _updateTrip(); })
                        : null,
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),
        Text('Vehicle details (optional)', style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 10),

        // ── Vehicle fields ────────────────────────────────────────────────
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _makeCtrl,
                decoration: const InputDecoration(labelText: 'Make', hintText: 'Toyota', prefixIcon: Icon(Icons.directions_car_outlined)),
                onChanged: (_) => _updateTrip(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _modelCtrl,
                decoration: const InputDecoration(labelText: 'Model', hintText: 'Fortuner', prefixIcon: Icon(Icons.directions_car_outlined)),
                onChanged: (_) => _updateTrip(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          value: _fuelType,
          decoration: const InputDecoration(labelText: 'Fuel type', prefixIcon: Icon(Icons.local_gas_station_outlined)),
          items: _fuelTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
          onChanged: (val) => setState(() { _fuelType = val!; _updateTrip(); }),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _tankCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Tank (L)', hintText: '60', prefixIcon: Icon(Icons.water_drop_outlined)),
                onChanged: (_) => _updateTrip(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _consumptionCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'L/100km', hintText: '8.5', prefixIcon: Icon(Icons.trending_down)),
                onChanged: (_) => _updateTrip(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.info.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.info.withValues(alpha: 0.25)),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline_rounded, color: AppColors.info, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Vehicle details unlock auto fuel-cost calculation. All fields are optional.',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.info),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CounterButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _CounterButton({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: enabled ? AppColors.primary : AppColors.divider,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: enabled ? Colors.white : AppColors.textTertiary, size: 18),
      ),
    );
  }
}
