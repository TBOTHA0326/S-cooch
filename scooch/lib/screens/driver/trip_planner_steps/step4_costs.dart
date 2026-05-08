import 'package:flutter/material.dart';
import '../../../core/theme.dart';
import '../../../models/trip.dart';
import '../../../services/fuel_pricing_service.dart';

class Step4Costs extends StatefulWidget {
  final Trip trip;
  final Function(Trip) onUpdate;

  const Step4Costs({required this.trip, required this.onUpdate, super.key});

  @override
  State<Step4Costs> createState() => _Step4CostsState();
}

class _Step4CostsState extends State<Step4Costs> {
  late TextEditingController _fuelCtrl;
  late TextEditingController _tollsCtrl;
  late TextEditingController _otherCtrl;
  late TextEditingController _costPerPassCtrl;
  bool _useAutoCalc = false;
  double? _autoCalculatedFuelCost;

  @override
  void initState() {
    super.initState();
    _useAutoCalc = widget.trip.useAutoCalc;
    _fuelCtrl = TextEditingController(text: widget.trip.fuelCost > 0 ? widget.trip.fuelCost.toStringAsFixed(2) : '');
    _tollsCtrl = TextEditingController(text: widget.trip.tollsCost > 0 ? widget.trip.tollsCost.toStringAsFixed(2) : '');
    _otherCtrl = TextEditingController(text: widget.trip.otherCost > 0 ? widget.trip.otherCost.toStringAsFixed(2) : '');
    _costPerPassCtrl = TextEditingController(text: widget.trip.costPerPassenger?.toStringAsFixed(2) ?? '');
    if (_useAutoCalc && widget.trip.distanceKm != null && widget.trip.consumptionLper100km != null) {
      _calculateFuelCostAuto();
    }
  }

  Future<void> _calculateFuelCostAuto() async {
    if (widget.trip.distanceKm == null || widget.trip.consumptionLper100km == null || widget.trip.fuelType == null) {
      return;
    }

    try {
      final fuelPrice = await FuelPricingService.getFuelPrice(widget.trip.fuelType!);
      final calculatedCost = FuelPricingService.calculateFuelCost(
        widget.trip.distanceKm!,
        widget.trip.consumptionLper100km!,
        fuelPrice,
      );

      if (mounted) {
        setState(() {
          _autoCalculatedFuelCost = calculatedCost;
          _fuelCtrl.text = calculatedCost.toStringAsFixed(2);
          _updateTrip();
        });
      }
    } catch (e) {
      // Silently fail, user can enter manually
    }
  }

  @override
  void dispose() {
    _fuelCtrl.dispose();
    _tollsCtrl.dispose();
    _otherCtrl.dispose();
    _costPerPassCtrl.dispose();
    super.dispose();
  }

  void _updateTrip() {
    final fuelCost = double.tryParse(_fuelCtrl.text) ?? 0;
    final tollsCost = double.tryParse(_tollsCtrl.text) ?? 0;
    final otherCost = double.tryParse(_otherCtrl.text) ?? 0;
    final totalCost = fuelCost + tollsCost + otherCost;
    final costPerPass = double.tryParse(_costPerPassCtrl.text);

    widget.onUpdate(widget.trip.copyWith(
      useAutoCalc: _useAutoCalc,
      fuelCost: fuelCost,
      tollsCost: tollsCost,
      otherCost: otherCost,
      totalCost: totalCost,
      costPerPassenger: costPerPass,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final totalCost = (double.tryParse(_fuelCtrl.text) ?? 0) +
        (double.tryParse(_tollsCtrl.text) ?? 0) +
        (double.tryParse(_otherCtrl.text) ?? 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Trip Costs', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(
          'Break down your estimated costs',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 24),
        if (widget.trip.distanceKm != null && widget.trip.consumptionLper100km != null && widget.trip.fuelType != null)
          Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Auto-calculate fuel cost?', style: Theme.of(context).textTheme.labelMedium),
                  Switch(
                    value: _useAutoCalc,
                    onChanged: (val) {
                      setState(() {
                        _useAutoCalc = val;
                        if (val) {
                          _calculateFuelCostAuto();
                        }
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
          ),
        TextFormField(
          controller: _fuelCtrl,
          keyboardType: TextInputType.numberWithOptions(decimal: true),
          enabled: !_useAutoCalc,
          decoration: InputDecoration(
            labelText: 'Fuel cost',
            hintText: 'R0.00',
            prefixIcon: const Icon(Icons.local_gas_station_outlined),
            prefixText: 'R ',
            helperText: _useAutoCalc && _autoCalculatedFuelCost != null
                ? 'Auto-calculated based on fuel consumption'
                : null,
          ),
          onChanged: (_) => setState(_updateTrip),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _tollsCtrl,
          keyboardType: TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Tolls',
            hintText: 'R0.00',
            prefixIcon: Icon(Icons.toll_outlined),
            prefixText: 'R ',
          ),
          onChanged: (_) => setState(_updateTrip),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _otherCtrl,
          keyboardType: TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Other (parking, etc.)',
            hintText: 'R0.00',
            prefixIcon: Icon(Icons.more_horiz),
            prefixText: 'R ',
          ),
          onChanged: (_) => setState(_updateTrip),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Total trip cost:', style: Theme.of(context).textTheme.labelMedium),
                  Text(
                    'R${totalCost.toStringAsFixed(2)}',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 12),
              Text(
                'Cost per passenger (÷ ${widget.trip.maxPassengers} passengers + driver):',
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const SizedBox(height: 8),
              Text(
                'R${(totalCost / (widget.trip.maxPassengers + 1)).toStringAsFixed(2)}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.accent),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _costPerPassCtrl,
          keyboardType: TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Custom cost per passenger (optional)',
            hintText: 'Leave blank to use auto-calculated',
            prefixIcon: Icon(Icons.attach_money),
            prefixText: 'R ',
          ),
          onChanged: (_) => _updateTrip(),
        ),
      ],
    );
  }
}
