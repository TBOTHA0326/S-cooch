import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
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
      emoji: '🚗',
      title: 'Stop driving alone.',
      subtitle: 'S\'cooch connects you with people who travel the same route every day. Split the cost, share the ride.',
      highlight: 'Save up to 75% on fuel costs',
      highlightIcon: Icons.local_gas_station_outlined,
      bgColor: Color(0xFFE0FAF7),
      accentColor: AppColors.primary,
    ),
    _IntroPage(
      emoji: '📍',
      title: 'Your route.\nYour schedule.',
      subtitle: 'No maps needed. Tell us your area and destination — we match you with commuters who fit your exact route and time.',
      highlight: 'Route-based matching in seconds',
      highlightIcon: Icons.route_outlined,
      bgColor: Color(0xFFF0FDF4),
      accentColor: AppColors.success,
    ),
    _IntroPage(
      emoji: '🤝',
      title: 'Fair costs.\nZero awkward splits.',
      subtitle: 'Drivers record fuel and toll costs. The app splits it evenly, generates a receipt, and tracks who\'s paid.',
      highlight: 'Transparent cost sharing built in',
      highlightIcon: Icons.receipt_long_outlined,
      bgColor: Color(0xFFFFFBEB),
      accentColor: Color(0xFFD97706),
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
      // Update the cached flag so the router redirect doesn't send us back to /intro
      setSeenIntro();
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pages[_current].bgColor,
      body: SafeArea(
        child: Column(
          children: [
            // Skip
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.only(top: 12, right: 16),
                child: TextButton(
                  onPressed: _finish,
                  child: Text('Skip', style: TextStyle(color: _pages[_current].accentColor, fontWeight: FontWeight.w600)),
                ),
              ),
            ),

            // Pages
            Expanded(
              child: PageView.builder(
                controller: _pageCtrl,
                onPageChanged: (i) => setState(() => _current = i),
                itemCount: _pages.length,
                itemBuilder: (_, i) => _PageContent(page: _pages[i]),
              ),
            ),

            // Progress dots + button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
              child: Column(
                children: [
                  // Step dots
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_pages.length, (i) {
                      final active = i == _current;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: active ? 28 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: active ? _pages[_current].accentColor : _pages[_current].accentColor.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 32),

                  // CTA button
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _next,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _pages[_current].accentColor,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 52),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      child: Text(_current == _pages.length - 1 ? 'Get started' : 'Next'),
                    ),
                  ),

                  if (_current == _pages.length - 1) ...[
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Already have an account? ', style: Theme.of(context).textTheme.bodyMedium),
                        TextButton(
                          onPressed: _finish,
                          style: TextButton.styleFrom(foregroundColor: _pages[_current].accentColor),
                          child: const Text('Log in', style: TextStyle(fontWeight: FontWeight.w600)),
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
    );
  }
}

class _IntroPage {
  final String emoji;
  final String title;
  final String subtitle;
  final String highlight;
  final IconData highlightIcon;
  final Color bgColor;
  final Color accentColor;

  const _IntroPage({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.highlight,
    required this.highlightIcon,
    required this.bgColor,
    required this.accentColor,
  });
}

class _PageContent extends StatelessWidget {
  final _IntroPage page;
  const _PageContent({required this.page});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Big emoji in a circle
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: page.accentColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(page.emoji, style: const TextStyle(fontSize: 56)),
            ),
          )
              .animate(key: ValueKey(page.emoji))
              .scale(begin: const Offset(0.6, 0.6), end: const Offset(1, 1), duration: 500.ms, curve: Curves.elasticOut)
              .fadeIn(duration: 300.ms),

          const SizedBox(height: 40),

          Text(
            page.title,
            style: Theme.of(context).textTheme.displayLarge?.copyWith(
              height: 1.15,
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          )
              .animate(key: ValueKey('title_${page.title}'))
              .fadeIn(delay: 100.ms, duration: 400.ms)
              .slideY(begin: 0.08, end: 0),

          const SizedBox(height: 16),

          Text(
            page.subtitle,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppColors.textSecondary,
              height: 1.6,
            ),
            textAlign: TextAlign.center,
          )
              .animate(key: ValueKey('sub_${page.subtitle}'))
              .fadeIn(delay: 200.ms, duration: 400.ms)
              .slideY(begin: 0.08, end: 0),

          const SizedBox(height: 32),

          // Highlight pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              color: page.accentColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(40),
              border: Border.all(color: page.accentColor.withValues(alpha: 0.25)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(page.highlightIcon, color: page.accentColor, size: 18),
                const SizedBox(width: 10),
                Text(
                  page.highlight,
                  style: TextStyle(
                    color: page.accentColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          )
              .animate(key: ValueKey('pill_${page.highlight}'))
              .fadeIn(delay: 300.ms, duration: 400.ms)
              .slideY(begin: 0.1, end: 0),
        ],
      ),
    );
  }
}
