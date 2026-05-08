import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../models/trip.dart';
import '../../providers/trips_provider.dart';

class TripAnalyticsScreen extends StatefulWidget {
  final String tripId;
  const TripAnalyticsScreen({required this.tripId, super.key});

  @override
  State<TripAnalyticsScreen> createState() => _TripAnalyticsScreenState();
}

class _TripAnalyticsScreenState extends State<TripAnalyticsScreen> {
  Trip? _trip;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadTrip();
  }

  Future<void> _loadTrip() async {
    try {
      final trip = await context.read<TripsProvider>().getTripById(widget.tripId);
      if (mounted) {
        setState(() {
          _trip = trip;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Trip Analytics')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_trip == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Trip Analytics')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, color: AppColors.error, size: 48),
              const SizedBox(height: 16),
              const Text('Trip not found'),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: () => context.go('/home'), child: const Text('Go Back')),
            ],
          ),
        ),
      );
    }

    final trip = _trip!;
    final estimatedFuelSavedLitres = trip.distanceKm != null && trip.consumptionLper100km != null
        ? (trip.distanceKm! * trip.consumptionLper100km! / 100)
        : 0.0;
    final estimatedCO2Saved = estimatedFuelSavedLitres * 2310 / 1000;
    final costPerPassenger = trip.totalCost / (trip.maxPassengers + 1);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trip Analytics'),
        centerTitle: true,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _AnalyticsCard(
              title: trip.name,
              subtitle: '${trip.homeArea} → ${trip.destination}',
              route: '${trip.homeArea} → ${trip.destination}',
              distance: trip.distanceKm?.toStringAsFixed(1) ?? 'N/A',
              schedule: trip.schedule,
            ),
            const SizedBox(height: 24),
            Text('Key Metrics', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MetricCard(
                    label: 'Per-Passenger Cost',
                    value: 'R${costPerPassenger.toStringAsFixed(2)}',
                    icon: Icons.attach_money,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricCard(
                    label: 'Estimated Fuel Used',
                    value: '${estimatedFuelSavedLitres.toStringAsFixed(1)}L',
                    icon: Icons.local_gas_station,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MetricCard(
                    label: 'Est. CO₂ Emissions',
                    value: '${estimatedCO2Saved.toStringAsFixed(1)}kg',
                    icon: Icons.eco,
                    color: AppColors.success,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricCard(
                    label: 'Max Passengers',
                    value: '${trip.maxPassengers}',
                    icon: Icons.people,
                    color: AppColors.info,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text('Trip Details', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.textSecondary.withValues(alpha: 0.1)),
              ),
              child: Column(
                children: [
                  _DetailRow('Schedule Type', trip.schedule),
                  _DetailRow('Departure Time', trip.departureTime),
                  _DetailRow('Return Time', trip.returnTime),
                  _DetailRow('Status', trip.isActive ? 'Active' : 'Inactive'),
                  if (trip.vehicleMake != null && trip.vehicleModel != null)
                    _DetailRow('Vehicle', '${trip.vehicleMake} ${trip.vehicleModel}'),
                  if (trip.consumptionLper100km != null)
                    _DetailRow('Consumption', '${trip.consumptionLper100km}L/100km'),
                  _DetailRow('Total Trip Cost', 'R${trip.totalCost.toStringAsFixed(2)}'),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text('Cost Breakdown', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
              ),
              child: Column(
                children: [
                  _CostBreakdownRow('Fuel', 'R${trip.fuelCost.toStringAsFixed(2)}'),
                  _CostBreakdownRow('Tolls', 'R${trip.tollsCost.toStringAsFixed(2)}'),
                  _CostBreakdownRow('Other', 'R${trip.otherCost.toStringAsFixed(2)}'),
                  const Divider(),
                  _CostBreakdownRow(
                    'Total',
                    'R${trip.totalCost.toStringAsFixed(2)}',
                    isBold: true,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Per Passenger', style: Theme.of(context).textTheme.labelMedium),
                      Text(
                        'R${costPerPassenger.toStringAsFixed(2)}',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.accent),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnalyticsCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String route;
  final String distance;
  final String schedule;

  const _AnalyticsCard({
    required this.title,
    required this.subtitle,
    required this.route,
    required this.distance,
    required this.schedule,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(subtitle, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.route, color: AppColors.primary, size: 16),
              const SizedBox(width: 8),
              Expanded(child: Text(route, style: Theme.of(context).textTheme.labelSmall)),
              const SizedBox(width: 16),
              Icon(Icons.straighten, color: AppColors.primary, size: 16),
              const SizedBox(width: 4),
              Text('$distance km', style: Theme.of(context).textTheme.labelSmall),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 4),
          Text(label, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.textSecondary)),
          Text(value, style: Theme.of(context).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _CostBreakdownRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;

  const _CostBreakdownRow(this.label, this.value, {this.isBold = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              color: isBold ? AppColors.primary : null,
            ),
          ),
        ],
      ),
    );
  }
}
