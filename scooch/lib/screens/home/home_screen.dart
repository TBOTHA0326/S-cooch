import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/groups_provider.dart';
import '../../widgets/common/scooch_card.dart';
import '../../widgets/common/avatar_widget.dart';
import '../../widgets/common/section_header.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _navIndex = 0;

  final _navItems = const [
    BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: 'Home'),
    BottomNavigationBarItem(icon: Icon(Icons.people_outline), activeIcon: Icon(Icons.people), label: 'Matches'),
    BottomNavigationBarItem(icon: Icon(Icons.directions_car_outlined), activeIcon: Icon(Icons.directions_car), label: 'Groups'),
    BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Profile'),
  ];

  void _onNavTap(int index) {
    setState(() => _navIndex = index);
    switch (index) {
      case 1: context.go('/matches');
      case 2: context.go('/groups');
      case 3: context.go('/profile');
      default: break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;

    if (profile == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(24),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _Header(profile: profile),
                  const SizedBox(height: 24),
                  _MoodCard(currentMood: profile.currentMood),
                  const SizedBox(height: 24),
                  _StatsRow(profile: profile),
                  const SizedBox(height: 24),
                  SectionHeader(
                    title: 'Quick actions',
                    action: 'View all',
                    onAction: () => context.go('/groups'),
                  ),
                  const SizedBox(height: 12),
                  _QuickActions(isDriver: profile.isDriver),
                  const SizedBox(height: 24),
                  SectionHeader(
                    title: 'My groups',
                    action: 'See all',
                    onAction: () => context.go('/groups'),
                  ),
                  const SizedBox(height: 12),
                  _GroupsPreview(userId: profile.id, isDriver: profile.isDriver),
                ]),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _navIndex,
        onTap: _onNavTap,
        items: _navItems,
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final dynamic profile;
  const _Header({required this.profile});

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${_greeting()},', style: Theme.of(context).textTheme.bodyMedium),
              Text(
                profile.nickname.isNotEmpty ? profile.nickname : profile.displayName,
                style: Theme.of(context).textTheme.titleLarge,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: () => context.go('/profile'),
          child: AvatarWidget(
            avatarUrl: profile.avatarUrl,
            displayName: profile.displayName,
            size: 48,
          ),
        ),
      ],
    ).animate().fadeIn(duration: 400.ms);
  }
}

class _MoodCard extends StatelessWidget {
  final String? currentMood;
  const _MoodCard({this.currentMood});

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();

    return ScoochCard(
      color: AppColors.primary.withValues(alpha: 0.08),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.mood, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Text('Today\'s mood', style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 12),
          if (currentMood != null)
            Text(currentMood!, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 12),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: AppConstants.saMoods.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final mood = AppConstants.saMoods[i];
                final selected = mood == currentMood;
                return GestureDetector(
                  onTap: () => auth.updateMood(mood),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primary : AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: selected ? AppColors.primary : AppColors.textSecondary.withValues(alpha: 0.2)),
                    ),
                    child: Text(
                      mood,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: selected ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 100.ms);
  }
}

class _StatsRow extends StatelessWidget {
  final dynamic profile;
  const _StatsRow({required this.profile});

  @override
  Widget build(BuildContext context) {
    final co2Saved = profile.fuelSavedLitres * AppConstants.co2GramsPerLitre / 1000;

    return Row(
      children: [
        Expanded(child: _StatCard(label: 'Total rides', value: '${profile.totalRides}', icon: Icons.directions_car_outlined, color: AppColors.primary)),
        const SizedBox(width: 12),
        Expanded(child: _StatCard(label: 'Fuel saved', value: '${profile.fuelSavedLitres.toStringAsFixed(1)}L', icon: Icons.local_gas_station_outlined, color: AppColors.accent)),
        const SizedBox(width: 12),
        Expanded(child: _StatCard(label: 'CO₂ saved', value: '${co2Saved.toStringAsFixed(1)}kg', icon: Icons.eco_outlined, color: AppColors.success)),
      ],
    ).animate().fadeIn(delay: 150.ms);
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({required this.label, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return ScoochCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 2),
          Text(label, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  final bool isDriver;
  const _QuickActions({required this.isDriver});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ScoochCard(
            onTap: () => context.go('/matches'),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.search, color: AppColors.primary),
                ),
                const SizedBox(height: 8),
                Text('Find matches', style: Theme.of(context).textTheme.labelSmall, textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        if (isDriver)
          Expanded(
            child: ScoochCard(
              onTap: () => context.go('/driver/trip-planner'),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.map_outlined, color: AppColors.secondary),
                  ),
                  const SizedBox(height: 8),
                  Text('Plan trip', style: Theme.of(context).textTheme.labelSmall, textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        if (!isDriver)
          Expanded(
            child: ScoochCard(
              onTap: () => context.go('/groups'),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.group_add_outlined, color: AppColors.secondary),
                  ),
                  const SizedBox(height: 8),
                  Text('Join group', style: Theme.of(context).textTheme.labelSmall, textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        const SizedBox(width: 12),
        Expanded(
          child: ScoochCard(
            onTap: () => context.go('/profile'),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.info.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.receipt_long_outlined, color: AppColors.info),
                ),
                const SizedBox(height: 8),
                Text('My costs', style: Theme.of(context).textTheme.labelSmall, textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ],
    ).animate().fadeIn(delay: 200.ms);
  }
}

class _GroupsPreview extends StatefulWidget {
  final String userId;
  final bool isDriver;
  const _GroupsPreview({required this.userId, required this.isDriver});

  @override
  State<_GroupsPreview> createState() => _GroupsPreviewState();
}

class _GroupsPreviewState extends State<_GroupsPreview> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GroupsProvider>().loadMyGroups(widget.userId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final groups = context.watch<GroupsProvider>();

    if (groups.loading) return const Center(child: CircularProgressIndicator());

    if (groups.myGroups.isEmpty) {
      return ScoochCard(
        child: Column(
          children: [
            const Icon(Icons.directions_car_outlined, color: AppColors.textSecondary, size: 40),
            const SizedBox(height: 12),
            Text('No groups yet', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              widget.isDriver ? 'Create a group and invite passengers.' : 'Find a lift club to join.',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return Column(
      children: groups.myGroups.take(3).map((g) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: ScoochCard(
            onTap: () => context.go('/groups/${g.id}'),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.directions_car, color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(g.name, style: Theme.of(context).textTheme.titleMedium),
                      Text('${g.homeArea} → ${g.destination}', style: Theme.of(context).textTheme.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(g.departureTime, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary)),
                    Text('${g.currentMembers}/${g.maxSeats + 1} members', style: Theme.of(context).textTheme.labelSmall),
                  ],
                ),
              ],
            ),
          ),
        );
      }).toList(),
    ).animate().fadeIn(delay: 250.ms);
  }
}
