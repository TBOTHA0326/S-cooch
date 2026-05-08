import 'package:flutter/material.dart';
import '../../../core/theme.dart';
import '../../../models/trip.dart';

class Step1Basics extends StatefulWidget {
  final Trip trip;
  final Function(Trip) onUpdate;

  const Step1Basics({required this.trip, required this.onUpdate, super.key});

  @override
  State<Step1Basics> createState() => _Step1BasicsState();
}

class _Step1BasicsState extends State<Step1Basics> {
  late TextEditingController _nameCtrl;
  late TextEditingController _homeCtrl;
  late TextEditingController _destCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.trip.name);
    _homeCtrl = TextEditingController(text: widget.trip.homeArea);
    _destCtrl = TextEditingController(text: widget.trip.destination);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _homeCtrl.dispose();
    _destCtrl.dispose();
    super.dispose();
  }

  void _updateTrip() {
    widget.onUpdate(widget.trip.copyWith(
      name: _nameCtrl.text,
      homeArea: _homeCtrl.text,
      destination: _destCtrl.text,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Trip Basics', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(
          'Name your route and set pickup/destination locations',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 24),
        TextFormField(
          controller: _nameCtrl,
          decoration: const InputDecoration(
            labelText: 'Trip name',
            hintText: 'e.g., "Monday-Friday to Office"',
            prefixIcon: Icon(Icons.label_outline),
          ),
          onChanged: (_) => _updateTrip(),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _homeCtrl,
          decoration: const InputDecoration(
            labelText: 'Pickup location',
            hintText: 'e.g., "Sandton"',
            prefixIcon: Icon(Icons.location_on_outlined),
          ),
          onChanged: (_) => _updateTrip(),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _destCtrl,
          decoration: const InputDecoration(
            labelText: 'Destination',
            hintText: 'e.g., "Johannesburg CBD"',
            prefixIcon: Icon(Icons.location_on_outlined),
          ),
          onChanged: (_) => _updateTrip(),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.info.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.info.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline, color: AppColors.info, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tip: Use recognizable area names or landmarks for better matching with passengers.',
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
