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
import '../../widgets/common/animated_counter.dart';
import '../../widgets/common/confetti_overlay.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _navIndex = 0;
  int _unreadCount = 0;
  bool _celebrated = false;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkMilestone());
  }

  void _checkMilestone() {
    if (_celebrated) return;
    final milestone = context.read<AuthProvider>().consumePendingMilestone();
    if (milestone == null || !mounted) return;
    _celebrated = true;

    final (emoji, title, subtitle) = switch (milestone) {
      1  => ('🚀', 'First Scooch!', 'You\'ve completed your very first shared ride. Welcome to the club!'),
      10 => ('🔟', 'Regular Rider!', '10 rides in the bag — you\'re officially a S\'cooch regular!'),
      25 => ('🏅', 'Road Warrior!', '25 rides done — you\'re saving serious cash and the planet!'),
      50 => ('🌟', 'Scooch Legend!', '50 rides?! You are an absolute legend. The road thanks you.'),
      _  => ('🎉', 'Milestone!', 'You hit a new milestone!'),
    };

    showConfetti(context);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 56)),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(subtitle, style: Theme.of(context).textTheme.bodyMedium, textAlign: TextAlign.center),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Awesome! 🎉'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _loadNotifications() async {
    final profile = context.read<AuthProvider>().profile;
    if (profile == null) return;
    try {
      final items = await SupabaseService.getRecentNotifications(profile.id);
      if (mounted) setState(() => _unreadCount = items.where((n) => n['read'] != true).length);
    } catch (_) {}
  }

  Future<void> _showNotifications() async {
    final profile = context.read<AuthProvider>().profile;
    if (profile == null) return;
    final items = await SupabaseService.getRecentNotifications(profile.id);
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _NotificationsSheet(
        notifications: items,
        onRead: (id) async {
          await SupabaseService.markNotificationRead(id);
          if (mounted) setState(() => _unreadCount = (_unreadCount - 1).clamp(0, 999));
        },
      ),
    );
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
                  _NearbyPassengersBanner(profile: profile),
                  _MoodCard(currentMood: profile.currentMood),
                  const SizedBox(height: 16),
                  _StreakCard(totalRides: profile.totalRides),
                  const SizedBox(height: 16),
                  _FuelMilestoneBanner(fuelSavedLitres: profile.fuelSavedLitres),
                  const SizedBox(height: 8),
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
                        Row(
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
                            const SizedBox(width: 8),
                            _RolePill(role: profile.role as String),
                          ],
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

class _RolePill extends StatelessWidget {
  final String role;
  const _RolePill({required this.role});

  @override
  Widget build(BuildContext context) {
    final isDriver = role == 'Driver' || role == 'Both';
    final color = isDriver ? const Color(0xFF60A5FA) : const Color(0xFF34D399);
    final icon = isDriver ? Icons.drive_eta : Icons.airline_seat_recline_normal;
    final label = role == 'Both' ? 'Driver & Passenger' : role;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
        ],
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
          AnimatedCounter(
            value: double.tryParse(value.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0,
            formatter: (v) {
              if (value.endsWith('L')) return '${v.toStringAsFixed(1)}L';
              if (value.endsWith('kg')) return '${v.toStringAsFixed(1)}kg';
              return v.toInt().toString();
            },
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
                  onTap: () {
                    HapticFeedback.lightImpact();
                    auth.updateMood(mood);
                  },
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
                      boxShadow: selected ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 3))] : null,
                    ),
                    child: Text(
                      mood,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : AppColors.textSecondary,
                      ),
                    ),
                  ).animate(target: selected ? 1 : 0).scale(begin: const Offset(1, 1), end: const Offset(1.05, 1.05), duration: 150.ms),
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
          AnimatedCounter(
            value: double.tryParse(value.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0,
            formatter: (v) {
              if (value.endsWith('L')) return '${v.toStringAsFixed(1)}L';
              if (value.endsWith('kg')) return '${v.toStringAsFixed(1)}kg';
              return v.toInt().toString();
            },
            style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary, letterSpacing: -0.5),
          ),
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
          Expanded(child: _ActionTile(label: 'My trips', icon: Icons.route_rounded, color: AppColors.accentDark, bg: AppColors.accentLight, onTap: () => context.go('/driver/trips')))
        else
          Expanded(child: _ActionTile(label: 'My requests', icon: Icons.inbox_rounded, color: AppColors.accentDark, bg: AppColors.accentLight, onTap: () => context.go('/passenger/my-requests'))),
        const SizedBox(width: 12),
        if (isDriver)
          Expanded(child: _ActionTile(label: 'Earnings', icon: Icons.bar_chart_rounded, color: AppColors.info, bg: AppColors.infoLight, onTap: () => context.go('/driver/earnings')))
        else
          Expanded(child: _ActionTile(label: 'Lift clubs', icon: Icons.group_rounded, color: AppColors.info, bg: AppColors.infoLight, onTap: () => context.go('/groups'))),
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
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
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

// ─── Nearby Passengers Banner ─────────────────────────────────────────────────

class _NearbyPassengersBanner extends StatefulWidget {
  final dynamic profile;
  const _NearbyPassengersBanner({required this.profile});

  @override
  State<_NearbyPassengersBanner> createState() => _NearbyPassengersBannerState();
}

class _NearbyPassengersBannerState extends State<_NearbyPassengersBanner> {
  int _count = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final posts = await SupabaseService.getPassengerPosts(
        excludeUserId: widget.profile?.id as String?,
        nearArea: widget.profile?.homeArea as String?,
        nearDestination: widget.profile?.destination as String?,
      );
      if (mounted) setState(() => _count = posts.length);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (_count == 0) return const SizedBox.shrink();

    final isDriver = widget.profile?.isDriver as bool? ?? false;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GestureDetector(
        onTap: () => context.go('/groups'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: isDriver ? AppColors.primary.withValues(alpha: 0.08) : AppColors.accent.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDriver ? AppColors.primary.withValues(alpha: 0.25) : AppColors.accent.withValues(alpha: 0.25),
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDriver ? AppColors.primaryLight : AppColors.accentLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isDriver ? Icons.person_search_rounded : Icons.directions_car_outlined,
                  color: isDriver ? AppColors.primary : AppColors.accentDark,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isDriver
                          ? '$_count passenger${_count == 1 ? '' : 's'} looking for a lift near you'
                          : '$_count lift request${_count == 1 ? '' : 's'} on your route',
                      style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.textPrimary),
                    ),
                    Text(
                      isDriver ? 'Tap to see who needs a ride' : 'Tap to browse lift requests',
                      style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 12,
                color: isDriver ? AppColors.primary : AppColors.accentDark,
              ),
            ],
          ),
        ),
      ).animate().fadeIn(delay: 90.ms).slideX(begin: 0.03, end: 0),
    );
  }
}

// ─── Notifications Sheet ──────────────────────────────────────────────────────

class _NotificationsSheet extends StatefulWidget {
  final List<Map<String, dynamic>> notifications;
  final Future<void> Function(String id) onRead;

  const _NotificationsSheet({required this.notifications, required this.onRead});

  @override
  State<_NotificationsSheet> createState() => _NotificationsSheetState();
}

class _NotificationsSheetState extends State<_NotificationsSheet> {
  late final List<Map<String, dynamic>> _items;

  @override
  void initState() {
    super.initState();
    _items = List.from(widget.notifications);
  }

  Color _color(String type) => switch (type) {
    'success' => AppColors.success,
    'warning' => AppColors.warning,
    'error'   => AppColors.error,
    _         => AppColors.primary,
  };

  IconData _icon(String type) => switch (type) {
    'success' => Icons.check_circle_rounded,
    'warning' => Icons.warning_rounded,
    'error'   => Icons.error_rounded,
    _         => Icons.notifications_rounded,
  };

  Future<void> _tap(Map<String, dynamic> n, int index) async {
    HapticFeedback.selectionClick();
    final isRead = n['read'] == true;
    final link = n['link'] as String?;

    if (!isRead) {
      final id = n['id']?.toString();
      if (id != null) {
        setState(() => _items[index] = {..._items[index], 'read': true});
        await widget.onRead(id);
      }
    }

    if (link != null && mounted) {
      Navigator.of(context).pop();
      context.go(link);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.55,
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
            Row(
              children: [
                Text('Notifications', style: Theme.of(context).textTheme.headlineSmall),
                const Spacer(),
                if (_items.any((n) => n['read'] != true))
                  TextButton(
                    onPressed: () async {
                      final profile = context.read<AuthProvider>().profile;
                      if (profile == null) return;
                      await SupabaseService.markAllNotificationsRead(profile.id);
                      setState(() {
                        for (var i = 0; i < _items.length; i++) {
                          _items[i] = {..._items[i], 'read': true};
                        }
                      });
                    },
                    child: const Text('Mark all read'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (_items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Column(
                    children: [
                      const Icon(Icons.notifications_none_rounded, size: 48, color: AppColors.textSecondary),
                      const SizedBox(height: 12),
                      Text('You\'re all caught up!', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                    ],
                  ),
                ),
              )
            else
              ..._items.asMap().entries.map((entry) {
                final i = entry.key;
                final n = entry.value;
                final type = n['type'] as String? ?? 'info';
                final color = _color(type);
                final isRead = n['read'] == true;
                final hasLink = (n['link'] as String?) != null;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GestureDetector(
                    onTap: () => _tap(n, i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      decoration: BoxDecoration(
                        color: isRead ? AppColors.surface : color.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isRead ? AppColors.divider : color.withValues(alpha: 0.25),
                          width: isRead ? 1 : 1.5,
                        ),
                      ),
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: isRead ? 0.07 : 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(_icon(type), color: color.withValues(alpha: isRead ? 0.6 : 1.0), size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        n['title'] as String? ?? '',
                                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                          color: isRead ? AppColors.textSecondary : AppColors.textPrimary,
                                          fontWeight: isRead ? FontWeight.w500 : FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    if (!isRead)
                                      Container(
                                        width: 8,
                                        height: 8,
                                        margin: const EdgeInsets.only(left: 8, top: 4),
                                        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  n['body'] as String? ?? '',
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: isRead ? AppColors.textTertiary : AppColors.textSecondary,
                                  ),
                                ),
                                if (hasLink) ...[
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Icon(Icons.arrow_forward_rounded, size: 12, color: color.withValues(alpha: isRead ? 0.4 : 0.8)),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Tap to view',
                                        style: TextStyle(fontSize: 11, color: color.withValues(alpha: isRead ? 0.4 : 0.8), fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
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

// ─── Streak Card ──────────────────────────────────────────────────────────────

class _StreakCard extends StatelessWidget {
  final int totalRides;
  const _StreakCard({required this.totalRides});

  @override
  Widget build(BuildContext context) {
    final streak = (totalRides % 7 == 0 && totalRides > 0) ? 7 : totalRides % 7;
    final hasStreak = streak > 0;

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
                  color: hasStreak ? const Color(0xFFFFF7ED) : AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  hasStreak ? '🔥' : '💤',
                  style: const TextStyle(fontSize: 18),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Commute Streak', style: Theme.of(context).textTheme.titleMedium),
                    Text(
                      hasStreak ? '$streak day${streak == 1 ? "" : "s"} this week' : 'Start your streak today!',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: hasStreak ? const Color(0xFFEA580C) : AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (hasStreak)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFFF97316), Color(0xFFEF4444)]),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '🔥 $streak',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: List.generate(7, (i) {
              final lit = i < streak;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: i < 6 ? 4 : 0),
                  child: AnimatedContainer(
                    duration: Duration(milliseconds: 200 + i * 50),
                    height: 8,
                    decoration: BoxDecoration(
                      color: lit
                          ? (i == streak - 1 ? const Color(0xFFEF4444) : const Color(0xFFF97316))
                          : AppColors.divider,
                      borderRadius: BorderRadius.circular(4),
                      boxShadow: lit
                          ? [BoxShadow(color: const Color(0xFFF97316).withValues(alpha: 0.4), blurRadius: 6, offset: const Offset(0, 2))]
                          : null,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                .map((d) => Expanded(child: Text(d, style: Theme.of(context).textTheme.labelSmall, textAlign: TextAlign.center)))
                .toList(),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 180.ms).slideY(begin: 0.05, end: 0);
  }
}

// ─── Fuel Milestone Banner ────────────────────────────────────────────────────

class _FuelMilestoneBanner extends StatelessWidget {
  final double fuelSavedLitres;
  const _FuelMilestoneBanner({required this.fuelSavedLitres});

  @override
  Widget build(BuildContext context) {
    final milestone = _getMilestone(fuelSavedLitres);
    if (milestone == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF064E3B), Color(0xFF065F46)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Text(milestone.$1, style: const TextStyle(fontSize: 32)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(milestone.$2, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white)),
                  const SizedBox(height: 3),
                  Text(milestone.$3, style: const TextStyle(fontSize: 12, color: Color(0xFF6EE7B7))),
                ],
              ),
            ),
          ],
        ),
      ).animate().fadeIn(delay: 200.ms).scale(begin: const Offset(0.95, 0.95), end: const Offset(1, 1)),
    );
  }

  static (String, String, String)? _getMilestone(double litres) {
    if (litres >= 120) return ('🚀', 'Epic Saver!', 'You\'ve saved enough fuel to drive from Joburg to Cape Town!');
    if (litres >= 80) return ('🐘', 'Kruger Champion', 'You\'ve saved enough fuel for a round trip to Kruger Park!');
    if (litres >= 40) return ('🏖️', 'Durban Tripper!', 'You\'ve saved enough fuel to drive to Durban and back!');
    if (litres >= 20) return ('🌿', 'Eco Star', 'You\'ve saved ${litres.toStringAsFixed(0)}L of fuel — keep going!');
    if (litres >= 10) return ('⛽', 'Petrol Saver', 'You\'ve saved ${litres.toStringAsFixed(1)}L of fuel so far!');
    return null;
  }
}
