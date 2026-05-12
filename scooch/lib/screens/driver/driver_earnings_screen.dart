import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../providers/trips_provider.dart';
import '../../providers/auth_provider.dart';

class DriverEarningsScreen extends StatefulWidget {
  const DriverEarningsScreen({super.key});

  @override
  State<DriverEarningsScreen> createState() => _DriverEarningsScreenState();
}

class _DriverEarningsScreenState extends State<DriverEarningsScreen> {
  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    final auth = context.read<AuthProvider>();
    final driverId = auth.profile?.id ?? '';
    if (driverId.isNotEmpty) {
      context.read<TripsProvider>().loadDriverTrips(driverId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final trips = context.watch<TripsProvider>();
    final activeTrips = trips.trips.where((t) => t.isActive).toList();

    double totalEarnings = 0;
    double totalDistance = 0;
    double totalFuelCost = 0;
    int totalPassengers = 0;

    for (var trip in activeTrips) {
      totalEarnings += trip.totalCost;
      totalDistance += trip.distanceKm ?? 0;
      totalFuelCost += trip.fuelCost;
      totalPassengers += trip.maxPassengers;
    }

    final avgEarningsPerRide = activeTrips.isNotEmpty ? totalEarnings / activeTrips.length : 0;
    final profit = totalEarnings - totalFuelCost;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Earnings'),
        centerTitle: true,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/driver/trips'),
        ),
      ),
      body: SafeArea(
        child: trips.loading
            ? const Center(child: CircularProgressIndicator())
            : activeTrips.isEmpty
                ? _EmptyState()
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Summary', style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _EarningsCard(
                                label: 'Total Earnings',
                                value: 'R${totalEarnings.toStringAsFixed(2)}',
                                icon: Icons.attach_money,
                                color: AppColors.success,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _EarningsCard(
                                label: 'Avg per Trip',
                                value: 'R${avgEarningsPerRide.toStringAsFixed(2)}',
                                icon: Icons.trending_up,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _EarningsCard(
                                label: 'Net Profit',
                                value: 'R${profit.toStringAsFixed(2)}',
                                icon: Icons.account_balance,
                                color: AppColors.accent,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _EarningsCard(
                                label: 'Total Distance',
                                value: '${totalDistance.toStringAsFixed(0)} km',
                                icon: Icons.straighten,
                                color: AppColors.info,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Text('Breakdown', style: Theme.of(context).textTheme.titleLarge),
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
                              _BreakdownRow('Active Trips', '${activeTrips.length}'),
                              _BreakdownRow('Max Capacity', '$totalPassengers seats'),
                              _BreakdownRow('Total Revenue', 'R${totalEarnings.toStringAsFixed(2)}'),
                              _BreakdownRow('Fuel Costs', '-R${totalFuelCost.toStringAsFixed(2)}', isNegative: true),
                              const Divider(),
                              _BreakdownRow('Net Income', 'R${profit.toStringAsFixed(2)}', isBold: true),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text('Tips for More Earnings', style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 12),
                        _TipCard(
                          icon: Icons.people,
                          title: 'Maximize Capacity',
                          subtitle: 'Higher max passengers = more demand from riders',
                        ),
                        const SizedBox(height: 8),
                        _TipCard(
                          icon: Icons.schedule,
                          title: 'Regular Schedule',
                          subtitle: 'Recurring trips attract consistent passengers',
                        ),
                        const SizedBox(height: 8),
                        _TipCard(
                          icon: Icons.star_outline,
                          title: 'Build Reputation',
                          subtitle: 'Good ratings increase ride requests',
                        ),
                      ],
                    ),
                  ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.trending_down, color: AppColors.textSecondary, size: 48),
            const SizedBox(height: 16),
            Text('No active trips', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Create and activate trips to start earning.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: 200,
              child: ElevatedButton(
                onPressed: () => context.go('/driver/trip-planner'),
                child: const Text('Create trip'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EarningsCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _EarningsCard({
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

class _BreakdownRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;
  final bool isNegative;

  const _BreakdownRow(this.label, this.value, {this.isBold = false, this.isNegative = false});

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
              color: isBold ? AppColors.primary : (isNegative ? AppColors.error : null),
            ),
          ),
        ],
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _TipCard({required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(subtitle, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
