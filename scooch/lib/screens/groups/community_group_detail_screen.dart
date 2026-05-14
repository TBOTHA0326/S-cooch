import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../models/community_group.dart';
import '../../models/ride_group.dart';
import '../../providers/auth_provider.dart';
import '../../providers/groups_provider.dart';
import '../../services/supabase_service.dart';
import '../../widgets/common/scooch_card.dart';

class CommunityGroupDetailScreen extends StatefulWidget {
  final String communityId;
  const CommunityGroupDetailScreen({super.key, required this.communityId});

  @override
  State<CommunityGroupDetailScreen> createState() => _CommunityGroupDetailScreenState();
}

class _CommunityGroupDetailScreenState extends State<CommunityGroupDetailScreen> {
  CommunityGroup? _community;
  List<RideGroup> _liftClubs = [];
  bool _isMember = false;
  bool _loading = true;
  bool _joining = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final userId = context.read<AuthProvider>().profile?.id;
    setState(() => _loading = true);
    try {
      final rows = await SupabaseService.getAllCommunityGroups();
      final community = rows.firstWhere((c) => c.id == widget.communityId, orElse: () => rows.first);
      final clubs = await SupabaseService.getLiftClubsForCommunity(widget.communityId);
      final member = userId != null ? await SupabaseService.isCommunityMember(widget.communityId, userId) : false;
      if (mounted) setState(() { _community = community; _liftClubs = clubs; _isMember = member; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleMembership() async {
    final userId = context.read<AuthProvider>().profile?.id;
    if (userId == null) return;
    setState(() => _joining = true);
    final gp = context.read<GroupsProvider>();
    if (_isMember) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Leave group?'),
          content: Text('You will lose access to lift clubs inside "${_community?.name}".'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Leave', style: TextStyle(color: AppColors.error))),
          ],
        ),
      );
      if (confirmed == true) {
        await gp.leaveCommunity(widget.communityId, userId);
        if (mounted) setState(() { _isMember = false; _joining = false; });
      } else {
        if (mounted) setState(() => _joining = false);
      }
    } else {
      await gp.joinCommunity(widget.communityId, userId);
      if (mounted) setState(() { _isMember = true; _joining = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_community == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Group')),
        body: const Center(child: Text('Group not found')),
      );
    }

    final profile = context.read<AuthProvider>().profile;
    final isCreator = _community!.createdBy == profile?.id;
    final typeLabel = AppConstants.communityTypes.firstWhere(
      (c) => c['type'] == _community!.type,
      orElse: () => {'label': _community!.type, 'icon': '🏢'},
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(_community!.name),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/groups')),
        actions: [
          if (isCreator)
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              onPressed: () {}, // future: edit group
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _GroupHeader(community: _community!, typeLabel: typeLabel, isMember: _isMember, joining: _joining, onToggle: _toggleMembership)),
            if (_isMember) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                  child: Row(
                    children: [
                      Text('Lift clubs in this group', style: Theme.of(context).textTheme.titleMedium),
                      const Spacer(),
                      if (profile?.isDriver ?? false)
                        TextButton.icon(
                          onPressed: () => context.go('/groups/create', extra: {'communityId': widget.communityId, 'communityName': _community!.name}),
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Create'),
                        ),
                    ],
                  ),
                ),
              ),
              if (_liftClubs.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(40),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.directions_car_outlined, color: AppColors.textSecondary, size: 48),
                        const SizedBox(height: 12),
                        Text('No lift clubs yet', style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 6),
                        Text(
                          (profile?.isDriver ?? false)
                              ? 'Be the first driver to create a lift club in this group.'
                              : 'No one has created a lift club here yet. Check back later.',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                          textAlign: TextAlign.center,
                        ),
                        if (profile?.isDriver ?? false) ...[
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            onPressed: () => context.go('/groups/create', extra: {'communityId': widget.communityId, 'communityName': _community!.name}),
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Create a lift club'),
                          ),
                        ],
                      ],
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                  sliver: SliverList.separated(
                    itemCount: _liftClubs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => _LiftClubCard(club: _liftClubs[i], index: i, currentUserId: profile?.id ?? ''),
                  ),
                ),
            ] else
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(40),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.lock_outline_rounded, color: AppColors.textSecondary, size: 48),
                        const SizedBox(height: 12),
                        Text('Members only', style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 6),
                        Text(
                          'Join this group to see and join lift clubs inside it.',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: _joining ? null : _toggleMembership,
                          child: _joining ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Join group'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  final CommunityGroup community;
  final Map<String, dynamic> typeLabel;
  final bool isMember;
  final bool joining;
  final VoidCallback onToggle;

  const _GroupHeader({required this.community, required this.typeLabel, required this.isMember, required this.joining, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.12)),
        boxShadow: AppShadows.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(child: Text(typeLabel['icon'] as String? ?? '🏢', style: const TextStyle(fontSize: 26))),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(community.name, style: Theme.of(context).textTheme.titleLarge)),
                        if (community.isVerified)
                          const Icon(Icons.verified_rounded, color: AppColors.primary, size: 18),
                      ],
                    ),
                    Text(typeLabel['label'] as String? ?? community.type, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
          if (community.description?.isNotEmpty == true) ...[
            const SizedBox(height: 12),
            Text(community.description!, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              _Stat(icon: Icons.people_outline, label: '${community.memberCount} member${community.memberCount == 1 ? '' : 's'}'),
              if (community.city != null) ...[
                const SizedBox(width: 16),
                _Stat(icon: Icons.location_on_outlined, label: community.city!),
              ],
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: isMember
                ? OutlinedButton(
                    onPressed: joining ? null : onToggle,
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.error, side: const BorderSide(color: AppColors.error)),
                    child: joining ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Leave group'),
                  )
                : ElevatedButton.icon(
                    onPressed: joining ? null : onToggle,
                    icon: joining ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.group_add_outlined, size: 18),
                    label: const Text('Join group'),
                  ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms);
  }
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final String label;
  const _Stat({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Text(label, style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary)),
      ],
    );
  }
}

class _LiftClubCard extends StatelessWidget {
  final RideGroup club;
  final int index;
  final String currentUserId;
  const _LiftClubCard({required this.club, required this.index, required this.currentUserId});

  @override
  Widget build(BuildContext context) {
    final isDriver = club.driverId == currentUserId;
    return ScoochCard(
      onTap: () { HapticFeedback.selectionClick(); context.go('/groups/${club.id}'); },
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isDriver ? AppColors.primary.withValues(alpha: 0.12) : AppColors.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isDriver ? Icons.drive_eta : Icons.airline_seat_recline_normal,
              color: isDriver ? AppColors.primary : AppColors.accentDark,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(club.name, style: Theme.of(context).textTheme.titleSmall, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text('${club.homeArea} → ${club.destination}', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary), overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.access_time, size: 12, color: AppColors.primary),
                    const SizedBox(width: 3),
                    Text(club.departureTime, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primary)),
                    const SizedBox(width: 10),
                    const Icon(Icons.people_outline, size: 12, color: AppColors.textSecondary),
                    const SizedBox(width: 3),
                    Text('${club.availableSeats} open', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  ],
                ),
              ],
            ),
          ),
          if (club.isFull)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: AppColors.error.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
              child: const Text('Full', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.error)),
            ),
        ],
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: 60 * index)).slideY(begin: 0.05, end: 0);
  }
}
