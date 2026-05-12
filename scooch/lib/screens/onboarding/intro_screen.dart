import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme.dart';
import '../../core/router.dart' show setSeenIntro;

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final _pageCtrl = PageController();
  int _current = 0;

  static const _pages = [
    _IntroPage(
      icon: Icons.directions_car_rounded,
      iconBg: Color(0xFF0EA5E9),
      badge: Icons.group_rounded,
      title: 'Stop driving\nalone.',
      subtitle: 'S\'cooch connects you with people who travel the same route every day. Split the cost, share the ride.',
      highlight: 'Save up to 75% on fuel costs',
      highlightIcon: Icons.local_gas_station_rounded,
      accentColor: AppColors.primary,
    ),
    _IntroPage(
      icon: Icons.route_rounded,
      iconBg: Color(0xFF22C55E),
      badge: Icons.schedule_rounded,
      title: 'Your route.\nYour schedule.',
      subtitle: 'No maps needed. Tell us your area and destination — we match you with commuters who fit your exact route and time.',
      highlight: 'Route-based matching in seconds',
      highlightIcon: Icons.flash_on_rounded,
      accentColor: AppColors.success,
    ),
    _IntroPage(
      icon: Icons.receipt_long_rounded,
      iconBg: Color(0xFFF59E0B),
      badge: Icons.check_circle_rounded,
      title: 'Fair costs.\nZero awkward\nsplits.',
      subtitle: 'Drivers record fuel and toll costs. The app splits it evenly, generates a receipt, and tracks who\'s paid.',
      highlight: 'Transparent cost sharing built in',
      highlightIcon: Icons.verified_rounded,
      accentColor: AppColors.warning,
    ),
  ];

  void _next() {
    if (_current < _pages.length - 1) {
      _pageCtrl.nextPage(duration: const Duration(milliseconds: 400), curve: Curves.easeInOut);
    } else {
      _finish();
    }
  }

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('seen_intro', true);
    if (mounted) {
      setSeenIntro();
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final page = _pages[_current];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              // Top bar
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
                child: Row(
                  children: [
                    // Logo wordmark
                    Text(
                      "S'cooch",
                      style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.5,
                      ),
                    )
                        .animate()
                        .fadeIn(duration: 500.ms)
                        .shimmer(delay: 600.ms, duration: 1000.ms, color: AppColors.primary.withValues(alpha: 0.5)),
                    const Spacer(),
                    TextButton(
                      onPressed: _finish,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      ),
                      child: Text('Skip', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14)),
                    ),
                  ],
                ),
              ),

              // Page content
              Expanded(
                child: PageView.builder(
                  controller: _pageCtrl,
                  onPageChanged: (i) => setState(() => _current = i),
                  itemCount: _pages.length,
                  itemBuilder: (_, i) => _PageContent(page: _pages[i]),
                ),
              ),

              // Bottom controls
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                child: Column(
                  children: [
                    // Dots
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_pages.length, (i) {
                        final active = i == _current;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: active ? 24 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: active ? page.accentColor : AppColors.divider,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 28),

                    // CTA
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [page.accentColor, page.accentColor.withValues(alpha: 0.8)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: page.accentColor.withValues(alpha: 0.35),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: _next,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(double.infinity, 54),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            elevation: 0,
                            textStyle: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(_current == _pages.length - 1 ? 'Get started' : 'Continue'),
                              const SizedBox(width: 8),
                              const Icon(Icons.arrow_forward_rounded, size: 18),
                            ],
                          ),
                        ),
                      ),
                    )
                        .animate(onPlay: (c) => c.repeat(reverse: true))
                        .scaleXY(end: 1.02, duration: 1200.ms, curve: Curves.easeInOut),

                    if (_current == _pages.length - 1) ...[
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('Already have an account? ', style: Theme.of(context).textTheme.bodyMedium),
                          GestureDetector(
                            onTap: _finish,
                            child: Text(
                              'Log in',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: page.accentColor,
                              ),
                            ),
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
  }
}

class _IntroPage {
  final IconData icon;
  final Color iconBg;
  final IconData badge;
  final String title;
  final String subtitle;
  final String highlight;
  final IconData highlightIcon;
  final Color accentColor;

  const _IntroPage({
    required this.icon,
    required this.iconBg,
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.highlight,
    required this.highlightIcon,
    required this.accentColor,
  });
}

class _PageContent extends StatelessWidget {
  final _IntroPage page;
  const _PageContent({required this.page});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Illustration — layered icon stack
          Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: page.iconBg.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                ),
                Positioned.fill(
                  child: Center(
                    child: Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [page.iconBg, page.iconBg.withValues(alpha: 0.7)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: page.iconBg.withValues(alpha: 0.4),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Icon(page.icon, color: Colors.white, size: 40),
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 4,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: page.iconBg.withValues(alpha: 0.2), width: 2),
                      boxShadow: AppShadows.md,
                    ),
                    child: Icon(page.badge, color: page.iconBg, size: 18),
                  ),
                ),
              ],
            )
                .animate(key: ValueKey(page.icon))
                .scale(begin: const Offset(0.7, 0.7), end: const Offset(1, 1), duration: 500.ms, curve: Curves.elasticOut)
                .fadeIn(duration: 300.ms),
          ),

          const SizedBox(height: 44),

          Text(
            page.title,
            style: GoogleFonts.inter(
              fontSize: 36,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -1.2,
              height: 1.1,
            ),
          )
              .animate(key: ValueKey('t_${page.title}'))
              .fadeIn(delay: 100.ms, duration: 400.ms)
              .slideY(begin: 0.06, end: 0),

          const SizedBox(height: 16),

          Text(
            page.subtitle,
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w400,
              color: AppColors.textSecondary,
              height: 1.65,
            ),
          )
              .animate(key: ValueKey('s_${page.subtitle}'))
              .fadeIn(delay: 200.ms, duration: 400.ms)
              .slideY(begin: 0.06, end: 0),

          const SizedBox(height: 28),

          // Highlight pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: page.accentColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: page.accentColor.withValues(alpha: 0.2), width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: page.accentColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                  child: Icon(page.highlightIcon, color: page.accentColor, size: 16),
                ),
                const SizedBox(width: 10),
                Text(
                  page.highlight,
                  style: GoogleFonts.inter(
                    color: page.accentColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          )
              .animate(key: ValueKey('p_${page.highlight}'))
              .fadeIn(delay: 300.ms, duration: 400.ms)
              .slideY(begin: 0.08, end: 0),
        ],
      ),
    );
  }
}
