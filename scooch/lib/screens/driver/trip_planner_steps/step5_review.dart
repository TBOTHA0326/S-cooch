import 'package:flutter/material.dart';
import '../../../core/theme.dart';
import '../../../models/trip.dart';

class Step5Review extends StatelessWidget {
  final Trip trip;
  const Step5Review({required this.trip, super.key});

  String _formatSchedule() {
    switch (trip.schedule) {
      case 'daily':
        return 'Every day';
      case 'weekdays':
        return 'Weekdays (Mon-Fri)';
      case 'custom_days':
        return 'Custom: ${trip.scheduleDays.join(", ")}';
      case 'weekly':
        return 'Weekly';
      case 'monthly':
        return 'Monthly';
      default:
        return trip.schedule;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Review & Finalize', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(
          'Check your trip details before creating',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 24),
        _ReviewCard(
          title: 'Route',
          children: [
            _ReviewRow(label: 'Trip name', value: trip.name.isEmpty ? '—' : trip.name),
            _ReviewRow(label: 'From', value: trip.homeArea.isEmpty ? '—' : trip.homeArea),
            _ReviewRow(label: 'To', value: trip.destination.isEmpty ? '—' : trip.destination),
            if (trip.distanceKm != null) _ReviewRow(label: 'Distance', value: '${trip.distanceKm!.toStringAsFixed(1)} km'),
          ],
        ),
        const SizedBox(height: 12),
        _ReviewCard(
          title: 'Schedule',
          children: [
            _ReviewRow(label: 'Frequency', value: _formatSchedule()),
            _ReviewRow(label: 'Departure', value: trip.departureTime),
            _ReviewRow(label: 'Return', value: trip.returnTime),
            _ReviewRow(label: 'Start date', value: trip.startDate.toString().split(' ')[0]),
            if (trip.endDate != null) _ReviewRow(label: 'End date', value: trip.endDate.toString().split(' ')[0]),
          ],
        ),
        const SizedBox(height: 12),
        if (trip.vehicleMake != null || trip.vehicleModel != null || trip.fuelType != null)
          _ReviewCard(
            title: 'Vehicle',
            children: [
              if (trip.vehicleMake != null) _ReviewRow(label: 'Make', value: trip.vehicleMake!),
              if (trip.vehicleModel != null) _ReviewRow(label: 'Model', value: trip.vehicleModel!),
              if (trip.fuelType != null) _ReviewRow(label: 'Fuel type', value: trip.fuelType!),
              if (trip.tankCapacityL != null) _ReviewRow(label: 'Tank capacity', value: '${trip.tankCapacityL} L'),
              if (trip.consumptionLper100km != null) _ReviewRow(label: 'Consumption', value: '${trip.consumptionLper100km!.toStringAsFixed(1)} L/100km'),
            ],
          ),
        const SizedBox(height: 12),
        _ReviewCard(
          title: 'Costs & Passengers',
          children: [
            _ReviewRow(label: 'Fuel cost', value: 'R${trip.fuelCost.toStringAsFixed(2)}'),
            _ReviewRow(label: 'Tolls', value: 'R${trip.tollsCost.toStringAsFixed(2)}'),
            _ReviewRow(label: 'Other', value: 'R${trip.otherCost.toStringAsFixed(2)}'),
            _ReviewRow(label: 'Total cost', value: 'R${trip.totalCost.toStringAsFixed(2)}', isBold: true),
            const SizedBox(height: 8),
            _ReviewRow(
              label: 'Cost per passenger',
              value: trip.costPerPassenger != null
                  ? 'R${trip.costPerPassenger!.toStringAsFixed(2)}'
                  : 'R${(trip.totalCost / (trip.maxPassengers + 1)).toStringAsFixed(2)}',
              isBold: true,
            ),
            const SizedBox(height: 8),
            _ReviewRow(label: 'Max passengers', value: '${trip.maxPassengers}'),
          ],
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.check_circle, color: AppColors.success, size: 20),
                  const SizedBox(width: 8),
                  Text('Ready to create!', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.success)),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Your trip will be visible to passengers matching your route and schedule.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.success),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _ReviewCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.textSecondary.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;

  const _ReviewRow({required this.label, required this.value, this.isBold = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          Text(
            value,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.w600 : FontWeight.normal,
              color: isBold ? AppColors.primary : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
