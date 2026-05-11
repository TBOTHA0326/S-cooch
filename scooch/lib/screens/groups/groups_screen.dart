import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme.dart';
import '../../models/ride_group.dart';
import '../../models/ride_request.dart';
import '../../providers/auth_provider.dart';
import '../../providers/groups_provider.dart';
import '../../services/supabase_service.dart';
import '../../models/user_profile.dart';
import '../../widgets/common/scooch_card.dart';

class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  final _searchCtrl = TextEditingController();
  List<RideGroup> _searchResults = [];
  List<RideGroup> _suggestions = [];
  bool _searching = false;
  bool _loadingSuggestions = false;

  @override
  void initState() {
    super.initState();
    final profile = context.read<AuthProvider>().profile;
    if (profile != null) {
      context.read<GroupsProvider>().loadMyGroups(profile.id);
      if (profile.isDriver) {
        context.read<GroupsProvider>().loadPendingRequests(profile.id);
      }
      _loadSuggestions(profile);
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSuggestions(UserProfile profile) async {
    setState(() => _loadingSuggestions = true);
    try {
      final results = await SupabaseService.getSuggestedGroups(profile);
      if (mounted) setState(() => _suggestions = results);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingSuggestions = false);
    }
  }

  Future<void> _search(String q) async {
    if (q.trim().isEmpty) {
      setState(() => _searchResults = []);
      return;
    }
    setState(() => _searching = true);
    try {
      final results = await SupabaseService.searchGroups(destination: q);
      setState(() => _searchResults = results);
    } catch (_) {
      setState(() => _searchResults = []);
    } finally {
      setState(() => _searching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;
    final groups = context.watch<GroupsProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lift clubs'),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/home')),
        actions: [
          if (profile?.isDriver ?? false)
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              onPressed: () => context.go('/groups/create'),
            ),
        ],
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          tabs: [
            const Tab(text: 'My groups'),
            Tab(text: 'Find groups ${_searchResults.isNotEmpty ? "(${_searchResults.length})" : ""}'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _MyGroups(groups: groups, profile: profile),
          _FindGroups(
            searchCtrl: _searchCtrl,
            searching: _searching,
            results: _searchResults,
            suggestions: _suggestions,
            loadingSuggestions: _loadingSuggestions,
            onSearch: _search,
            userId: profile?.id ?? '',
          ),
        ],
      ),
    );
  }
}

class _MyGroups extends StatelessWidget {
  final GroupsProvider groups;
  final dynamic profile;
  const _MyGroups({required this.groups, required this.profile});

  @override
  Widget build(BuildContext context) {
    if (groups.loading) return const Center(child: CircularProgressIndicator());

    if (groups.pendingRequests.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${groups.pendingRequests.length} pending ride request(s)'),
            backgroundColor: AppColors.warning,
            action: SnackBarAction(label: 'Review', onPressed: () => _showRequests(context, groups, profile)),
          ),
        );
      });
    }

    if (groups.myGroups.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.directions_car_outlined, color: AppColors.textSecondary, size: 56),
              const SizedBox(height: 16),
              Text('No groups yet', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(
                profile?.isDriver ?? false
                    ? 'Create a lift club and invite passengers.'
                    : 'Search for a lift club on your route.',
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(24),
      itemCount: groups.myGroups.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) => _GroupCard(group: groups.myGroups[i], index: i),
    );
  }

  void _showRequests(BuildContext context, GroupsProvider groups, dynamic profile) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => ChangeNotifierProvider.value(
        value: groups,
        child: _RequestsSheet(driverId: profile?.id ?? ''),
      ),
    );
  }
}

class _RequestsSheet extends StatelessWidget {
  final String driverId;
  const _RequestsSheet({required this.driverId});

  @override
  Widget build(BuildContext context) {
    final groups = context.watch<GroupsProvider>();

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.textSecondary.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 16),
          Text('Pending requests', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          ...groups.pendingRequests.map((req) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ScoochCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(req.passengerName ?? 'Passenger', style: Theme.of(context).textTheme.titleMedium),
                            Text('Wants to join your ride', style: Theme.of(context).textTheme.bodyMedium),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => groups.respondToRequest(req.id, RequestStatus.declined, driverId),
                        child: const Text('Decline', style: TextStyle(color: AppColors.error)),
                      ),
                      ElevatedButton(
                        onPressed: () => groups.respondToRequest(req.id, RequestStatus.accepted, driverId),
                        style: ElevatedButton.styleFrom(minimumSize: const Size(80, 36)),
                        child: const Text('Accept'),
                      ),
                    ],
                  ),
                ),
              )),
        ],
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  final RideGroup group;
  final int index;
  const _GroupCard({required this.group, required this.index});

  @override
  Widget build(BuildContext context) {
    return ScoochCard(
      onTap: () => context.go('/groups/${group.id}'),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.directions_car, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(group.name, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 2),
                Text('${group.homeArea} → ${group.destination}', style: Theme.of(context).textTheme.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.people_outline, size: 13, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Text('${group.currentMembers}/${group.maxSeats + 1} members', style: Theme.of(context).textTheme.labelSmall),
                    const SizedBox(width: 12),
                    const Icon(Icons.access_time, size: 13, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Text(group.departureTime, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
                  ],
                ),
              ],
            ),
          ),
          if (group.isFull)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: AppColors.error.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
              child: const Text('Full', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.error)),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
              child: Text('${group.availableSeats} open', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.success)),
            ),
        ],
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: 50 * index)).slideY(begin: 0.05, end: 0);
  }
}

class _FindGroups extends StatelessWidget {
  final TextEditingController searchCtrl;
  final bool searching;
  final List<RideGroup> results;
  final List<RideGroup> suggestions;
  final bool loadingSuggestions;
  final Function(String) onSearch;
  final String userId;

  const _FindGroups({
    required this.searchCtrl,
    required this.searching,
    required this.results,
    required this.suggestions,
    required this.loadingSuggestions,
    required this.onSearch,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    final showingSuggestions = results.isEmpty && searchCtrl.text.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(24),
          child: TextField(
            controller: searchCtrl,
            onChanged: onSearch,
            decoration: InputDecoration(
              hintText: 'Search by destination (e.g. Sandton)',
              prefixIcon: searching ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))) : const Icon(Icons.search),
              suffixIcon: searchCtrl.text.isNotEmpty
                  ? IconButton(icon: const Icon(Icons.clear), onPressed: () { searchCtrl.clear(); onSearch(''); })
                  : null,
            ),
          ),
        ),
        if (showingSuggestions && loadingSuggestions)
          const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()))
        else if (showingSuggestions && suggestions.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome, size: 16, color: AppColors.primary),
                const SizedBox(width: 6),
                Text('Suggested for your route', style: Theme.of(context).textTheme.titleSmall?.copyWith(color: AppColors.primary)),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              itemCount: suggestions.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) => _SearchResultCard(group: suggestions[i], userId: userId),
            ),
          ),
        ] else if (showingSuggestions)
          Expanded(child: Center(child: Text('Search for a lift club near you', style: Theme.of(context).textTheme.bodyMedium)))
        else
          Expanded(
            child: results.isEmpty
                ? Center(child: Text('No groups found for "${searchCtrl.text}"', style: Theme.of(context).textTheme.bodyMedium))
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    itemCount: results.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => _SearchResultCard(group: results[i], userId: userId),
                  ),
          ),
      ],
    );
  }
}

class _SearchResultCard extends StatelessWidget {
  final RideGroup group;
  final String userId;
  const _SearchResultCard({required this.group, required this.userId});

  @override
  Widget build(BuildContext context) {
    return ScoochCard(
      onTap: () => context.go('/groups/${group.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(group.name, style: Theme.of(context).textTheme.titleMedium)),
              Text(group.departureTime, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary)),
            ],
          ),
          const SizedBox(height: 6),
          Text('${group.homeArea} → ${group.destination}', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('Driver: ${group.driverName}', style: Theme.of(context).textTheme.labelSmall),
              const Spacer(),
              if (!group.isFull)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
                  child: Text('${group.availableSeats} seat(s) open', style: const TextStyle(fontSize: 11, color: AppColors.success, fontWeight: FontWeight.w600)),
                )
              else
                const Text('Full', style: TextStyle(fontSize: 11, color: AppColors.error, fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }
}
