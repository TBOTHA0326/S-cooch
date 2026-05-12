import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';

class FeatureGuideScreen extends StatefulWidget {
  final String role;
  const FeatureGuideScreen({required this.role, super.key});

  @override
  State<FeatureGuideScreen> createState() => _FeatureGuideScreenState();
}

class _FeatureGuideScreenState extends State<FeatureGuideScreen> {
  late PageController _pageCtrl;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _pageCtrl = PageController();
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_page < _guides[widget.role]!.length - 1) {
      _pageCtrl.nextPage(duration: 300.ms, curve: Curves.easeInOut);
    } else {
      _finish();
    }
  }

  Future<void> _finish() async {
    final auth = context.read<AuthProvider>();
    await auth.completeOnboarding();
    if (!mounted) return;
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final guides = _guides[widget.role] ?? _guides['Passenger']!;
    final isLastPage = _page == guides.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageCtrl,
                onPageChanged: (i) => setState(() => _page = i),
                itemCount: guides.length,
                itemBuilder: (_, i) => _GuideCard(guide: guides[i]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      guides.length,
                      (i) => AnimatedContainer(
                        duration: 300.ms,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: _page == i ? 28 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _page == i ? AppColors.primary : AppColors.textSecondary.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _nextPage,
                      child: Text(isLastPage ? 'Get started' : 'Next'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: _finish,
                    child: const Text('Skip'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  final FeatureGuide guide;
  const _GuideCard({required this.guide});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: guide.color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(guide.emoji, style: const TextStyle(fontSize: 64)),
            ),
          )
              .animate()
              .scale(begin: const Offset(0.5, 0.5), end: const Offset(1, 1), duration: 400.ms, curve: Curves.elasticOut),
          const SizedBox(height: 32),
          Text(
            guide.title,
            style: Theme.of(context).textTheme.displaySmall,
            textAlign: TextAlign.center,
          )
              .animate()
              .fadeIn(delay: 200.ms)
              .slideY(begin: 0.1, end: 0, delay: 200.ms),
          const SizedBox(height: 12),
          Text(
            guide.description,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          )
              .animate()
              .fadeIn(delay: 300.ms)
              .slideY(begin: 0.1, end: 0, delay: 300.ms),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: guide.color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: guide.color.withValues(alpha: 0.2)),
            ),
            child: Text(
              guide.detail,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          )
              .animate()
              .fadeIn(delay: 400.ms)
              .slideY(begin: 0.1, end: 0, delay: 400.ms),
        ],
      ),
    );
  }
}

class FeatureGuide {
  final String emoji;
  final String title;
  final String description;
  final String detail;
  final Color color;

  FeatureGuide({
    required this.emoji,
    required this.title,
    required this.description,
    required this.detail,
    required this.color,
  });
}

final _guides = {
  'Driver': [
    FeatureGuide(
      emoji: '🗺️',
      title: 'Plan Your Trips',
      description: 'Create recurring routes and manage your driving schedule',
      detail: 'Set up daily, weekly, or custom routes. Manage departure times, costs, and passenger limits all in one place.',
      color: AppColors.primary,
    ),
    FeatureGuide(
      emoji: '💰',
      title: 'Fair Cost Splitting',
      description: 'Automatically calculate and split trip costs',
      detail: 'Record fuel, tolls, and parking costs. S\'cooch calculates the fair share per passenger. No awkward math!',
      color: AppColors.accent,
    ),
    FeatureGuide(
      emoji: '👥',
      title: 'Manage Your Passengers',
      description: 'Accept requests and build your lift club',
      detail: 'Review who wants to join, approve passengers, and communicate directly within the group.',
      color: AppColors.success,
    ),
    FeatureGuide(
      emoji: '📊',
      title: 'Track Your Savings',
      description: 'See fuel saved, money earned, and more',
      detail: 'Monitor your trip history, earnings, and environmental impact. Share your stats and earn badges!',
      color: AppColors.info,
    ),
  ],
  'Both': [
    FeatureGuide(
      emoji: '🚗',
      title: 'Drive or Ride — Your Choice',
      description: 'Switch between driver and passenger at any time',
      detail: 'Create trips when you\'re driving, or browse and request rides when you need a lift. Full flexibility, zero commitment.',
      color: AppColors.primary,
    ),
    FeatureGuide(
      emoji: '💰',
      title: 'Always Save Money',
      description: 'Whether you drive or ride, costs are split fairly',
      detail: 'As a driver, passengers contribute to your fuel. As a passenger, you only pay your share. Everyone wins.',
      color: AppColors.accent,
    ),
    FeatureGuide(
      emoji: '📍',
      title: 'Find Your Route',
      description: 'Browse groups and matches near your area',
      detail: 'The "Near me" tab shows lift clubs on your route. Post a lift request when you need a ride — drivers will reach out.',
      color: AppColors.success,
    ),
    FeatureGuide(
      emoji: '🌱',
      title: 'Every Ride Counts',
      description: 'Track your savings and environmental impact',
      detail: 'See fuel saved, CO₂ reduced, and money kept in your pocket. Share your stats and earn commuter badges!',
      color: AppColors.info,
    ),
  ],
  'Passenger': [
    FeatureGuide(
      emoji: '🔍',
      title: 'Find Your Matches',
      description: 'Discover drivers heading your way',
      detail: 'S\'cooch finds drivers with similar routes and schedules. See match percentages and join lift clubs instantly.',
      color: AppColors.primary,
    ),
    FeatureGuide(
      emoji: '💸',
      title: 'Save on Every Ride',
      description: 'Split costs fairly with other passengers',
      detail: 'See the cost breakdown before joining. Pay your fair share and track all your expenses in one place.',
      color: AppColors.accent,
    ),
    FeatureGuide(
      emoji: '💬',
      title: 'Stay Connected',
      description: 'Chat with your lift club',
      detail: 'Set your mood, message the driver and other passengers. Build a community while you commute.',
      color: AppColors.success,
    ),
    FeatureGuide(
      emoji: '🌱',
      title: 'Go Green',
      description: 'Track your environmental impact',
      detail: 'See exactly how much fuel and CO₂ you\'ve saved. Every ride counts toward a better planet!',
      color: AppColors.info,
    ),
  ],
};
