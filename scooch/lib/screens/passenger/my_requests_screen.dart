import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/supabase_service.dart';

class MyRequestsScreen extends StatefulWidget {
  const MyRequestsScreen({super.key});

  @override
  State<MyRequestsScreen> createState() => _MyRequestsScreenState();
}

class _MyRequestsScreenState extends State<MyRequestsScreen> {
  List<Map<String, dynamic>> _requests = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final profile = context.read<AuthProvider>().profile;
    if (profile == null) return;
    setState(() => _loading = true);
    try {
      final data = await SupabaseService.getMyRideRequests(profile.id);
      if (mounted) setState(() => _requests = data);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cancel(String requestId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cancel request?'),
        content: const Text('This will remove your ride request.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep it')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel request', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await SupabaseService.cancelRideRequest(requestId);
      setState(() => _requests.removeWhere((r) => r['id'] == requestId));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e'), backgroundColor: AppColors.error));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My ride requests'),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/home')),
        actions: [IconButton(icon: const Icon(Icons.refresh_outlined), onPressed: _load)],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _requests.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [_EmptyRequests()],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(24),
                      itemCount: _requests.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (_, i) => _RequestCard(
                        request: _requests[i],
                        index: i,
                        onCancel: () => _cancel(_requests[i]['id'] as String),
                      ),
                    ),
            ),
    );
  }
}

class _EmptyRequests extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.08), shape: BoxShape.circle),
              child: const Icon(Icons.inbox_outlined, color: AppColors.primary, size: 48),
            ),
            const SizedBox(height: 24),
            Text('No ride requests yet', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Find a driver near you and send a ride request to get started.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => context.go('/matches'),
              icon: const Icon(Icons.search),
              label: const Text('Find a driver'),
            ),
          ],
        ),
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final Map<String, dynamic> request;
  final int index;
  final VoidCallback onCancel;

  const _RequestCard({required this.request, required this.index, required this.onCancel});

  Color _statusColor(String status) {
    switch (status) {
      case 'accepted': return AppColors.success;
      case 'declined': return AppColors.error;
      default: return AppColors.warning;
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'accepted': return Icons.check_circle_outline;
      case 'declined': return Icons.cancel_outlined;
      default: return Icons.hourglass_empty;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'accepted': return 'Accepted';
      case 'declined': return 'Declined';
      default: return 'Pending';
    }
  }

  String _timeAgo(String isoDate) {
    try {
      final dt = DateTime.parse(isoDate).toLocal();
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      return '${diff.inDays}d ago';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = request['status'] as String? ?? 'pending';
    final statusColor = _statusColor(status);
    final pickup = request['pickup_location'] as String? ?? '';
    final diversionKm = (request['pickup_diversion_km'] as num?)?.toDouble();
    final createdAt = request['created_at'] as String? ?? '';
    final trip = request['trips'] as Map<String, dynamic>?;
    final tripName = trip?['name'] as String?;
    final tripFrom = trip?['home_area'] as String?;
    final tripTo = trip?['destination'] as String?;
    final tripTime = trip?['departure_time'] as String?;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: statusColor.withValues(alpha: 0.3)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.1), shape: BoxShape.circle),
                child: Icon(_statusIcon(status), color: statusColor, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_statusLabel(status), style: TextStyle(fontWeight: FontWeight.bold, color: statusColor, fontSize: 14)),
                    Text(_timeAgo(createdAt), style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  ],
                ),
              ),
              if (status == 'pending')
                TextButton(
                  onPressed: onCancel,
                  style: TextButton.styleFrom(foregroundColor: AppColors.error, minimumSize: const Size(60, 32)),
                  child: const Text('Cancel', style: TextStyle(fontSize: 12)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (tripName != null) ...[
            _InfoLine(icon: Icons.directions_car_outlined, text: tripName),
            const SizedBox(height: 4),
          ],
          if (tripFrom != null && tripTo != null) ...[
            _InfoLine(icon: Icons.route_outlined, text: '$tripFrom → $tripTo'),
            const SizedBox(height: 4),
          ],
          if (tripTime != null) ...[
            _InfoLine(icon: Icons.schedule, text: 'Departs $tripTime'),
            const SizedBox(height: 4),
          ],
          _InfoLine(icon: Icons.place_outlined, text: 'Pickup: $pickup'),
          if (diversionKm != null && diversionKm > 0) ...[
            const SizedBox(height: 6),
            _InfoLine(icon: Icons.route_outlined, text: 'Diversion: ${diversionKm.toStringAsFixed(1)} km'),
          ],
          if (status == 'accepted') ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
              child: Row(
                children: [
                  const Icon(Icons.celebration_outlined, color: AppColors.success, size: 16),
                  const SizedBox(width: 8),
                  const Expanded(child: Text("You're in! The driver has accepted your request.", style: TextStyle(fontSize: 12, color: AppColors.success))),
                ],
              ),
            ),
          ],
          if (status == 'declined') ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: AppColors.error.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(10)),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: AppColors.error, size: 16),
                  const SizedBox(width: 8),
                  const Expanded(child: Text('Driver couldn\'t accommodate. Try finding another match.', style: TextStyle(fontSize: 12, color: AppColors.error))),
                ],
              ),
            ),
          ],
        ],
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: 50 * index)).slideY(begin: 0.05, end: 0);
  }
}

class _InfoLine extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InfoLine({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}
