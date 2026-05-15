import 'dart:ui';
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
import '../../screens/profile/profile_screen.dart' show showVerificationSheet;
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
  int _refreshCounter = 0;
  bool _notificationsOpen = false;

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

  Future<void> _refresh() async {
    final profile = context.read<AuthProvider>().profile;
    if (profile == null) return;
    setState(() => _refreshCounter++);
    await Future.wait([
      _loadNotifications(),
      context.read<GroupsProvider>().loadMyGroups(profile.id),
    ]);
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
    if (_notificationsOpen) return;
    final profile = context.read<AuthProvider>().profile;
    if (profile == null) return;
    _notificationsOpen = true;
    final items = await SupabaseService.getRecentNotifications(profile.id);
    if (!mounted) { _notificationsOpen = false; return; }
    await showModalBottomSheet(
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
    _notificationsOpen = false;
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
        body: RefreshIndicator(
          onRefresh: _refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
            // Dark hero header
            SliverToBoxAdapter(child: _HeroHeader(profile: profile, unreadCount: _unreadCount, onNotificationTap: _showNotifications)),
            // Content
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _OnboardingNudges(profile: profile),
                  _CommunityBanner(profile: profile),
                  _NearbyPassengersBanner(key: ValueKey(_refreshCounter), profile: profile),
                  _MoodCard(currentMood: profile.currentMood),
                  const SizedBox(height: 16),
                  _StreakCard(totalRides: profile.totalRides),
                  const SizedBox(height: 16),
                  _FuelMilestoneBanner(fuelSavedLitres: profile.fuelSavedLitres),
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
                    title: 'My lift clubs',
                    action: 'See all',
                    onAction: () => context.go('/groups'),
                  ),
                  const SizedBox(height: 14),
                  _GroupsPreview(userId: profile.id, isDriver: profile.isDriver),
                  const SizedBox(height: 28),
                  const SectionHeader(title: 'Recent activity'),
                  const SizedBox(height: 14),
                  _ActivityFeed(key: ValueKey(_refreshCounter), userId: profile.id),
                  const SizedBox(height: 16),
                ]),
              ),
            ),
          ],
          ),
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
          NavigationDestination(icon: Icon(Icons.people_outline_rounded), selectedIcon: Icon(Icons.people_rounded), label: 'Find Rides'),
          NavigationDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups_rounded), label: 'Lift Clubs'),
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

    return Stack(
      children: [
        // ── Deep background ─────────────────────────────────────────────────
        Positioned.fill(
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF060C18), Color(0xFF0C1A32)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
        ),

        // ── Colour orbs — the "light sources" the glass blurs through ───────
        Positioned(
          top: -60,
          right: -30,
          child: Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  const Color(0xFF2563EB).withValues(alpha: 0.50),
                  const Color(0xFF2563EB).withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -40,
          left: -60,
          child: Container(
            width: 240,
            height: 240,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  const Color(0xFF7C3AED).withValues(alpha: 0.40),
                  const Color(0xFF7C3AED).withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: 20,
          left: 10,
          child: Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  const Color(0xFF0EA5E9).withValues(alpha: 0.22),
                  const Color(0xFF0EA5E9).withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ),

        // ── Content ──────────────────────────────────────────────────────────
        SafeArea(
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
                                  color: Colors.white.withValues(alpha: 0.55),
                                  letterSpacing: 0.3,
                                ),
                              ),
                              const SizedBox(width: 8),
                              _RolePill(role: profile.role as String),
                              if (profile.isVerified as bool) ...[
                                const SizedBox(width: 6),
                                const _VerifiedBadge(),
                              ],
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
                          if ((profile.communityName as String?)?.isNotEmpty == true) ...[
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                const Icon(Icons.location_city_rounded, size: 11, color: Color(0xFF7DD3FC)),
                                const SizedBox(width: 4),
                                Text(
                                  profile.communityName as String,
                                  style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w500, color: const Color(0xFF7DD3FC)),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Notification bell — glass button
                    GestureDetector(
                      onTap: onNotificationTap,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.22),
                                    width: 1,
                                  ),
                                ),
                                child: const Icon(Icons.notifications_outlined, color: Colors.white, size: 22),
                              ),
                            ),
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
                                  border: Border.all(color: const Color(0xFF060C18), width: 2),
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

                // Stats strip — glassmorphism card
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0.13),
                            Colors.white.withValues(alpha: 0.06),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border(
                          top: BorderSide(color: Colors.white.withValues(alpha: 0.38), width: 1),
                          left: BorderSide(color: Colors.white.withValues(alpha: 0.22), width: 1),
                          right: BorderSide(color: Colors.white.withValues(alpha: 0.08), width: 1),
                          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.06), width: 1),
                        ),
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
                    ),
                  ),
                ).animate().fadeIn(delay: 150.ms).slideY(begin: 0.05, end: 0),
              ],
            ),
          ),
        ),
      ],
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

// ─── Verified Badge ───────────────────────────────────────────────────────────

class _VerifiedBadge extends StatelessWidget {
  const _VerifiedBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFF22C55E).withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF22C55E).withValues(alpha: 0.5), width: 1),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.verified_rounded, size: 10, color: Color(0xFF4ADE80)),
          SizedBox(width: 3),
          Text('Verified', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Color(0xFF4ADE80))),
        ],
      ),
    );
  }
}

// ─── Community Banner ─────────────────────────────────────────────────────────

class _CommunityBanner extends StatelessWidget {
  final dynamic profile;
  const _CommunityBanner({required this.profile});

  @override
  Widget build(BuildContext context) {
    final communityName = profile.communityName as String?;
    final isVerified = profile.isVerified as bool? ?? false;

    if (isVerified && communityName != null && communityName.isNotEmpty) {
      return const SizedBox.shrink();
    }

    if (isVerified) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.success.withValues(alpha: 0.2), width: 1),
          ),
          child: Row(
            children: [
              const Icon(Icons.verified_rounded, color: AppColors.success, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Your account is verified. People can trust you.',
                  style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.success),
                ),
              ),
            ],
          ),
        ).animate().fadeIn(delay: 80.ms),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GestureDetector(
        onTap: () => showVerificationSheet(context),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1E3A5F), Color(0xFF0F172A)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 1),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.shield_outlined, color: AppColors.primary, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Verify your identity',
                      style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                    Text(
                      'Verified members get more ride requests and higher trust ratings.',
                      style: GoogleFonts.inter(fontSize: 11, color: AppColors.textOnDarkSecondary, height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('Get verified', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
              ),
            ],
          ),
        ),
      ).animate().fadeIn(delay: 80.ms).slideY(begin: 0.04, end: 0),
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          const Icon(Icons.mood_rounded, color: AppColors.primary, size: 16),
          const SizedBox(width: 8),
          Text('Mood', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
          const SizedBox(width: 10),
          Expanded(
            child: SizedBox(
              height: 32,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: AppConstants.saMoods.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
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
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.primary : AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selected ? AppColors.primary : AppColors.divider,
                          width: selected ? 0 : 1,
                        ),
                      ),
                      child: Text(
                        mood,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 100.ms);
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
        Expanded(child: _ActionTile(label: 'Find rides', icon: Icons.search_rounded, color: AppColors.primary, bg: AppColors.primaryLight, onTap: () => context.go('/matches'))),
        const SizedBox(width: 12),
        if (isDriver)
          Expanded(child: _ActionTile(label: 'My trips', icon: Icons.route_rounded, color: AppColors.accentDark, bg: AppColors.accentLight, onTap: () => context.go('/driver/trips')))
        else
          Expanded(child: _ActionTile(label: 'Requests', icon: Icons.inbox_rounded, color: AppColors.accentDark, bg: AppColors.accentLight, onTap: () => context.go('/passenger/my-requests'))),
        const SizedBox(width: 12),
        if (isDriver)
          Expanded(child: _ActionTile(label: 'Earnings', icon: Icons.bar_chart_rounded, color: AppColors.info, bg: AppColors.infoLight, onTap: () => context.go('/driver/earnings')))
        else
          Expanded(child: _ActionTile(label: 'Lift clubs', icon: Icons.groups_rounded, color: AppColors.info, bg: AppColors.infoLight, onTap: () => context.go('/groups'))),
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
      return GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          context.go(widget.isDriver ? '/groups/create' : '/groups');
        },
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.2), width: 1.5),
            boxShadow: AppShadows.sm,
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.gradientStart, AppColors.gradientEnd],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  widget.isDriver ? Icons.add_road_rounded : Icons.search_rounded,
                  color: Colors.white, size: 26,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.isDriver ? 'Create your first lift club' : 'Find a lift club to join',
                      style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      widget.isDriver
                          ? 'Set your route, times, and seat count — takes 30 seconds.'
                          : 'Browse groups on your route and request to join.',
                      style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.arrow_forward_ios_rounded, color: AppColors.primary, size: 14),
            ],
          ),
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

// ─── Onboarding Nudges / Getting Started ─────────────────────────────────────

class _OnboardingNudges extends StatelessWidget {
  final dynamic profile;
  const _OnboardingNudges({required this.profile});

  @override
  Widget build(BuildContext context) {
    final isDriver = profile.isDriver as bool;
    final hasGroups = context.watch<GroupsProvider>().myGroups.isNotEmpty;
    final totalRides = profile.totalRides as int;

    // Once user has groups AND has done rides, graduate them out of getting-started
    if (hasGroups && totalRides > 0) return const SizedBox.shrink();

    final steps = isDriver ? _driverSteps(hasGroups) : _passengerSteps(hasGroups);
    if (steps.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _GettingStartedCard(isDriver: isDriver, steps: steps),
        const SizedBox(height: 20),
      ],
    ).animate().fadeIn(duration: 400.ms);
  }

  List<_StepData> _driverSteps(bool hasGroups) => [
    _StepData(
      number: 1,
      icon: Icons.directions_car_rounded,
      color: AppColors.primary,
      title: 'Create your lift club',
      subtitle: 'Set your route, times, and how many passengers you can take.',
      action: 'Create now',
      route: '/groups/create',
      done: hasGroups,
    ),
    _StepData(
      number: 2,
      icon: Icons.people_rounded,
      color: AppColors.accent,
      title: 'Share & get members',
      subtitle: 'Passengers on your route will find and request to join.',
      action: 'See matches',
      route: '/matches',
      done: false,
    ),
    _StepData(
      number: 3,
      icon: Icons.receipt_long_rounded,
      color: AppColors.success,
      title: 'Record trip costs',
      subtitle: 'After each trip, log km or costs — the app splits it automatically.',
      action: 'View groups',
      route: '/groups',
      done: false,
    ),
  ];

  List<_StepData> _passengerSteps(bool hasGroups) => [
    _StepData(
      number: 1,
      icon: Icons.search_rounded,
      color: AppColors.primary,
      title: 'Find a lift club',
      subtitle: 'Search for drivers on your route and request to join.',
      action: 'Find matches',
      route: '/matches',
      done: hasGroups,
    ),
    _StepData(
      number: 2,
      icon: Icons.group_add_rounded,
      color: AppColors.accent,
      title: 'Join a group',
      subtitle: 'Once the driver accepts, you\'re in the lift club.',
      action: 'Browse groups',
      route: '/groups',
      done: hasGroups,
    ),
    _StepData(
      number: 3,
      icon: Icons.savings_rounded,
      color: AppColors.success,
      title: 'Split costs & save',
      subtitle: 'Your driver records costs — you\'ll see exactly what you owe.',
      action: 'My groups',
      route: '/groups',
      done: false,
    ),
  ];
}

class _GettingStartedCard extends StatelessWidget {
  final bool isDriver;
  final List<_StepData> steps;
  const _GettingStartedCard({required this.isDriver, required this.steps});

  @override
  Widget build(BuildContext context) {
    final doneCount = steps.where((s) => s.done).length;
    final primaryStep = steps.firstWhere((s) => !s.done, orElse: () => steps.last);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.15), width: 1.5),
        boxShadow: AppShadows.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.06),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
              border: Border(bottom: BorderSide(color: AppColors.primary.withValues(alpha: 0.1))),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isDriver ? Icons.drive_eta_rounded : Icons.airline_seat_recline_normal_rounded,
                    color: AppColors.primary, size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isDriver ? 'Getting started as a Driver' : 'Getting started as a Passenger',
                        style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.textPrimary),
                      ),
                      Text(
                        '$doneCount of ${steps.length} steps done',
                        style: GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                // Progress dots
                Row(
                  children: steps.map((s) => AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: s.done ? 20 : 7,
                    height: 7,
                    margin: const EdgeInsets.only(left: 3),
                    decoration: BoxDecoration(
                      color: s.done ? AppColors.primary : AppColors.divider,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  )).toList(),
                ),
              ],
            ),
          ),

          // Steps list
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: steps.asMap().entries.map((e) {
                final s = e.value;
                final isNext = !s.done && steps.where((x) => !x.done).first == s;
                return _StepRow(step: s, isNext: isNext);
              }).toList(),
            ),
          ),

          // Big CTA for next incomplete step
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: GestureDetector(
              onTap: () { HapticFeedback.lightImpact(); context.go(primaryStep.route); },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.gradientStart, AppColors.gradientEnd],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4))],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(primaryStep.icon, color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      primaryStep.action,
                      style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 16),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  final _StepData step;
  final bool isNext;
  const _StepRow({required this.step, required this.isNext});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: () { HapticFeedback.selectionClick(); context.go(step.route); },
        behavior: HitTestBehavior.opaque,
        child: Row(
        children: [
          // Number/check circle
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: step.done ? AppColors.success : (isNext ? step.color : AppColors.surfaceVariant),
              shape: BoxShape.circle,
              border: step.done || isNext ? null : Border.all(color: AppColors.divider),
            ),
            child: Center(
              child: step.done
                  ? const Icon(Icons.check_rounded, color: Colors.white, size: 16)
                  : Text(
                      '${step.number}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: isNext ? Colors.white : AppColors.textTertiary,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step.title,
                  style: GoogleFonts.inter(
                    fontWeight: step.done ? FontWeight.w500 : FontWeight.w700,
                    fontSize: 13,
                    color: step.done ? AppColors.textSecondary : AppColors.textPrimary,
                    decoration: step.done ? TextDecoration.lineThrough : null,
                    decorationColor: AppColors.textSecondary,
                  ),
                ),
                if (!step.done)
                  Text(step.subtitle, style: GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondary, height: 1.4)),
              ],
            ),
          ),
          if (!step.done)
            const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textTertiary),
        ],
      ),
      ),
    );
  }
}

class _StepData {
  final int number;
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String action;
  final String route;
  final bool done;
  const _StepData({required this.number, required this.icon, required this.color, required this.title, required this.subtitle, required this.action, required this.route, required this.done});
}

// ─── Activity Feed ────────────────────────────────────────────────────────────

class _ActivityFeed extends StatefulWidget {
  final String userId;
  const _ActivityFeed({super.key, required this.userId});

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
        final link = item['link'] as String?;
        final title = (item['title'] as String? ?? '').toLowerCase();
        String? dest = link;
        if (dest == null || dest.isEmpty) {
          if (title.contains('join') || title.contains('group') || title.contains('lift club')) {
            dest = '/groups';
          } else if (title.contains('trip') || title.contains('ride') || title.contains('request')) {
            dest = '/passenger/my-requests';
          }
        }

        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: ScoochCard(
            onTap: dest != null ? () { HapticFeedback.selectionClick(); context.go(dest!); } : null,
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(_timeAgo(item['created_at'] as String? ?? ''), style: Theme.of(context).textTheme.labelSmall),
                    if (dest != null) ...[
                      const SizedBox(height: 2),
                      const Icon(Icons.arrow_forward_ios_rounded, size: 10, color: AppColors.textTertiary),
                    ],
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

// ─── Nearby Passengers Banner ─────────────────────────────────────────────────

class _NearbyPassengersBanner extends StatefulWidget {
  final dynamic profile;
  const _NearbyPassengersBanner({super.key, required this.profile});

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

    if (!mounted) return;
    // Always close the sheet on tap, navigate if there's a link
    if (link != null && link.isNotEmpty) {
      Navigator.of(context, rootNavigator: true).pop();
      GoRouter.of(context).go(link);
    } else {
      // Fallback: guess a sensible destination from notification type/content
      final title = (n['title'] as String? ?? '').toLowerCase();
      String? dest;
      if (title.contains('join') || title.contains('group') || title.contains('lift club')) {
        dest = '/groups';
      } else if (title.contains('trip') || title.contains('ride') || title.contains('request')) {
        dest = '/passenger/my-requests';
      }
      if (dest != null) {
        Navigator.of(context, rootNavigator: true).pop();
        GoRouter.of(context).go(dest);
      }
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
