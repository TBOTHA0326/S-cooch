import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../models/ride_group.dart';
import '../../models/trip_cost.dart';
import '../../providers/auth_provider.dart';
import '../../providers/groups_provider.dart';
import '../../services/supabase_service.dart';
import '../../widgets/common/scooch_card.dart';
import '../../widgets/common/section_header.dart';
import 'package:intl/intl.dart';

class GroupDetailScreen extends StatefulWidget {
  final String groupId;
  const GroupDetailScreen({super.key, required this.groupId});

  @override
  State<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends State<GroupDetailScreen> {
  RideGroup? _group;
  List<TripCost> _costs = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final groups = context.read<GroupsProvider>();
    try {
      final g = groups.myGroups.firstWhere((g) => g.id == widget.groupId);
      final costs = await SupabaseService.getGroupCosts(widget.groupId);
      setState(() {
        _group = g;
        _costs = costs;
      });
    } catch (_) {} finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.read<AuthProvider>().profile;
    final isDriver = _group?.driverId == profile?.id;

    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_group == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Group'), leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/groups'))),
        body: const Center(child: Text('Group not found')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_group!.name),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/groups')),
        actions: [
          if (isDriver)
            IconButton(
              icon: const Icon(Icons.receipt_long_outlined),
              tooltip: 'Record trip cost',
              onPressed: () => context.go('/groups/${widget.groupId}/cost'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          _GroupHeader(group: _group!),
          const SizedBox(height: 24),
          _RouteCard(group: _group!),
          const SizedBox(height: 24),
          SectionHeader(
            title: 'Trip costs',
            action: isDriver ? 'Add' : null,
            onAction: isDriver ? () => context.go('/groups/${widget.groupId}/cost') : null,
          ),
          const SizedBox(height: 12),
          if (_costs.isEmpty)
            ScoochCard(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Icon(Icons.receipt_outlined, color: AppColors.textSecondary, size: 36),
                      const SizedBox(height: 8),
                      Text('No trip costs recorded yet', style: Theme.of(context).textTheme.bodyMedium),
                    ],
                  ),
                ),
              ),
            )
          else
            ..._costs.map((c) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _CostCard(cost: c),
                )),
        ],
      ),
      floatingActionButton: !isDriver
          ? FloatingActionButton.extended(
              onPressed: _requestToJoin,
              backgroundColor: AppColors.primary,
              icon: const Icon(Icons.person_add_outlined, color: Colors.white),
              label: const Text('Request to join', style: TextStyle(color: Colors.white)),
            )
          : null,
    );
  }

  Future<void> _requestToJoin() async {
    final profile = context.read<AuthProvider>().profile;
    if (profile == null || _group == null) return;

    if (_group!.isFull) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This group is full'), backgroundColor: AppColors.error),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _JoinSheet(
        group: _group!,
        onJoin: () async {
          Navigator.pop(context);
          try {
            await SupabaseService.joinGroup(widget.groupId, profile.id);
            if (mounted) {
              setState(() => _group = _group!.copyWith(currentMembers: _group!.currentMembers + 1));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('You\'ve joined the lift club!'), backgroundColor: AppColors.success),
              );
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(e.toString().contains('duplicate') ? 'You\'re already in this group' : 'Failed to join: $e'), backgroundColor: AppColors.error),
              );
            }
          }
        },
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  final RideGroup group;
  const _GroupHeader({required this.group});

  @override
  Widget build(BuildContext context) {
    return ScoochCard(
      color: AppColors.primary.withValues(alpha: 0.06),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: const Icon(Icons.directions_car, color: AppColors.primary, size: 32),
          ),
          const SizedBox(height: 12),
          Text(group.name, style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text('Driver: ${group.driverName}', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _Pill(label: '${group.currentMembers}/${group.maxSeats + 1} members', color: AppColors.primary),
              const SizedBox(width: 8),
              _Pill(
                label: group.isFull ? 'Full' : '${group.availableSeats} open',
                color: group.isFull ? AppColors.error : AppColors.success,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final Color color;
  const _Pill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
    );
  }
}

class _RouteCard extends StatelessWidget {
  final RideGroup group;
  const _RouteCard({required this.group});

  @override
  Widget build(BuildContext context) {
    return ScoochCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Route', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          _RouteRow(icon: Icons.home_outlined, label: 'From', value: group.homeArea),
          Padding(
            padding: const EdgeInsets.only(left: 9),
            child: Container(width: 2, height: 20, color: AppColors.primary.withValues(alpha: 0.3)),
          ),
          _RouteRow(icon: Icons.place_outlined, label: 'To', value: group.destination),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _TimeChip(label: 'Departs', time: group.departureTime, icon: Icons.wb_sunny_outlined)),
              const SizedBox(width: 12),
              Expanded(child: _TimeChip(label: 'Returns', time: group.returnTime, icon: Icons.nights_stay_outlined)),
            ],
          ),
        ],
      ),
    );
  }
}

class _RouteRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _RouteRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 18),
        const SizedBox(width: 12),
        Text('$label: ', style: Theme.of(context).textTheme.bodyMedium),
        Expanded(child: Text(value, style: Theme.of(context).textTheme.bodyLarge, maxLines: 1, overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}

class _TimeChip extends StatelessWidget {
  final String label;
  final String time;
  final IconData icon;
  const _TimeChip({required this.label, required this.time, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 16),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              Text(time, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
            ],
          ),
        ],
      ),
    );
  }
}

class _CostCard extends StatefulWidget {
  final TripCost cost;
  const _CostCard({required this.cost});

  @override
  State<_CostCard> createState() => _CostCardState();
}

class _CostCardState extends State<_CostCard> {
  List<PassengerPayment> _payments = [];
  bool _expanded = false;
  bool _loading = false;

  Future<void> _loadPayments() async {
    setState(() => _loading = true);
    final payments = await SupabaseService.getTripPayments(widget.cost.id);
    setState(() { _payments = payments; _loading = false; });
  }

  Future<void> _markPaid(String paymentId) async {
    await SupabaseService.markPaymentPaid(paymentId);
    await _loadPayments();
  }

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('d MMM yyyy');
    return ScoochCard(
      child: Column(
        children: [
          GestureDetector(
            onTap: () {
              setState(() => _expanded = !_expanded);
              if (_expanded && _payments.isEmpty) _loadPayments();
            },
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.receipt_outlined, color: AppColors.navy, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(fmt.format(widget.cost.tripDate), style: Theme.of(context).textTheme.bodyMedium),
                      if (widget.cost.notes.isNotEmpty)
                        Text(widget.cost.notes, style: Theme.of(context).textTheme.labelSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('R${widget.cost.totalCost.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary)),
                    Text('R${widget.cost.perPersonCost.toStringAsFixed(2)} pp', style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w500)),
                  ],
                ),
                const SizedBox(width: 8),
                Icon(_expanded ? Icons.expand_less : Icons.expand_more, color: AppColors.textSecondary, size: 20),
              ],
            ),
          ),
          if (_expanded) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            if (_loading)
              const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)))
            else if (_payments.isEmpty)
              Text('No payment records yet', style: Theme.of(context).textTheme.labelSmall)
            else
              ..._payments.map((p) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Container(
                      width: 8, height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: p.status == PaymentStatus.paid ? AppColors.success : AppColors.warning,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(p.passengerName, style: Theme.of(context).textTheme.bodyMedium)),
                    Text('R${p.amount.toStringAsFixed(2)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(width: 8),
                    if (p.status == PaymentStatus.paid)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
                        child: const Text('Paid', style: TextStyle(fontSize: 11, color: AppColors.success, fontWeight: FontWeight.w600)),
                      )
                    else
                      GestureDetector(
                        onTap: () => _markPaid(p.id),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: AppColors.warning.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(6), border: Border.all(color: AppColors.warning.withValues(alpha: 0.4))),
                          child: const Text('Mark paid', style: TextStyle(fontSize: 11, color: AppColors.warning, fontWeight: FontWeight.w600)),
                        ),
                      ),
                  ],
                ),
              )),
          ],
        ],
      ),
    );
  }
}

class _JoinSheet extends StatelessWidget {
  final RideGroup group;
  final VoidCallback onJoin;
  const _JoinSheet({required this.group, required this.onJoin});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.textSecondary.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 20),
          Text('Join ${group.name}?', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text('You\'ll be joining this lift club as a passenger. The driver will see you in their group.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                _InfoLine(icon: Icons.home_outlined, text: '${group.homeArea} → ${group.destination}'),
                const SizedBox(height: 8),
                _InfoLine(icon: Icons.schedule, text: 'Departs ${group.departureTime}'),
                const SizedBox(height: 8),
                _InfoLine(icon: Icons.people_outline, text: '${group.availableSeats} seat(s) available'),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(onPressed: onJoin, child: const Text('Confirm join')),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ),
        ],
      ),
    );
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
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
      ],
    );
  }
}
