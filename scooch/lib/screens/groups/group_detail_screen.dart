import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme.dart';
import '../../models/ride_group.dart';
import '../../models/trip_cost.dart';
import '../../providers/auth_provider.dart';
import '../../providers/groups_provider.dart';
import '../../services/supabase_service.dart';
import '../../widgets/common/scooch_card.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/common/avatar_widget.dart';
import 'package:intl/intl.dart';

class GroupDetailScreen extends StatefulWidget {
  final String groupId;
  const GroupDetailScreen({super.key, required this.groupId});

  @override
  State<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends State<GroupDetailScreen> with SingleTickerProviderStateMixin {
  RideGroup? _group;
  List<TripCost> _costs = [];
  List<Map<String, dynamic>> _members = [];
  List<Map<String, dynamic>> _pendingRequests = [];
  bool _loading = true;
  String? _myRequestStatus;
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
    // Capture context-dependent data before any awaits
    final profile = context.read<AuthProvider>().profile;
    setState(() => _loading = true);
    try {
      final g = await SupabaseService.getGroupById(widget.groupId);
      final costs = await SupabaseService.getGroupCosts(widget.groupId);
      final members = await SupabaseService.getGroupMembers(widget.groupId);

      String? requestStatus;
      List<Map<String, dynamic>> pending = [];

      if (profile != null && g != null) {
        if (g.driverId == profile.id) {
          pending = await SupabaseService.getPendingGroupRequestsForGroup(widget.groupId);
        } else {
          requestStatus = await SupabaseService.getPassengerGroupRequestStatus(widget.groupId, profile.id);
        }
      }

      if (mounted) {
        setState(() {
          _group = g;
          _costs = costs;
          _members = members;
          _myRequestStatus = requestStatus;
          _pendingRequests = pending;
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.read<AuthProvider>().profile;
    final isDriver = _group?.driverId == profile?.id;

    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_group == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Group'),
          leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/groups')),
        ),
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
          _SosButton(),
        ],
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          tabs: const [
            Tab(text: 'Info'),
            Tab(text: 'Members & costs'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _InfoTab(
            group: _group!,
            isDriver: isDriver,
            groupId: widget.groupId,
            pendingRequests: _pendingRequests,
            onRespond: _respondToRequest,
            memberCount: _members.length + 1,
          ),
          _MembersCostsTab(
            group: _group!,
            costs: _costs,
            members: _members,
            isDriver: isDriver,
            groupId: widget.groupId,
            onCostAdded: _load,
          ),
        ],
      ),
      floatingActionButton: !isDriver ? _buildJoinFAB(profile, isDriver) : null,
    );
  }

  Widget? _buildJoinFAB(dynamic profile, bool isDriver) {
    if (isDriver) return null;

    // Already a member (in myGroups)
    final groupsProvider = context.read<GroupsProvider>();
    final alreadyMember = groupsProvider.myGroups.any((g) => g.id == widget.groupId);
    if (alreadyMember) {
      return FloatingActionButton.extended(
        onPressed: null,
        backgroundColor: AppColors.success,
        icon: const Icon(Icons.check_circle, color: Colors.white),
        label: const Text('Member', style: TextStyle(color: Colors.white)),
      );
    }

    if (_myRequestStatus == 'pending') {
      return FloatingActionButton.extended(
        onPressed: null,
        backgroundColor: AppColors.warning,
        icon: const Icon(Icons.hourglass_empty, color: Colors.white),
        label: const Text('Request pending', style: TextStyle(color: Colors.white)),
      );
    }

    if (_myRequestStatus == 'accepted') {
      return FloatingActionButton.extended(
        onPressed: null,
        backgroundColor: AppColors.success,
        icon: const Icon(Icons.check_circle, color: Colors.white),
        label: const Text('Accepted!', style: TextStyle(color: Colors.white)),
      );
    }

    if (_myRequestStatus == 'declined') {
      return FloatingActionButton.extended(
        onPressed: _requestToJoin,
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.refresh, color: Colors.white),
        label: const Text('Request again', style: TextStyle(color: Colors.white)),
      );
    }

    return FloatingActionButton.extended(
      onPressed: _requestToJoin,
      backgroundColor: AppColors.primary,
      icon: const Icon(Icons.person_add_outlined, color: Colors.white),
      label: const Text('Request to join', style: TextStyle(color: Colors.white)),
    );
  }

  Future<void> _respondToRequest(String requestId, String status, String passengerId) async {
    final profile = context.read<AuthProvider>().profile;
    if (profile == null) return;
    await context.read<GroupsProvider>().respondToGroupRequest(
      requestId, status, profile.id,
      groupId: widget.groupId, passengerId: passengerId,
    );
    // Reload this group's pending requests
    final updated = await SupabaseService.getPendingGroupRequestsForGroup(widget.groupId);
    if (mounted) setState(() => _pendingRequests = updated);
    await _load();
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
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _JoinRequestSheet(
        group: _group!,
        onConfirm: (pickupAddress) async {
          Navigator.pop(context);
          try {
            await SupabaseService.sendGroupJoinRequest(
              widget.groupId,
              profile.id,
              profile.displayName,
              pickupAddress: pickupAddress,
            );
            // Notify the driver
            await SupabaseService.sendNotification(
              _group!.driverId,
              title: 'New join request',
              body: '${profile.displayName} wants to join "${_group!.name}"',
              type: 'info',
              link: '/groups/${widget.groupId}',
            );
            if (mounted) {
              setState(() => _myRequestStatus = 'pending');
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Request sent! Waiting for driver approval.'), backgroundColor: AppColors.success),
              );
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(e.toString().contains('duplicate') ? 'You already have a pending request' : 'Failed to send request'),
                  backgroundColor: AppColors.error,
                ),
              );
            }
          }
        },
      ),
    );
  }
}

// ── Info Tab ─────────────────────────────────────────────────────────────────

class _InfoTab extends StatelessWidget {
  final RideGroup group;
  final bool isDriver;
  final String groupId;
  final List<Map<String, dynamic>> pendingRequests;
  final Future<void> Function(String requestId, String status, String passengerId) onRespond;
  final int memberCount;

  const _InfoTab({
    required this.group,
    required this.isDriver,
    required this.groupId,
    required this.pendingRequests,
    required this.onRespond,
    required this.memberCount,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        _GroupHeader(group: group, isDriver: isDriver, memberCount: memberCount),
        const SizedBox(height: 24),
        _RouteCard(group: group),
        if (isDriver && pendingRequests.isNotEmpty) ...[
          const SizedBox(height: 24),
          _PendingRequestsSection(requests: pendingRequests, onRespond: onRespond),
        ],
      ],
    );
  }
}

class _PendingRequestsSection extends StatelessWidget {
  final List<Map<String, dynamic>> requests;
  final Future<void> Function(String requestId, String status, String passengerId) onRespond;

  const _PendingRequestsSection({required this.requests, required this.onRespond});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: AppColors.warning.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.person_add_rounded, color: AppColors.warning, size: 16),
            ),
            const SizedBox(width: 10),
            Text('Join requests', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: AppColors.warning, borderRadius: BorderRadius.circular(20)),
              child: Text('${requests.length}', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...requests.map((req) {
          final prof = req['profiles'] as Map<String, dynamic>?;
          final name = prof?['display_name'] as String? ?? req['passenger_name'] as String? ?? 'Passenger';
          final avatarUrl = prof?['avatar_url'] as String?;
          final passengerId = req['passenger_id'] as String;
          final requestId = req['id'] as String;

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.warning.withValues(alpha: 0.3), width: 1.5),
              ),
              child: Row(
                children: [
                  AvatarWidget(avatarUrl: avatarUrl, displayName: name, size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: Theme.of(context).textTheme.titleSmall),
                        const SizedBox(height: 2),
                        Text('Wants to join your lift club', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    children: [
                      SizedBox(
                        height: 34,
                        child: ElevatedButton(
                          onPressed: () => onRespond(requestId, 'accepted', passengerId),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            minimumSize: Size.zero,
                          ),
                          child: const Text('Accept', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        height: 34,
                        child: OutlinedButton(
                          onPressed: () => onRespond(requestId, 'declined', passengerId),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.error,
                            side: const BorderSide(color: AppColors.error),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            minimumSize: Size.zero,
                          ),
                          child: const Text('Decline', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

// ── Members & Costs Tab ───────────────────────────────────────────────────────

class _MembersCostsTab extends StatelessWidget {
  final RideGroup group;
  final List<TripCost> costs;
  final List<Map<String, dynamic>> members;
  final bool isDriver;
  final String groupId;
  final VoidCallback onCostAdded;

  const _MembersCostsTab({
    required this.group,
    required this.costs,
    required this.members,
    required this.isDriver,
    required this.groupId,
    required this.onCostAdded,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        if (isDriver)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                const Icon(Icons.receipt_long_outlined, size: 16, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'After each trip, tap "Add" to record costs. The app splits them equally across all members.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.primary),
                  ),
                ),
              ],
            ),
          ),
        SectionHeader(title: 'Members (${members.length + 1})'),
        const SizedBox(height: 12),
        _MembersSection(group: group, members: members),
        const SizedBox(height: 24),
        SectionHeader(
          title: 'Trip costs',
          action: isDriver ? 'Add' : null,
          onAction: isDriver ? () => context.go('/groups/$groupId/cost') : null,
        ),
        const SizedBox(height: 12),
        if (costs.isEmpty)
          ScoochCard(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Icon(Icons.receipt_outlined, color: AppColors.textSecondary, size: 36),
                    const SizedBox(height: 8),
                    Text('No trip costs recorded yet', style: Theme.of(context).textTheme.bodyMedium),
                    const SizedBox(height: 4),
                    Text(
                      isDriver ? 'Tap "Add" above to record your first trip cost.' : 'Your driver will record costs here after each trip.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          ...costs.map((c) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _CostCard(cost: c),
              )),
      ],
    );
  }
}

class _MembersSection extends StatelessWidget {
  final RideGroup group;
  final List<Map<String, dynamic>> members;
  const _MembersSection({required this.group, required this.members});

  @override
  Widget build(BuildContext context) {
    return ScoochCard(
      child: Column(
        children: [
          // Driver row
          _MemberRow(
            name: group.driverName,
            label: 'Driver',
            labelColor: AppColors.primary,
            avatarUrl: null,
          ),
          if (members.isNotEmpty) const Divider(height: 16),
          ...members.map((m) {
            final profile = m['profiles'] as Map<String, dynamic>? ?? {};
            final name = profile['display_name'] as String? ?? 'Member';
            final avatarUrl = profile['avatar_url'] as String?;
            return _MemberRow(
              name: name,
              label: 'Passenger',
              labelColor: AppColors.accentDark,
              avatarUrl: avatarUrl,
            );
          }),
        ],
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  final String name;
  final String label;
  final Color labelColor;
  final String? avatarUrl;
  const _MemberRow({required this.name, required this.label, required this.labelColor, this.avatarUrl});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          AvatarWidget(avatarUrl: avatarUrl, displayName: name, size: 36),
          const SizedBox(width: 12),
          Expanded(child: Text(name, style: Theme.of(context).textTheme.bodyLarge)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: labelColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
            child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: labelColor)),
          ),
        ],
      ),
    );
  }
}

// ── Shared Widgets ────────────────────────────────────────────────────────────

class _GroupHeader extends StatelessWidget {
  final RideGroup group;
  final bool isDriver;
  final int memberCount;
  const _GroupHeader({required this.group, required this.isDriver, required this.memberCount});

  @override
  Widget build(BuildContext context) {
    return ScoochCard(
      color: AppColors.primary.withValues(alpha: 0.06),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDriver ? AppColors.primary.withValues(alpha: 0.12) : AppColors.accent.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isDriver ? Icons.drive_eta : Icons.airline_seat_recline_normal,
              color: isDriver ? AppColors.primary : AppColors.accentDark,
              size: 32,
            ),
          ),
          const SizedBox(height: 12),
          Text(group.name, style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isDriver ? AppColors.primary.withValues(alpha: 0.1) : AppColors.accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isDriver ? 'You are the driver' : 'Driver: ${group.driverName}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDriver ? AppColors.primary : AppColors.accentDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _Pill(label: '$memberCount/${group.maxSeats + 1} members', color: AppColors.primary),
              const SizedBox(width: 8),
              _Pill(
                label: memberCount >= group.maxSeats + 1 ? 'Full' : '${group.maxSeats + 1 - memberCount} open',
                color: memberCount >= group.maxSeats + 1 ? AppColors.error : AppColors.success,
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

class _JoinRequestSheet extends StatefulWidget {
  final RideGroup group;
  final void Function(String pickupAddress) onConfirm;
  const _JoinRequestSheet({required this.group, required this.onConfirm});

  @override
  State<_JoinRequestSheet> createState() => _JoinRequestSheetState();
}

class _JoinRequestSheetState extends State<_JoinRequestSheet> {
  final _pickupCtrl = TextEditingController();

  @override
  void dispose() {
    _pickupCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24, right: 24, top: 24,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.textSecondary.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 20),
          Text('Request to join "${widget.group.name}"?', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            'Your request will be sent to the driver. Add your pickup address so they know where to collect you.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                _InfoLine(icon: Icons.route_outlined, text: '${widget.group.homeArea} → ${widget.group.destination}'),
                const SizedBox(height: 8),
                _InfoLine(icon: Icons.schedule, text: 'Departs ${widget.group.departureTime}'),
                const SizedBox(height: 8),
                _InfoLine(icon: Icons.people_outline, text: '${widget.group.availableSeats} seat(s) available'),
              ],
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _pickupCtrl,
            decoration: InputDecoration(
              labelText: 'Your pickup address',
              hintText: 'e.g. 12 Main Rd, or across from Pick n Pay',
              prefixIcon: const Icon(Icons.location_on_outlined),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => widget.onConfirm(_pickupCtrl.text.trim()),
              child: const Text('Send join request'),
            ),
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

// ─── SOS Button ───────────────────────────────────────────────────────────────

class _SosButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onLongPress: () {
          HapticFeedback.heavyImpact();
          _showSosSheet(context);
        },
        onTap: () {
          HapticFeedback.mediumImpact();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Hold to activate SOS'),
              backgroundColor: AppColors.error,
              duration: const Duration(seconds: 2),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.error.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.error.withValues(alpha: 0.4), width: 1.5),
          ),
          child: Text(
            'SOS',
            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w900, color: AppColors.error, letterSpacing: 0.5),
          ),
        ),
      ),
    );
  }

  void _showSosSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 36, height: 4, decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(color: Color(0xFFFEE2E2), shape: BoxShape.circle),
              child: const Icon(Icons.emergency_rounded, color: AppColors.error, size: 36),
            ),
            const SizedBox(height: 16),
            Text('Emergency SOS', style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
            const SizedBox(height: 8),
            Text(
              'Use this if you feel unsafe during a trip. Your emergency contacts and the S\'cooch safety team will be alerted with your location.',
              style: GoogleFonts.inter(fontSize: 14, color: AppColors.textSecondary, height: 1.5),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: () {
                  HapticFeedback.heavyImpact();
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('SOS alert sent. Help is on the way.'),
                      backgroundColor: AppColors.error,
                      duration: const Duration(seconds: 4),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                icon: const Icon(Icons.emergency_rounded, size: 20),
                label: Text('Send SOS Alert', style: GoogleFonts.inter(fontWeight: FontWeight.w800, fontSize: 16)),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel — I\'m fine'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
