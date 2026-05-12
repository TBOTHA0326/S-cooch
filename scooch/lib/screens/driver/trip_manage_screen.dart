import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../models/trip.dart';
import '../../providers/trips_provider.dart';
import '../../providers/trip_requests_provider.dart';
import '../../services/supabase_service.dart';
import '../../widgets/common/scooch_card.dart';
import '../../widgets/common/avatar_widget.dart';

class TripManageScreen extends StatefulWidget {
  final String tripId;
  const TripManageScreen({required this.tripId, super.key});

  @override
  State<TripManageScreen> createState() => _TripManageScreenState();
}

class _TripManageScreenState extends State<TripManageScreen> with SingleTickerProviderStateMixin {
  Trip? _trip;
  bool _loadingTrip = true;
  List<Map<String, dynamic>> _passengers = [];
  bool _loadingPassengers = true;
  late final TabController _tabs = TabController(length: 2, vsync: this);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final tripsProvider = context.read<TripsProvider>();
    final requestsProvider = context.read<TripRequestsProvider>();

    final trip = await tripsProvider.getTripById(widget.tripId);
    if (mounted) setState(() { _trip = trip; _loadingTrip = false; });

    await requestsProvider.loadPendingRequestsForTrip(widget.tripId);

    try {
      final passengers = await SupabaseService.getTripPassengers(widget.tripId);
      if (mounted) setState(() { _passengers = passengers; _loadingPassengers = false; });
    } catch (_) {
      if (mounted) setState(() => _loadingPassengers = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingTrip) {
      return Scaffold(appBar: AppBar(title: const Text('Manage trip')), body: const Center(child: CircularProgressIndicator()));
    }
    if (_trip == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Manage trip')),
        body: Center(child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: AppColors.error, size: 48),
            const SizedBox(height: 16),
            const Text('Trip not found'),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: () => context.go('/driver/trips'), child: const Text('Back to trips')),
          ],
        )),
      );
    }

    final trip = _trip!;
    final requests = context.watch<TripRequestsProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(trip.name),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/driver/trips')),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.go('/driver/trip/${trip.id}/edit'),
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart_outlined),
            onPressed: () => context.go('/driver/trip/${trip.id}/analytics'),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          tabs: [
            Tab(text: 'Passengers (${_passengers.length})'),
            Tab(text: 'Requests (${requests.pendingRequests.length})'),
          ],
        ),
      ),
      body: Column(
        children: [
          _TripSummaryBanner(trip: trip),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                _PassengersList(passengers: _passengers, loading: _loadingPassengers),
                _PendingRequestsList(tripId: widget.tripId),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TripSummaryBanner extends StatelessWidget {
  final Trip trip;
  const _TripSummaryBanner({required this.trip});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primary.withValues(alpha: 0.06),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      child: Row(
        children: [
          const Icon(Icons.route_outlined, color: AppColors.primary, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${trip.homeArea} → ${trip.destination}',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 12),
          const Icon(Icons.access_time, color: AppColors.primary, size: 16),
          const SizedBox(width: 4),
          Text(trip.departureTime, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 14)),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: trip.isActive ? AppColors.success.withValues(alpha: 0.12) : AppColors.textSecondary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              trip.isActive ? 'Active' : 'Paused',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: trip.isActive ? AppColors.success : AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _PassengersList extends StatelessWidget {
  final List<Map<String, dynamic>> passengers;
  final bool loading;
  const _PassengersList({required this.passengers, required this.loading});

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (passengers.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.08), shape: BoxShape.circle),
                child: const Icon(Icons.people_outline, color: AppColors.primary, size: 40),
              ),
              const SizedBox(height: 20),
              Text('No passengers yet', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text('Accepted requests will show up here.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary), textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(24),
      itemCount: passengers.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) => _PassengerTile(passenger: passengers[i], index: i),
    );
  }
}

class _PassengerTile extends StatelessWidget {
  final Map<String, dynamic> passenger;
  final int index;
  const _PassengerTile({required this.passenger, required this.index});

  @override
  Widget build(BuildContext context) {
    final profile = passenger['profiles'] as Map<String, dynamic>?;
    final name = profile?['display_name'] as String? ?? passenger['passenger_name'] as String? ?? 'Passenger';
    final nickname = profile?['nickname'] as String? ?? passenger['passenger_nickname'] as String? ?? '';
    final avatarUrl = profile?['avatar_url'] as String? ?? passenger['passenger_avatar_url'] as String?;
    final pickup = passenger['pickup_location'] as String? ?? '';
    final diversionKm = (passenger['pickup_diversion_km'] as num?)?.toDouble();

    return ScoochCard(
      child: Row(
        children: [
          AvatarWidget(avatarUrl: avatarUrl, displayName: name, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: Theme.of(context).textTheme.titleMedium),
                if (nickname.isNotEmpty)
                  Text(nickname, style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w500)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.place_outlined, size: 13, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Expanded(child: Text(pickup, style: Theme.of(context).textTheme.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ],
                ),
                if (diversionKm != null && diversionKm > 0)
                  Text('+${diversionKm.toStringAsFixed(1)} km diversion', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
            child: const Text('On board', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.success)),
          ),
        ],
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: 50 * index)).slideY(begin: 0.04, end: 0);
  }
}

class _PendingRequestsList extends StatelessWidget {
  final String tripId;
  const _PendingRequestsList({required this.tripId});

  @override
  Widget build(BuildContext context) {
    final requests = context.watch<TripRequestsProvider>();

    if (requests.loading) return const Center(child: CircularProgressIndicator());

    if (requests.pendingRequests.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.08), shape: BoxShape.circle),
                child: const Icon(Icons.check_circle_outline, color: AppColors.success, size: 40),
              ),
              const SizedBox(height: 20),
              Text('All caught up!', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text('No pending ride requests at the moment.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary), textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(24),
      itemCount: requests.pendingRequests.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) {
        final req = requests.pendingRequests[i];
        return ScoochCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AvatarWidget(avatarUrl: req.passengerAvatarUrl, displayName: req.passengerName ?? 'Passenger', size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(req.passengerName ?? 'Passenger', style: Theme.of(context).textTheme.titleMedium),
                        if (req.passengerNickname != null && req.passengerNickname!.isNotEmpty)
                          Text(req.passengerNickname!, style: const TextStyle(fontSize: 12, color: AppColors.primary)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: AppColors.warning.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                    child: const Text('Pending', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.warning)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.place_outlined, size: 14, color: AppColors.textSecondary),
                  const SizedBox(width: 6),
                  Expanded(child: Text('Pickup: ${req.pickupLocation}', style: Theme.of(context).textTheme.bodyMedium)),
                ],
              ),
              if (req.pickupDiversionKm != null && req.pickupDiversionKm! > 0) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.route_outlined, size: 14, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Text('+${req.pickupDiversionKm!.toStringAsFixed(1)} km diversion', style: Theme.of(context).textTheme.bodyMedium),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => context.read<TripRequestsProvider>().declineRequest(req.id),
                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.error, side: const BorderSide(color: AppColors.error)),
                      child: const Text('Decline'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => context.read<TripRequestsProvider>().approveRequest(req.id, tripId),
                      child: const Text('Accept'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ).animate().fadeIn(delay: Duration(milliseconds: 50 * i)).slideY(begin: 0.04, end: 0);
      },
    );
  }
}
