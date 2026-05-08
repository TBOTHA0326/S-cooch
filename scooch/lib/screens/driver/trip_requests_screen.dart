import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../models/ride_request.dart';
import '../../providers/trip_requests_provider.dart';
import '../../widgets/common/scooch_card.dart';
import '../../widgets/common/avatar_widget.dart';

class TripRequestsScreen extends StatefulWidget {
  final String tripId;
  const TripRequestsScreen({required this.tripId, super.key});

  @override
  State<TripRequestsScreen> createState() => _TripRequestsScreenState();
}

class _TripRequestsScreenState extends State<TripRequestsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<TripRequestsProvider>().loadPendingRequestsForTrip(widget.tripId);
  }

  @override
  Widget build(BuildContext context) {
    final requests = context.watch<TripRequestsProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ride Requests'),
        centerTitle: true,
        elevation: 0,
      ),
      body: SafeArea(
        child: requests.loading
            ? const Center(child: CircularProgressIndicator())
            : requests.pendingRequests.isEmpty
                ? _EmptyState()
                : RefreshIndicator(
                    onRefresh: () async =>
                        context.read<TripRequestsProvider>().loadPendingRequestsForTrip(widget.tripId),
                    child: ListView.builder(
                      padding: const EdgeInsets.all(24),
                      itemCount: requests.pendingRequests.length,
                      itemBuilder: (_, i) {
                        final req = requests.pendingRequests[i];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _RequestCard(request: req),
                        );
                      },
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
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox_outlined, color: AppColors.textSecondary, size: 48),
          const SizedBox(height: 16),
          Text('No requests yet', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            'Passengers will appear here when they request to join.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _RequestCard extends StatefulWidget {
  final RideRequest request;
  const _RequestCard({required this.request});

  @override
  State<_RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends State<_RequestCard> {
  bool _responding = false;

  Future<void> _handleApprove() async {
    setState(() => _responding = true);
    final success = await context
        .read<TripRequestsProvider>()
        .approveRequest(widget.request.id, widget.request.tripId);
    if (!mounted) return;
    setState(() => _responding = false);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Request approved!'), duration: Duration(seconds: 2)),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to approve'), duration: Duration(seconds: 2)),
      );
    }
  }

  Future<void> _handleDecline() async {
    setState(() => _responding = true);
    final success = await context.read<TripRequestsProvider>().declineRequest(widget.request.id);
    if (!mounted) return;
    setState(() => _responding = false);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Request declined'), duration: Duration(seconds: 2)),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to decline'), duration: Duration(seconds: 2)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScoochCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AvatarWidget(
                avatarUrl: widget.request.passengerAvatarUrl,
                displayName: widget.request.passengerName ?? 'Passenger',
                size: 44,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.request.passengerNickname?.isNotEmpty == true
                          ? widget.request.passengerNickname!
                          : widget.request.passengerName ?? 'Unknown',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Requested ${_formatDate(widget.request.createdAt)}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.info.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.info.withValues(alpha: 0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.location_on_outlined, color: AppColors.info, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Pickup: ${widget.request.pickupLocation}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.info),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                if (widget.request.pickupDiversionKm != null && widget.request.pickupDiversionKm! > 0) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.straighten, color: AppColors.warning, size: 16),
                      const SizedBox(width: 8),
                      Text(
                        'Diversion: +${widget.request.pickupDiversionKm!.toStringAsFixed(1)} km',
                        style: Theme.of(context)
                            .textTheme
                            .labelSmall
                            ?.copyWith(color: AppColors.warning, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _responding ? null : _handleDecline,
                  icon: const Icon(Icons.thumb_down_outlined),
                  label: const Text('Decline'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: BorderSide(color: AppColors.error.withValues(alpha: 0.5)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _responding ? null : _handleApprove,
                  icon: _responding
                      ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.thumb_up_outlined),
                  label: const Text('Approve'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}
