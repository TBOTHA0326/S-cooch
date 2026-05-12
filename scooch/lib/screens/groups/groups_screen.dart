import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme.dart';
import '../../models/ride_group.dart';
import '../../models/passenger_post.dart';
import '../../providers/auth_provider.dart';
import '../../providers/groups_provider.dart';
import '../../services/supabase_service.dart';
import '../../models/user_profile.dart';
import '../../widgets/common/scooch_card.dart';
import '../../widgets/common/avatar_widget.dart';

class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);
  final _searchCtrl = TextEditingController();
  List<RideGroup> _searchResults = [];
  List<RideGroup> _nearMeGroups = [];
  List<PassengerPost> _passengerPosts = [];
  List<PassengerPost> _postSearchResults = [];
  bool _searching = false;
  bool _loadingNearMe = false;
  bool _loadingPosts = false;

  @override
  void initState() {
    super.initState();
    final profile = context.read<AuthProvider>().profile;
    if (profile != null) {
      context.read<GroupsProvider>().loadMyGroups(profile.id);
      if (profile.isDriver) {
        context.read<GroupsProvider>().loadPendingGroupRequests(profile.id);
      }
      _loadNearMe(profile);
      _loadPassengerPosts(profile);
    }
    _tabs.addListener(() {
      if (_tabs.indexIsChanging) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadNearMe(UserProfile profile) async {
    setState(() => _loadingNearMe = true);
    try {
      final results = await SupabaseService.getNearMeGroups(profile);
      if (mounted) setState(() => _nearMeGroups = results);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingNearMe = false);
    }
  }

  Future<void> _loadPassengerPosts(UserProfile profile) async {
    setState(() => _loadingPosts = true);
    try {
      final results = await SupabaseService.getPassengerPosts(
        excludeUserId: profile.id,
        nearArea: profile.homeArea,
        nearDestination: profile.destination,
      );
      if (mounted) setState(() => _passengerPosts = results);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingPosts = false);
    }
  }

  Future<void> _search(String q) async {
    if (q.trim().isEmpty) {
      setState(() { _searchResults = []; _postSearchResults = []; });
      return;
    }
    setState(() => _searching = true);
    try {
      final profile = context.read<AuthProvider>().profile;
      if (_tabs.index == 1) {
        final results = await SupabaseService.searchGroups(query: q, excludeUserId: profile?.id);
        if (mounted) setState(() => _searchResults = results);
      } else if (_tabs.index == 2) {
        final results = await SupabaseService.searchPassengerPosts(query: q, excludeUserId: profile?.id);
        if (mounted) setState(() => _postSearchResults = results);
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _searching = false);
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
              tooltip: 'Create group',
              onPressed: () => context.go('/groups/create'),
            ),
          if (profile?.isPassenger ?? false)
            IconButton(
              icon: const Icon(Icons.post_add_rounded),
              tooltip: 'Post lift request',
              onPressed: () => context.push('/passenger/post-lift-request'),
            ),
        ],
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          tabs: [
            Tab(text: 'My groups${groups.myGroups.isNotEmpty ? " (${groups.myGroups.length})" : ""}'),
            const Tab(text: 'Near me'),
            const Tab(text: 'Lift requests'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _MyGroupsTab(groups: groups, profile: profile, onBrowseNearMe: () => _tabs.animateTo(1)),
          _NearMeTab(
            groups: _nearMeGroups,
            loading: _loadingNearMe,
            searchCtrl: _searchCtrl,
            searching: _searching,
            results: _searchResults,
            onSearch: _search,
            userId: profile?.id ?? '',
            onRefresh: () async {
              if (profile != null) await _loadNearMe(profile);
            },
          ),
          _LiftRequestsTab(
            posts: _passengerPosts,
            loading: _loadingPosts,
            searchCtrl: _searchCtrl,
            searching: _searching,
            searchResults: _postSearchResults,
            onSearch: _search,
            profile: profile,
            onRefresh: () async {
              if (profile != null) await _loadPassengerPosts(profile);
            },
          ),
        ],
      ),
    );
  }
}

// ─── My Groups Tab ─────────────────────────────────────────────────────────────

class _MyGroupsTab extends StatelessWidget {
  final GroupsProvider groups;
  final dynamic profile;
  final VoidCallback? onBrowseNearMe;
  const _MyGroupsTab({required this.groups, required this.profile, this.onBrowseNearMe});

  @override
  Widget build(BuildContext context) {
    if (groups.loading) return const Center(child: CircularProgressIndicator());

    return RefreshIndicator(
      onRefresh: () async {
        if (profile != null) {
          final gp = context.read<GroupsProvider>();
          await gp.loadMyGroups(profile.id as String);
          if (profile.isDriver as bool) {
            await gp.loadPendingGroupRequests(profile.id as String);
          }
        }
      },
      child: CustomScrollView(
        slivers: [
          if ((profile?.isDriver ?? false) && groups.pendingGroupRequests.isNotEmpty)
            SliverToBoxAdapter(
              child: _PendingRequestsBanner(
                count: groups.pendingGroupRequests.length,
                onTap: () => _showRequests(context, groups, profile),
              ),
            ),

          if (groups.myGroups.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
                        child: const Icon(Icons.directions_car_outlined, color: AppColors.primary, size: 40),
                      ),
                      const SizedBox(height: 20),
                      Text('No groups yet', style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 8),
                      Text(
                        (profile?.isDriver ?? false)
                            ? 'Create a lift club to start picking up passengers on your route.'
                            : 'You haven\'t joined a lift club yet. Find one near you on the "Near me" tab.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      if (profile?.isDriver ?? false)
                        ElevatedButton.icon(
                          onPressed: () => context.go('/groups/create'),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Create a lift club'),
                        )
                      else
                        OutlinedButton.icon(
                          onPressed: onBrowseNearMe,
                          icon: const Icon(Icons.location_on_outlined, size: 18),
                          label: const Text('Browse groups near me'),
                        ),
                    ],
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.all(24),
              sliver: SliverList.separated(
                itemCount: groups.myGroups.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) => _GroupCard(group: groups.myGroups[i], index: i, currentUserId: profile?.id as String? ?? ''),
              ),
            ),
        ],
      ),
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
        child: _RequestsSheet(driverId: profile?.id as String? ?? ''),
      ),
    );
  }
}

// ─── Near Me Tab ───────────────────────────────────────────────────────────────

class _NearMeTab extends StatelessWidget {
  final List<RideGroup> groups;
  final bool loading;
  final TextEditingController searchCtrl;
  final bool searching;
  final List<RideGroup> results;
  final Function(String) onSearch;
  final String userId;
  final Future<void> Function() onRefresh;

  const _NearMeTab({
    required this.groups,
    required this.loading,
    required this.searchCtrl,
    required this.searching,
    required this.results,
    required this.onSearch,
    required this.userId,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final isSearching = searchCtrl.text.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
          child: TextField(
            controller: searchCtrl,
            onChanged: onSearch,
            decoration: InputDecoration(
              hintText: 'Search by area or destination...',
              prefixIcon: searching
                  ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)))
                  : const Icon(Icons.search),
              suffixIcon: searchCtrl.text.isNotEmpty
                  ? IconButton(icon: const Icon(Icons.clear), onPressed: () { searchCtrl.clear(); onSearch(''); })
                  : null,
            ),
          ),
        ),

        if (!isSearching) ...[
          Container(
            margin: const EdgeInsets.fromLTRB(24, 4, 24, 0),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
            ),
            child: Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 16, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Showing lift clubs that match your home area or destination. Tap one to view details and request to join.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.primary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],

        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : isSearching
                  ? _GroupList(groups: results, userId: userId, emptyMsg: 'No groups found for "${searchCtrl.text}"')
                  : RefreshIndicator(
                      onRefresh: onRefresh,
                      child: _GroupList(groups: groups, userId: userId, emptyMsg: 'No groups found near your area yet.\nSearch above or check back later.'),
                    ),
        ),
      ],
    );
  }
}

class _GroupList extends StatelessWidget {
  final List<RideGroup> groups;
  final String userId;
  final String emptyMsg;
  const _GroupList({required this.groups, required this.userId, required this.emptyMsg});

  @override
  Widget build(BuildContext context) {
    if (groups.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Text(emptyMsg, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary), textAlign: TextAlign.center),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      itemCount: groups.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) => _SearchResultCard(group: groups[i], userId: userId, index: i),
    );
  }
}

// ─── Lift Requests Tab ─────────────────────────────────────────────────────────

class _LiftRequestsTab extends StatefulWidget {
  final List<PassengerPost> posts;
  final bool loading;
  final TextEditingController searchCtrl;
  final bool searching;
  final List<PassengerPost> searchResults;
  final Function(String) onSearch;
  final dynamic profile;
  final Future<void> Function() onRefresh;

  const _LiftRequestsTab({
    required this.posts,
    required this.loading,
    required this.searchCtrl,
    required this.searching,
    required this.searchResults,
    required this.onSearch,
    required this.profile,
    required this.onRefresh,
  });

  @override
  State<_LiftRequestsTab> createState() => _LiftRequestsTabState();
}

class _LiftRequestsTabState extends State<_LiftRequestsTab> {
  List<PassengerPost> _myPosts = [];
  bool _loadingMine = false;

  @override
  void initState() {
    super.initState();
    _loadMyPosts();
  }

  Future<void> _loadMyPosts() async {
    final uid = widget.profile?.id as String?;
    if (uid == null) return;
    setState(() => _loadingMine = true);
    try {
      final posts = await SupabaseService.getMyPassengerPosts(uid);
      if (mounted) setState(() => _myPosts = posts);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingMine = false);
    }
  }

  Future<void> _deletePost(PassengerPost post) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Remove post?'),
        content: const Text('Your lift request will no longer be visible to drivers.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Remove', style: TextStyle(color: AppColors.error))),
        ],
      ),
    );
    if (confirmed != true) return;
    await SupabaseService.deletePassengerPost(post.id);
    await _loadMyPosts();
    await widget.onRefresh();
  }

  Future<void> _offerRide(PassengerPost post) async {
    final uid = widget.profile?.id as String?;
    if (uid == null) return;
    await SupabaseService.sendNotification(
      post.passengerId,
      title: 'Driver interested in your route!',
      body: '${widget.profile?.displayName ?? 'A driver'} wants to offer you a lift from ${post.homeArea} to ${post.destination}.',
      type: 'success',
      link: '/groups',
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ride offer sent! The passenger will be notified.'), backgroundColor: AppColors.success),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSearching = widget.searchCtrl.text.isNotEmpty;
    final isDriver = widget.profile?.isDriver as bool? ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
          child: TextField(
            controller: widget.searchCtrl,
            onChanged: widget.onSearch,
            decoration: InputDecoration(
              hintText: 'Search by area or destination...',
              prefixIcon: widget.searching
                  ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)))
                  : const Icon(Icons.search),
              suffixIcon: widget.searchCtrl.text.isNotEmpty
                  ? IconButton(icon: const Icon(Icons.clear), onPressed: () { widget.searchCtrl.clear(); widget.onSearch(''); })
                  : null,
            ),
          ),
        ),

        // My own posts (passengers only, collapsed section)
        if (!isSearching && !isDriver && _myPosts.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.person_pin_circle_outlined, size: 14, color: AppColors.accentDark),
                    const SizedBox(width: 4),
                    Text('Your active posts', style: Theme.of(context).textTheme.labelMedium?.copyWith(color: AppColors.accentDark)),
                  ],
                ),
                const SizedBox(height: 8),
                ..._myPosts.map((post) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _MyPostCard(post: post, onDelete: () => _deletePost(post)),
                )),
                const SizedBox(height: 4),
              ],
            ),
          ),

        if (!isSearching) ...[
          Container(
            margin: const EdgeInsets.fromLTRB(24, 4, 24, 4),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDriver ? AppColors.primaryLight : AppColors.accentLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: isDriver ? AppColors.primary.withValues(alpha: 0.15) : AppColors.accent.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                Icon(isDriver ? Icons.person_search_rounded : Icons.directions_walk_rounded, size: 16, color: isDriver ? AppColors.primary : AppColors.accentDark),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isDriver
                        ? 'These passengers are looking for a lift on your route. Tap "Offer a lift" to send them a notification — they\'ll reach out to you.'
                        : 'Other passengers posting their routes. Post your own request using the + button above so drivers can find you.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: isDriver ? AppColors.primary : AppColors.accentDark),
                  ),
                ),
              ],
            ),
          ),
        ],

        Expanded(
          child: widget.loading || _loadingMine
              ? const Center(child: CircularProgressIndicator())
              : isSearching
                  ? _PostList(
                      posts: widget.searchResults,
                      isDriver: isDriver,
                      onOfferRide: _offerRide,
                      emptyMsg: 'No posts found for "${widget.searchCtrl.text}"',
                    )
                  : RefreshIndicator(
                      onRefresh: () async {
                        await widget.onRefresh();
                        await _loadMyPosts();
                      },
                      child: _PostList(
                        posts: widget.posts,
                        isDriver: isDriver,
                        onOfferRide: _offerRide,
                        emptyMsg: 'No lift requests near your area yet.',
                      ),
                    ),
        ),
      ],
    );
  }
}

class _PostList extends StatelessWidget {
  final List<PassengerPost> posts;
  final bool isDriver;
  final void Function(PassengerPost) onOfferRide;
  final String emptyMsg;

  const _PostList({required this.posts, required this.isDriver, required this.onOfferRide, required this.emptyMsg});

  @override
  Widget build(BuildContext context) {
    if (posts.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.person_search_rounded, color: AppColors.textSecondary, size: 48),
              const SizedBox(height: 12),
              Text(emptyMsg, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary), textAlign: TextAlign.center),
              if (!isDriver) ...[
                const SizedBox(height: 20),
                SizedBox(
                  width: 220,
                  child: ElevatedButton.icon(
                    onPressed: () => context.push('/passenger/post-lift-request'),
                    icon: const Icon(Icons.add_circle_outline, size: 18),
                    label: const Text('Post your lift request'),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      itemCount: posts.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) => _PassengerPostCard(
        post: posts[i],
        isDriver: isDriver,
        onOfferRide: () => onOfferRide(posts[i]),
        index: i,
      ),
    );
  }
}

class _MyPostCard extends StatelessWidget {
  final PassengerPost post;
  final VoidCallback onDelete;
  const _MyPostCard({required this.post, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.directions_walk_rounded, color: AppColors.accentDark, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${post.homeArea} → ${post.destination}', style: Theme.of(context).textTheme.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(post.departureTime, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.accentDark)),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 20),
            onPressed: onDelete,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }
}

class _PassengerPostCard extends StatelessWidget {
  final PassengerPost post;
  final bool isDriver;
  final VoidCallback onOfferRide;
  final int index;
  const _PassengerPostCard({required this.post, required this.isDriver, required this.onOfferRide, required this.index});

  @override
  Widget build(BuildContext context) {
    return ScoochCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AvatarWidget(avatarUrl: post.avatarUrl, displayName: post.displayName, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(post.displayName, style: Theme.of(context).textTheme.titleMedium),
                    Row(
                      children: [
                        const Icon(Icons.access_time, size: 12, color: AppColors.textSecondary),
                        const SizedBox(width: 3),
                        Text(post.departureTime, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text('Looking for lift', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.accentDark)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.route_rounded, size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${post.homeArea} → ${post.destination}',
                    style: Theme.of(context).textTheme.bodyMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          if (post.notes != null && post.notes!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(post.notes!, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
          ],
          if (isDriver) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onOfferRide,
                icon: const Icon(Icons.drive_eta, size: 16),
                label: const Text('Offer a lift'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ],
        ],
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: 50 * index)).slideY(begin: 0.05, end: 0);
  }
}

// ─── Pending Requests ──────────────────────────────────────────────────────────

class _PendingRequestsBanner extends StatelessWidget {
  final int count;
  final VoidCallback onTap;
  const _PendingRequestsBanner({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.warning.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            const Icon(Icons.person_add_outlined, color: AppColors.warning, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '$count pending join request${count == 1 ? '' : 's'}',
                style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.warning),
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.warning, size: 20),
          ],
        ),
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

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.5,
      maxChildSize: 0.9,
      builder: (_, sc) => SingleChildScrollView(
        controller: sc,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.textSecondary.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 16),
            Text('Pending join requests', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            if (groups.pendingGroupRequests.isEmpty)
              const Center(child: Text('No pending requests'))
            else
              ...groups.pendingGroupRequests.map((req) {
                final profile = req['profiles'] as Map<String, dynamic>?;
                final name = profile?['display_name'] as String? ?? req['passenger_name'] as String? ?? 'Passenger';
                final avatarUrl = profile?['avatar_url'] as String?;
                final groupId = req['group_id'] as String;
                final passengerId = req['passenger_id'] as String;
                final requestId = req['id'] as String;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ScoochCard(
                    child: Row(
                      children: [
                        AvatarWidget(avatarUrl: avatarUrl, displayName: name, size: 40),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(name, style: Theme.of(context).textTheme.titleMedium),
                              Text('Wants to join your lift club', style: Theme.of(context).textTheme.bodySmall),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () => groups.respondToGroupRequest(requestId, 'declined', driverId, groupId: groupId, passengerId: passengerId),
                          child: const Text('Decline', style: TextStyle(color: AppColors.error)),
                        ),
                        ElevatedButton(
                          onPressed: () => groups.respondToGroupRequest(requestId, 'accepted', driverId, groupId: groupId, passengerId: passengerId),
                          style: ElevatedButton.styleFrom(minimumSize: const Size(80, 36)),
                          child: const Text('Accept'),
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

// ─── Group Cards ───────────────────────────────────────────────────────────────

class _GroupCard extends StatelessWidget {
  final RideGroup group;
  final int index;
  final String currentUserId;
  const _GroupCard({required this.group, required this.index, required this.currentUserId});

  @override
  Widget build(BuildContext context) {
    final isDriver = group.driverId == currentUserId;

    return _GlowPressCard(
      glowColor: isDriver ? AppColors.primary : AppColors.accent,
      onTap: () {
        HapticFeedback.selectionClick();
        context.go('/groups/${group.id}');
      },
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: isDriver ? AppColors.primary.withValues(alpha: 0.15) : AppColors.accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isDriver ? Icons.drive_eta : Icons.airline_seat_recline_normal,
              color: isDriver ? AppColors.primary : AppColors.accentDark,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(group.name, style: Theme.of(context).textTheme.titleMedium, overflow: TextOverflow.ellipsis)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: isDriver ? AppColors.primary.withValues(alpha: 0.1) : AppColors.accent.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isDriver ? 'Driver' : 'Passenger',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: isDriver ? AppColors.primary : AppColors.accentDark),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _RoutePill(label: group.homeArea, icon: Icons.home_rounded, color: AppColors.textSecondary),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(Icons.arrow_forward_rounded, size: 12, color: AppColors.textTertiary),
                    ),
                    _RoutePill(label: group.destination, icon: Icons.location_on_rounded, color: AppColors.primary),
                  ],
                ),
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

class _SearchResultCard extends StatelessWidget {
  final RideGroup group;
  final String userId;
  final int index;
  const _SearchResultCard({required this.group, required this.userId, required this.index});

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
    ).animate().fadeIn(delay: Duration(milliseconds: 50 * index)).slideY(begin: 0.05, end: 0);
  }
}

// ─── Glow Press Card ──────────────────────────────────────────────────────────

class _GlowPressCard extends StatefulWidget {
  final Widget child;
  final Color glowColor;
  final VoidCallback onTap;

  const _GlowPressCard({required this.child, required this.glowColor, required this.onTap});

  @override
  State<_GlowPressCard> createState() => _GlowPressCardState();
}

class _GlowPressCardState extends State<_GlowPressCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _pressed ? widget.glowColor.withValues(alpha: 0.6) : AppColors.divider,
            width: _pressed ? 2 : 1,
          ),
          boxShadow: _pressed
              ? [BoxShadow(color: widget.glowColor.withValues(alpha: 0.2), blurRadius: 16, offset: const Offset(0, 4))]
              : AppShadows.sm,
        ),
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1.0,
          duration: const Duration(milliseconds: 120),
          child: Padding(padding: const EdgeInsets.all(16), child: widget.child),
        ),
      ),
    );
  }
}

// ─── Route Pill ───────────────────────────────────────────────────────────────

class _RoutePill extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  const _RoutePill({required this.label, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 10, color: color),
            const SizedBox(width: 3),
            Flexible(
              child: Text(
                label,
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
