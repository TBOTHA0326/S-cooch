import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/trips_provider.dart';
import '../../widgets/common/scooch_card.dart';

class DriverTripsScreen extends StatefulWidget {
  const DriverTripsScreen({super.key});

  @override
  State<DriverTripsScreen> createState() => _DriverTripsScreenState();
}

class _DriverTripsScreenState extends State<DriverTripsScreen> {
  @override
  void initState() {
    super.initState();
    _loadTrips();
  }

  void _loadTrips() {
    final auth = context.read<AuthProvider>();
    final driverId = auth.profile?.id ?? '';
    if (driverId.isNotEmpty) {
      context.read<TripsProvider>().loadDriverTrips(driverId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final trips = context.watch<TripsProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My trips'),
        centerTitle: true,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/home')),
        actions: [
          IconButton(
            icon: const Icon(Icons.bar_chart_rounded),
            tooltip: 'Earnings',
            onPressed: () => context.go('/driver/earnings'),
          ),
        ],
      ),
      body: SafeArea(
        child: trips.loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: () async => _loadTrips(),
                child: trips.trips.isEmpty
                    ? const _EmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.all(24),
                        itemCount: trips.trips.length,
                        itemBuilder: (_, i) {
                          final trip = trips.trips[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _TripCard(trip: trip, onTap: () => context.go('/driver/trip/${trip.id}/manage')),
                          );
                        },
                      ),
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.go('/driver/trip-planner'),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
            child: const Icon(Icons.directions_car_outlined, color: AppColors.primary, size: 48),
          ),
          const SizedBox(height: 20),
          Text('No trips yet', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            'Create a trip for your daily commute. Passengers nearby can request to ride with you — splitting costs and saving fuel.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => context.go('/driver/trip-planner'),
              icon: const Icon(Icons.add_road_rounded),
              label: const Text('Create my first trip'),
            ),
          ),
          const SizedBox(height: 24),
          _HowItWorksBanner(),
        ],
      ),
    );
  }
}

class _HowItWorksBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('How it works', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 12),
          for (final item in [
            (Icons.add_circle_outline, '1. Create a trip', 'Set your route, departure time, and max passengers'),
            (Icons.person_add_outlined, '2. Accept passengers', 'Passengers nearby request to join your route'),
            (Icons.attach_money_rounded, '3. Split the costs', 'Fuel costs are split equally — everyone saves'),
          ]) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(item.$1, size: 18, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.$2, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      Text(item.$3, style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  final dynamic trip;
  final VoidCallback onTap;

  const _TripCard({required this.trip, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final trips = context.read<TripsProvider>();

    return ScoochCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(trip.name, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      '${trip.homeArea} → ${trip.destination}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: trip.isActive ? AppColors.success.withValues(alpha: 0.1) : AppColors.textSecondary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  trip.isActive ? 'Active' : 'Inactive',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: trip.isActive ? AppColors.success : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.schedule, color: AppColors.primary, size: 16),
              const SizedBox(width: 8),
              Text(trip.departureTime, style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(width: 16),
              Icon(Icons.straighten, color: AppColors.primary, size: 16),
              const SizedBox(width: 4),
              Text(
                trip.distanceKm != null ? '${trip.distanceKm.toStringAsFixed(1)} km' : 'N/A',
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const SizedBox(width: 16),
              Icon(Icons.attach_money, color: AppColors.accent, size: 16),
              const SizedBox(width: 4),
              Text(
                'R${trip.totalCost.toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => context.go('/driver/trip/${trip.id}/edit'),
                  child: const Text('Edit'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => context.go('/driver/trip/${trip.id}/manage'),
                  child: const Text('Manage'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: const Text('Toggle Trip Status'),
                        content: Text('${trip.isActive ? 'Deactivate' : 'Activate'} this trip?'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                          TextButton(
                            onPressed: () {
                              trips.toggleTripActive(trip.id, !trip.isActive);
                              Navigator.pop(context);
                            },
                            child: const Text('Confirm'),
                          ),
                        ],
                      ),
                    );
                  },
                  child: Text(trip.isActive ? 'Deactivate' : 'Activate'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
