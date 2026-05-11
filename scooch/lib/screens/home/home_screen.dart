import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/groups_provider.dart';
import '../../services/supabase_service.dart';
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
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    final profile = context.read<AuthProvider>().profile;
    if (profile == null) return;
    try {
      final items = await SupabaseService.getUnreadNotifications(profile.id);
      if (mounted) setState(() => _unreadCount = items.length);
    } catch (_) {}
  }

  Future<void> _showNotifications() async {
    final profile = context.read<AuthProvider>().profile;
    if (profile == null) return;
    final items = await SupabaseService.getUnreadNotifications(profile.id);
    if (!mounted) return;
    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You\'re all caught up!')),
      );
      return;
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _NotificationsSheet(notifications: items),
    ).then((_) async {
      await SupabaseService.markAllNotificationsRead(profile.id);
      if (mounted) setState(() => _unreadCount = 0);
    });
  }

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

    if (profile == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: CustomScrollView(
          slivers: [
            // Dark hero header
            SliverToBoxAdapter(child: _HeroHeader(profile: profile, unreadCount: _unreadCount, onNotificationTap: _showNotifications)),
            // Content
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _OnboardingNudges(profile: profile),
                  _MoodCard(currentMood: profile.currentMood),
                  const SizedBox(height: 24),
                  _StatsRow(profile: profile),
                  const SizedBox(height: 28),
                  SectionHeader(
                    title: 'Quick actions',
                    action: 'View all',
                    onAction: () => context.go('/groups'),
                  ),
                  const SizedBox(height: 14),
                  _QuickActions(isDriver: profile.isDriver),
                  const SizedBox(height: 28),
                  SectionHeader(
                    title: 'My groups',
                    action: 'See all',
                    onAction: () => context.go('/groups'),
                  ),
                  const SizedBox(height: 14),
                  _GroupsPreview(userId: profile.id, isDriver: profile.isDriver),
                  const SizedBox(height: 28),
                  const SectionHeader(title: 'Recent activity'),
                  const SizedBox(height: 14),
                  _ActivityFeed(userId: profile.id),
                  const SizedBox(height: 16),
                ]),
              ),
            ),
          ],
        ),
        bottomNavigationBar: _BottomNav(currentIndex: _navIndex, onTap: _onNavTap),
      ),
    );
  }
}

// ─── Bottom Nav ───────────────────────────────────────────────────────────────

class _BottomNav extends StatelessWidget {
  final int currentIndex;
  final void Function(int) onTap;

  const _BottomNav({required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(top: BorderSide(color: AppColors.divider, width: 1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: onTap,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.people_outline_rounded), selectedIcon: Icon(Icons.people_rounded), label: 'Matches'),
          NavigationDestination(icon: Icon(Icons.directions_car_outlined), selectedIcon: Icon(Icons.directions_car_rounded), label: 'Groups'),
          NavigationDestination(icon: Icon(Icons.person_outline_rounded), selectedIcon: Icon(Icons.person_rounded), label: 'Profile'),
        ],
      ),
    );
  }
}

// ─── Hero Header ─────────────────────────────────────────────────────────────

class _HeroHeader extends StatelessWidget {
  final dynamic profile;
  final int unreadCount;
  final VoidCallback onNotificationTap;

  const _HeroHeader({required this.profile, required this.unreadCount, required this.onNotificationTap});

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final name = (profile.nickname as String).isNotEmpty
        ? profile.nickname as String
        : (profile.displayName as String).split(' ').first;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E3A5F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _greeting(),
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textOnDarkSecondary,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          name,
                          style: GoogleFonts.inter(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -0.5,
                            height: 1.2,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Notification bell
                  GestureDetector(
                    onTap: onNotificationTap,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.15), width: 1),
                          ),
                          child: const Icon(Icons.notifications_outlined, color: Colors.white, size: 22),
                        ),
                        if (unreadCount > 0)
                          Positioned(
                            right: -4,
                            top: -4,
                            child: Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                color: AppColors.error,
                                shape: BoxShape.circle,
                                border: Border.all(color: const Color(0xFF0F172A), width: 2),
                              ),
                              child: Center(
                                child: Text(
                                  '$unreadCount',
                                  style: GoogleFonts.inter(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () => GoRouter.of(context).go('/profile'),
                    child: AvatarWidget(
                      avatarUrl: profile.avatarUrl as String?,
                      displayName: profile.displayName as String,
                      size: 44,
                      showBorder: true,
                    ),
                  ),
                ],
              ).animate().fadeIn(duration: 400.ms),

              const SizedBox(height: 24),

              // Mini stats strip
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.12), width: 1),
                ),
                child: Row(
                  children: [
                    _HeroStat(
                      value: '${profile.totalRides}',
                      label: 'Rides',
                      icon: Icons.directions_car_rounded,
                    ),
                    _HeroStatDivider(),
                    _HeroStat(
                      value: '${(profile.fuelSavedLitres as double).toStringAsFixed(1)}L',
                      label: 'Fuel saved',
                      icon: Icons.local_gas_station_rounded,
                      color: AppColors.accent,
                    ),
                    _HeroStatDivider(),
                    _HeroStat(
                      value: '${((profile.fuelSavedLitres as double) * AppConstants.co2GramsPerLitre / 1000).toStringAsFixed(1)}kg',
                      label: 'CO₂ saved',
                      icon: Icons.eco_rounded,
                      color: AppColors.success,
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 150.ms).slideY(begin: 0.05, end: 0),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;

  const _HeroStat({
    required this.value,
    required this.label,
    required this.icon,
    this.color = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppColors.textOnDarkSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStatDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 40,
      color: Colors.white.withValues(alpha: 0.12),
      margin: const EdgeInsets.symmetric(horizontal: 4),
    );
  }
}

// ─── Mood Card ────────────────────────────────────────────────────────────────

class _MoodCard extends StatelessWidget {
  final String? currentMood;
  const _MoodCard({this.currentMood});

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();

    return ScoochCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.mood_rounded, color: AppColors.primary, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Scooch Mood', style: Theme.of(context).textTheme.titleMedium),
                    if (currentMood != null)
                      Text(currentMood!, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 38,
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
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primary : AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected ? AppColors.primary : AppColors.divider,
                        width: selected ? 0 : 1,
                      ),
                      boxShadow: selected ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 3))] : null,
                    ),
                    child: Text(
                      mood,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : AppColors.textSecondary,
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

// ─── Stats Row ────────────────────────────────────────────────────────────────

class _StatsRow extends StatelessWidget {
  final dynamic profile;
  const _StatsRow({required this.profile});

  @override
  Widget build(BuildContext context) {
    final co2Saved = (profile.fuelSavedLitres as double) * AppConstants.co2GramsPerLitre / 1000;

    return Row(
      children: [
        Expanded(child: _StatCard(label: 'Total rides', value: '${profile.totalRides}', icon: Icons.directions_car_rounded, color: AppColors.primary, bg: AppColors.primaryLight)),
        const SizedBox(width: 12),
        Expanded(child: _StatCard(label: 'Fuel saved', value: '${(profile.fuelSavedLitres as double).toStringAsFixed(1)}L', icon: Icons.local_gas_station_rounded, color: AppColors.accentDark, bg: AppColors.accentLight)),
        const SizedBox(width: 12),
        Expanded(child: _StatCard(label: 'CO₂ saved', value: '${co2Saved.toStringAsFixed(1)}kg', icon: Icons.eco_rounded, color: AppColors.success, bg: AppColors.successLight)),
      ],
    ).animate().fadeIn(delay: 150.ms);
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color bg;

  const _StatCard({required this.label, required this.value, required this.icon, required this.color, required this.bg});

  @override
  Widget build(BuildContext context) {
    return ScoochCard(
      padding: const EdgeInsets.all(14),
      color: AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 10),
          Text(value, style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary, letterSpacing: -0.5)),
          const SizedBox(height: 2),
          Text(label, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}

// ─── Quick Actions ────────────────────────────────────────────────────────────

class _QuickActions extends StatelessWidget {
  final bool isDriver;
  const _QuickActions({required this.isDriver});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _ActionTile(label: 'Find matches', icon: Icons.search_rounded, color: AppColors.primary, bg: AppColors.primaryLight, onTap: () => context.go('/matches'))),
        const SizedBox(width: 12),
        if (isDriver)
          Expanded(child: _ActionTile(label: 'My trips', icon: Icons.map_rounded, color: AppColors.accentDark, bg: AppColors.accentLight, onTap: () => context.go('/driver/trips')))
        else
          Expanded(child: _ActionTile(label: 'My requests', icon: Icons.inbox_rounded, color: AppColors.accentDark, bg: AppColors.accentLight, onTap: () => context.go('/passenger/my-requests'))),
        const SizedBox(width: 12),
        Expanded(child: _ActionTile(label: 'My costs', icon: Icons.receipt_long_rounded, color: AppColors.info, bg: AppColors.infoLight, onTap: () => context.go('/profile'))),
      ],
    ).animate().fadeIn(delay: 200.ms);
  }
}

class _ActionTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final Color bg;
  final VoidCallback onTap;

  const _ActionTile({required this.label, required this.icon, required this.color, required this.bg, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ScoochCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      child: Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

// ─── Groups Preview ───────────────────────────────────────────────────────────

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
      final gp = context.read<GroupsProvider>();
      if (gp.myGroups.isEmpty) gp.loadMyGroups(widget.userId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final groups = context.watch<GroupsProvider>();

    if (groups.loading) {
      return _GroupSkeleton();
    }

    if (groups.myGroups.isEmpty) {
      return ScoochCard(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.directions_car_rounded, color: AppColors.primary, size: 32),
            ),
            const SizedBox(height: 14),
            Text('No groups yet', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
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
      children: groups.myGroups.take(3).toList().asMap().entries.map((e) {
        final g = e.value;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: ScoochCard(
            onTap: () => context.go('/groups/${g.id}'),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.gradientStart, AppColors.gradientEnd],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.directions_car_rounded, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(g.name, style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 3),
                      Text('${g.homeArea} → ${g.destination}', style: Theme.of(context).textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        g.departureTime,
                        style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('${g.currentMembers}/${g.maxSeats + 1}', style: Theme.of(context).textTheme.labelSmall),
                  ],
                ),
              ],
            ),
          ).animate().fadeIn(delay: Duration(milliseconds: 60 * e.key)),
        );
      }).toList(),
    );
  }
}

class _GroupSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(2, (i) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Container(
          height: 78,
          decoration: BoxDecoration(
            color: AppColors.divider.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      )),
    );
  }
}

// ─── Onboarding Nudges ────────────────────────────────────────────────────────

class _OnboardingNudges extends StatelessWidget {
  final dynamic profile;
  const _OnboardingNudges({required this.profile});

  @override
  Widget build(BuildContext context) {
    final nudges = <_NudgeData>[];

    if (profile.avatarUrl == null || (profile.avatarUrl as String).isEmpty) {
      nudges.add(_NudgeData(icon: Icons.camera_alt_rounded, color: AppColors.primary, title: 'Add a profile photo', subtitle: 'Help your lift club recognise you.', action: 'Add photo', route: '/profile/edit'));
    }
    if ((profile.nickname as String).isEmpty) {
      nudges.add(_NudgeData(icon: Icons.tag_rounded, color: AppColors.accentDark, title: 'Pick a commuter nickname', subtitle: 'Stand out with a fun handle.', action: 'Set nickname', route: '/profile/edit'));
    }
    if (profile.totalRides == 0) {
      nudges.add(_NudgeData(icon: Icons.search_rounded, color: AppColors.success, title: 'Find your first match', subtitle: 'See who\'s on your route.', action: 'Find matches', route: '/matches'));
    }

    if (nudges.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        ...nudges.asMap().entries.map((e) {
          final n = e.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GestureDetector(
              onTap: () => context.go(n.route),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: n.color.withValues(alpha: 0.2), width: 1.5),
                  boxShadow: AppShadows.sm,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: n.color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                      child: Icon(n.icon, color: n.color, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(n.title, style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.textPrimary)),
                          Text(n.subtitle, style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: n.color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(n.action, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: n.color)),
                          const SizedBox(width: 4),
                          Icon(Icons.arrow_forward_ios_rounded, size: 10, color: n.color),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ).animate().fadeIn(delay: Duration(milliseconds: 80 * e.key)).slideX(begin: 0.03, end: 0),
          );
        }),
        const SizedBox(height: 14),
      ],
    );
  }
}

class _NudgeData {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String action;
  final String route;
  const _NudgeData({required this.icon, required this.color, required this.title, required this.subtitle, required this.action, required this.route});
}

// ─── Activity Feed ────────────────────────────────────────────────────────────

class _ActivityFeed extends StatefulWidget {
  final String userId;
  const _ActivityFeed({required this.userId});

  @override
  State<_ActivityFeed> createState() => _ActivityFeedState();
}

class _ActivityFeedState extends State<_ActivityFeed> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await SupabaseService.getActivityFeed(widget.userId);
      if (mounted) setState(() { _items = data; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Color _color(String type) => switch (type) {
    'success' => AppColors.success,
    'warning' => AppColors.warning,
    'error' => AppColors.error,
    _ => AppColors.primary,
  };

  IconData _icon(String type) => switch (type) {
    'success' => Icons.check_circle_rounded,
    'warning' => Icons.warning_rounded,
    'error' => Icons.error_rounded,
    _ => Icons.notifications_rounded,
  };

  String _timeAgo(String isoDate) {
    try {
      final diff = DateTime.now().difference(DateTime.parse(isoDate).toLocal());
      if (diff.inMinutes < 60) return '${diff.inMinutes}m';
      if (diff.inHours < 24) return '${diff.inHours}h';
      return '${diff.inDays}d';
    } catch (_) { return ''; }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Column(children: List.generate(3, (i) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Container(height: 66, decoration: BoxDecoration(color: AppColors.divider.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(18))),
      )));
    }

    if (_items.isEmpty) {
      return ScoochCard(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: AppColors.surfaceVariant, borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.timeline_rounded, color: AppColors.textSecondary, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text('No activity yet — your ride history will appear here.', style: Theme.of(context).textTheme.bodyMedium),
            ),
          ],
        ),
      );
    }

    return Column(
      children: _items.take(5).toList().asMap().entries.map((e) {
        final item = e.value;
        final type = item['type'] as String? ?? 'info';
        final color = _color(type);
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: ScoochCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                  child: Icon(_icon(type), color: color, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item['title'] as String? ?? '', style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 2),
                      Text(item['body'] as String? ?? '', style: Theme.of(context).textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(_timeAgo(item['created_at'] as String? ?? ''), style: Theme.of(context).textTheme.labelSmall),
              ],
            ),
          ).animate().fadeIn(delay: Duration(milliseconds: 60 * e.key)),
        );
      }).toList(),
    );
  }
}

// ─── Notifications Sheet ──────────────────────────────────────────────────────

class _NotificationsSheet extends StatelessWidget {
  final List<Map<String, dynamic>> notifications;
  const _NotificationsSheet({required this.notifications});

  Color _color(String type) => switch (type) {
    'success' => AppColors.success,
    'warning' => AppColors.warning,
    'error' => AppColors.error,
    _ => AppColors.primary,
  };

  IconData _icon(String type) => switch (type) {
    'success' => Icons.check_circle_rounded,
    'warning' => Icons.warning_rounded,
    'error' => Icons.error_rounded,
    _ => Icons.notifications_rounded,
  };

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.5,
      maxChildSize: 0.9,
      builder: (_, sc) => SingleChildScrollView(
        controller: sc,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 20),
            Text('Notifications', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            ...notifications.map((n) {
              final type = n['type'] as String? ?? 'info';
              final color = _color(type);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ScoochCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                        child: Icon(_icon(type), color: color, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(n['title'] as String, style: Theme.of(context).textTheme.titleSmall),
                            const SizedBox(height: 3),
                            Text(n['body'] as String, style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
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
