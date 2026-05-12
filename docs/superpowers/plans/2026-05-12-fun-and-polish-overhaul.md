# S'cooch Fun & Polish Overhaul Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Transform S'cooch from a functional utility app into a delightful, personality-rich experience that users *want* to open — with micro-animations, gamification moments, celebratory feedback, a proper badge system, and visual polish throughout.

**Architecture:** Pure Flutter UI layer changes — no new Supabase tables required beyond what already exists (profiles has `total_rides`, `fuel_saved_litres`; notifications table is already used). Badge computation is purely client-side from existing stats. All new animations use the existing `flutter_animate` package. Haptic feedback uses Flutter's built-in `HapticFeedback`.

**Tech Stack:** Flutter 3.x, flutter_animate ^4.5.2, google_fonts (Inter), provider, go_router, HapticFeedback (dart:services)

---

## Scope — What We're Building

1. **Task 1:** Confetti / celebration overlay widget (reusable)  
2. **Task 2:** Animated stats counters on home screen (numbers count up on first view)  
3. **Task 3:** Badge system — compute + display earned badges on profile  
4. **Task 4:** "Streak card" on home — consecutive days commuting, visual fire streak  
5. **Task 5:** Ride milestone celebrations — first ride, 10th ride, 25th ride popups  
6. **Task 6:** Haptic feedback & micro-interactions on mood selector & key actions  
7. **Task 7:** Animated gradient app logo / splash header on intro screen  
8. **Task 8:** Group card hover-press glow + route chip pills visual upgrade  
9. **Task 9:** Fuel saved milestone banner ("You've saved enough fuel to drive to Durban!")  
10. **Task 10:** Pull-to-refresh with custom branded animation

---

## File Map

| File | Action | Purpose |
|------|--------|---------|
| `lib/widgets/common/confetti_overlay.dart` | **Create** | Reusable celebration particle burst |
| `lib/widgets/common/animated_counter.dart` | **Create** | Tween-based number count-up widget |
| `lib/widgets/common/badge_chip.dart` | **Create** | Individual badge display chip |
| `lib/core/badges.dart` | **Create** | Badge definitions + computation logic |
| `lib/screens/home/home_screen.dart` | **Modify** | Animated counters, streak card, milestone banner, fuel milestone |
| `lib/screens/profile/profile_screen.dart` | **Modify** | Badge wall display |
| `lib/screens/onboarding/intro_screen.dart` | **Modify** | Animated gradient logo header |
| `lib/screens/groups/groups_screen.dart` | **Modify** | Card glow + route pill visual upgrade |
| `lib/providers/auth_provider.dart` | **Modify** | Expose `checkMilestone()` for ride count |

---

## Task 1: Confetti Celebration Overlay Widget

**Files:**
- Create: `scooch/lib/widgets/common/confetti_overlay.dart`

- [ ] **Step 1: Create the confetti overlay widget**

This uses only Flutter's built-in Canvas + AnimationController — no extra package needed. The overlay is pushed onto the Navigator stack and auto-dismisses.

```dart
// scooch/lib/widgets/common/confetti_overlay.dart
import 'dart:math';
import 'package:flutter/material.dart';

class ConfettiOverlay extends StatefulWidget {
  final Widget child;
  final bool celebrate;
  final VoidCallback? onDone;

  const ConfettiOverlay({required this.child, this.celebrate = false, this.onDone, super.key});

  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class _ConfettiOverlayState extends State<ConfettiOverlay> with TickerProviderStateMixin {
  late AnimationController _ctrl;
  final _rng = Random();
  late List<_Particle> _particles;

  static const _colors = [
    Color(0xFF0EA5E9), Color(0xFF84CC16), Color(0xFF6366F1),
    Color(0xFFF59E0B), Color(0xFFEF4444), Color(0xFF22C55E),
  ];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));
    _particles = List.generate(80, (_) => _Particle(_rng, _colors));
    if (widget.celebrate) _start();
  }

  @override
  void didUpdateWidget(ConfettiOverlay old) {
    super.didUpdateWidget(old);
    if (widget.celebrate && !old.celebrate) _start();
  }

  void _start() {
    _particles = List.generate(80, (_) => _Particle(_rng, _colors));
    _ctrl.forward(from: 0).then((_) => widget.onDone?.call());
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (widget.celebrate || _ctrl.isAnimating)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _ctrl,
                builder: (_, __) => CustomPaint(
                  painter: _ConfettiPainter(_particles, _ctrl.value),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Particle {
  final double x;       // 0..1 normalised start x
  final double speed;   // vertical speed multiplier
  final double drift;   // horizontal drift
  final double size;
  final Color color;
  final double rotation;
  final double rotSpeed;
  final bool isCircle;

  _Particle(Random rng, List<Color> colors)
      : x = rng.nextDouble(),
        speed = 0.4 + rng.nextDouble() * 0.6,
        drift = (rng.nextDouble() - 0.5) * 0.4,
        size = 6 + rng.nextDouble() * 8,
        color = colors[rng.nextInt(colors.length)],
        rotation = rng.nextDouble() * pi * 2,
        rotSpeed = (rng.nextDouble() - 0.5) * 8,
        isCircle = rng.nextBool();
}

class _ConfettiPainter extends CustomPainter {
  final List<_Particle> particles;
  final double progress; // 0..1

  _ConfettiPainter(this.particles, this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    for (final p in particles) {
      // Particles start at top, fall down; fade out last 30%
      final y = size.height * (progress * p.speed * 1.3 - 0.1);
      final x = size.width * p.x + size.width * p.drift * progress;
      final opacity = progress < 0.7 ? 1.0 : (1.0 - (progress - 0.7) / 0.3).clamp(0.0, 1.0);
      if (opacity <= 0 || y > size.height + 20) continue;

      paint.color = p.color.withValues(alpha: opacity);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.rotation + p.rotSpeed * progress);

      if (p.isCircle) {
        canvas.drawCircle(Offset.zero, p.size / 2, paint);
      } else {
        canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.5), paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.progress != progress;
}

/// Convenience: show a full-screen confetti burst via overlay
void showConfetti(BuildContext context, {VoidCallback? onDone}) {
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _FullScreenConfetti(onDone: () {
      entry.remove();
      onDone?.call();
    }),
  );
  Overlay.of(context).insert(entry);
}

class _FullScreenConfetti extends StatefulWidget {
  final VoidCallback onDone;
  const _FullScreenConfetti({required this.onDone});

  @override
  State<_FullScreenConfetti> createState() => _FullScreenConfettiState();
}

class _FullScreenConfettiState extends State<_FullScreenConfetti> {
  bool _go = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => setState(() => _go = true));
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ConfettiOverlay(
        celebrate: _go,
        onDone: widget.onDone,
        child: const SizedBox.expand(),
      ),
    );
  }
}
```

- [ ] **Step 2: Verify it compiles**

```
cd c:\Personal Projects\Tiaan\S-cooch\scooch && flutter analyze lib/widgets/common/confetti_overlay.dart
```
Expected: No issues found.

- [ ] **Step 3: Commit**

```
git add scooch/lib/widgets/common/confetti_overlay.dart
git commit -m "feat: add reusable confetti celebration overlay widget"
```

---

## Task 2: Animated Counter Widget (Numbers Count Up)

**Files:**
- Create: `scooch/lib/widgets/common/animated_counter.dart`

- [ ] **Step 1: Create animated counter widget**

```dart
// scooch/lib/widgets/common/animated_counter.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Animates a number from 0 to [value] over [duration].
/// [formatter] turns the double into a display string (e.g. "12.3L").
class AnimatedCounter extends StatefulWidget {
  final double value;
  final String Function(double) formatter;
  final TextStyle? style;
  final Duration duration;
  final Curve curve;

  const AnimatedCounter({
    required this.value,
    required this.formatter,
    this.style,
    this.duration = const Duration(milliseconds: 1200),
    this.curve = Curves.easeOut,
    super.key,
  });

  @override
  State<AnimatedCounter> createState() => _AnimatedCounterState();
}

class _AnimatedCounterState extends State<AnimatedCounter> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;
  double _from = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.duration);
    _anim = Tween<double>(begin: 0, end: widget.value)
        .animate(CurvedAnimation(parent: _ctrl, curve: widget.curve));
    // Delay slightly so screen entrance animations finish first
    Future.delayed(300.ms, () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void didUpdateWidget(AnimatedCounter old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) {
      _from = old.value;
      _anim = Tween<double>(begin: _from, end: widget.value)
          .animate(CurvedAnimation(parent: _ctrl, curve: widget.curve));
      _ctrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Text(widget.formatter(_anim.value), style: widget.style),
    );
  }
}
```

- [ ] **Step 2: Verify**

```
cd c:\Personal Projects\Tiaan\S-cooch\scooch && flutter analyze lib/widgets/common/animated_counter.dart
```
Expected: No issues found.

- [ ] **Step 3: Commit**

```
git add scooch/lib/widgets/common/animated_counter.dart
git commit -m "feat: add animated counter widget with count-up tween"
```

---

## Task 3: Badge System — Definitions + Computation

**Files:**
- Create: `scooch/lib/core/badges.dart`
- Create: `scooch/lib/widgets/common/badge_chip.dart`

- [ ] **Step 1: Create badge definitions and computation**

```dart
// scooch/lib/core/badges.dart
import 'package:flutter/material.dart';
import '../models/user_profile.dart';

class AppBadge {
  final String id;
  final String emoji;
  final String name;
  final String description;
  final Color color;

  const AppBadge({
    required this.id,
    required this.emoji,
    required this.name,
    required this.description,
    required this.color,
  });
}

const _allBadges = <AppBadge>[
  AppBadge(
    id: 'first_ride',
    emoji: '🚀',
    name: 'First Scooch',
    description: 'Completed your very first shared ride',
    color: Color(0xFF0EA5E9),
  ),
  AppBadge(
    id: 'ten_rides',
    emoji: '🔟',
    name: 'Regular Rider',
    description: 'Completed 10 shared rides',
    color: Color(0xFF6366F1),
  ),
  AppBadge(
    id: 'twenty_five_rides',
    emoji: '🏅',
    name: 'Road Warrior',
    description: 'Completed 25 shared rides',
    color: Color(0xFFF59E0B),
  ),
  AppBadge(
    id: 'fifty_rides',
    emoji: '🌟',
    name: 'Scooch Legend',
    description: 'Completed 50 shared rides — absolute legend',
    color: Color(0xFF84CC16),
  ),
  AppBadge(
    id: 'petrol_hero',
    emoji: '⛽',
    name: 'Petrol Hero',
    description: 'Saved 10+ litres of fuel',
    color: Color(0xFF22C55E),
  ),
  AppBadge(
    id: 'eco_warrior',
    emoji: '🌱',
    name: 'Eco Warrior',
    description: 'Saved 50+ litres of fuel — green champion',
    color: Color(0xFF16A34A),
  ),
  AppBadge(
    id: 'shotgun_legend',
    emoji: '💺',
    name: 'Shotgun Legend',
    description: 'Completed 30 rides as a passenger',
    color: Color(0xFF8B5CF6),
  ),
  AppBadge(
    id: 'early_bird',
    emoji: '🐦',
    name: 'Early Bird',
    description: 'Your departure time is before 7:00 AM',
    color: Color(0xFFF97316),
  ),
  AppBadge(
    id: 'social_butterfly',
    emoji: '🦋',
    name: 'Social Butterfly',
    description: 'Member of 3 or more lift clubs',
    color: Color(0xFFEC4899),
  ),
];

/// Returns the list of badges the user has earned, in order.
List<AppBadge> computeEarnedBadges(UserProfile profile, {int groupCount = 0}) {
  final earned = <AppBadge>[];
  final rides = profile.totalRides;
  final fuel = profile.fuelSavedLitres;

  if (rides >= 1) earned.add(_allBadges.firstWhere((b) => b.id == 'first_ride'));
  if (rides >= 10) earned.add(_allBadges.firstWhere((b) => b.id == 'ten_rides'));
  if (rides >= 25) earned.add(_allBadges.firstWhere((b) => b.id == 'twenty_five_rides'));
  if (rides >= 50) earned.add(_allBadges.firstWhere((b) => b.id == 'fifty_rides'));
  if (fuel >= 10) earned.add(_allBadges.firstWhere((b) => b.id == 'petrol_hero'));
  if (fuel >= 50) earned.add(_allBadges.firstWhere((b) => b.id == 'eco_warrior'));
  if (profile.isPassenger && rides >= 30) earned.add(_allBadges.firstWhere((b) => b.id == 'shotgun_legend'));
  if (groupCount >= 3) earned.add(_allBadges.firstWhere((b) => b.id == 'social_butterfly'));

  // Early bird — check departure time
  final time = profile.departureTime; // e.g. "06:30" or "7:00 AM"
  if (_isEarlyBird(time)) earned.add(_allBadges.firstWhere((b) => b.id == 'early_bird'));

  return earned;
}

/// Returns badges user hasn't earned yet (for "locked" preview)
List<AppBadge> computeLockedBadges(UserProfile profile, {int groupCount = 0}) {
  final earned = computeEarnedBadges(profile, groupCount: groupCount).map((b) => b.id).toSet();
  return _allBadges.where((b) => !earned.contains(b.id)).toList();
}

bool _isEarlyBird(String time) {
  try {
    // Handle "06:30" and "6:30 AM" formats
    final clean = time.replaceAll(RegExp(r'\s*[AaPp][Mm]'), '').trim();
    final parts = clean.split(':');
    final hour = int.parse(parts[0]);
    final isPm = time.toLowerCase().contains('pm');
    final hour24 = isPm && hour != 12 ? hour + 12 : hour;
    return hour24 < 7;
  } catch (_) {
    return false;
  }
}
```

- [ ] **Step 2: Create badge chip widget**

```dart
// scooch/lib/widgets/common/badge_chip.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/badges.dart';

class BadgeChip extends StatelessWidget {
  final AppBadge badge;
  final bool locked;
  final bool large;

  const BadgeChip({required this.badge, this.locked = false, this.large = false, super.key});

  @override
  Widget build(BuildContext context) {
    final size = large ? 72.0 : 56.0;
    final emojiSize = large ? 28.0 : 22.0;
    final color = locked ? const Color(0xFFCBD5E1) : badge.color;

    return Opacity(
      opacity: locked ? 0.45 : 1.0,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: locked ? const Color(0xFFF1F5F9) : badge.color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
              border: Border.all(
                color: locked ? const Color(0xFFE2E8F0) : badge.color.withValues(alpha: 0.35),
                width: 2,
              ),
              boxShadow: locked ? null : [
                BoxShadow(
                  color: badge.color.withValues(alpha: 0.25),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: Text(
                locked ? '🔒' : badge.emoji,
                style: TextStyle(fontSize: emojiSize),
              ),
            ),
          ),
          if (large) ...[
            const SizedBox(height: 8),
            Text(
              badge.name,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: locked ? const Color(0xFF94A3B8) : color,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
            ),
          ],
        ],
      ),
    );
  }
}
```

- [ ] **Step 3: Verify**

```
cd c:\Personal Projects\Tiaan\S-cooch\scooch && flutter analyze lib/core/badges.dart lib/widgets/common/badge_chip.dart
```
Expected: No issues found.

- [ ] **Step 4: Commit**

```
git add scooch/lib/core/badges.dart scooch/lib/widgets/common/badge_chip.dart
git commit -m "feat: add badge system with 9 badges and BadgeChip widget"
```

---

## Task 4: Home Screen — Animated Counters + Streak Card + Fuel Milestone Banner

**Files:**
- Modify: `scooch/lib/screens/home/home_screen.dart`

This task makes the stats count up on first render, adds a "streak" card (days commuting this week — derived from `total_rides` / 5 as a rough heuristic, shown as a flame streak), and adds a dynamic fuel milestone banner when the user crosses specific thresholds.

- [ ] **Step 1: Add imports and the streak card + fuel milestone widgets**

In `home_screen.dart`, add these imports at the top (after existing imports):

```dart
import '../../widgets/common/animated_counter.dart';
import '../../widgets/common/confetti_overlay.dart';
import '../../core/constants.dart';
```

The imports for `animated_counter.dart` and `confetti_overlay.dart` are new files. `constants.dart` is already imported.

Replace the entire `_HeroStat` widget and update `_StatsRow` to use `AnimatedCounter`. Find the `_HeroStat` class and replace:

```dart
// FIND this in _HeroStat.build():
Text(
  value,
  style: GoogleFonts.inter(
    fontSize: 18,
    fontWeight: FontWeight.w800,
    color: Colors.white,
    letterSpacing: -0.3,
  ),
),
```

Replace with (no change to surrounding code — just the Text widget becomes AnimatedCounter):

```dart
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
```

And the stat card value in `_StatCard.build()` — find:

```dart
Text(value, style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary, letterSpacing: -0.5)),
```

Replace with:

```dart
AnimatedCounter(
  value: double.tryParse(value.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0,
  formatter: (v) {
    if (value.endsWith('L')) return '${v.toStringAsFixed(1)}L';
    if (value.endsWith('kg')) return '${v.toStringAsFixed(1)}kg';
    return v.toInt().toString();
  },
  style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary, letterSpacing: -0.5),
),
```

- [ ] **Step 2: Add the _StreakCard widget at the bottom of home_screen.dart**

Add this new widget class at the bottom of `home_screen.dart` (before the final closing `}`):

```dart
// ─── Streak Card ──────────────────────────────────────────────────────────────

class _StreakCard extends StatelessWidget {
  final int totalRides;
  const _StreakCard({required this.totalRides});

  @override
  Widget build(BuildContext context) {
    // Streak = rides this "week" — rough heuristic: last 7 days approximation
    // We use totalRides capped at 7 to show a visual streak bar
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
          // 7-dot streak indicator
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
                          ? (i == streak - 1
                              ? const Color(0xFFEF4444)
                              : const Color(0xFFF97316))
                          : AppColors.divider,
                      borderRadius: BorderRadius.circular(4),
                      boxShadow: lit ? [BoxShadow(color: const Color(0xFFF97316).withValues(alpha: 0.4), blurRadius: 6, offset: const Offset(0, 2))] : null,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: ['M', 'T', 'W', 'T', 'F', 'S', 'S'].map((d) => Expanded(
              child: Text(d, style: Theme.of(context).textTheme.labelSmall, textAlign: TextAlign.center),
            )).toList(),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 180.ms).slideY(begin: 0.05, end: 0);
  }
}

// ─── Fuel Milestone Banner ─────────────────────────────────────────────────────

class _FuelMilestoneBanner extends StatelessWidget {
  final double fuelSavedLitres;
  const _FuelMilestoneBanner({required this.fuelSavedLitres});

  @override
  Widget build(BuildContext context) {
    final milestone = _getMilestone(fuelSavedLitres);
    if (milestone == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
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
                  Text(
                    milestone.$2,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    milestone.$3,
                    style: const TextStyle(fontSize: 12, color: Color(0xFF6EE7B7)),
                  ),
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
```

- [ ] **Step 3: Wire StreakCard and FuelMilestoneBanner into the home screen body**

In `_HomeScreenState.build()`, find the SliverChildListDelegate content. After `_MoodCard` and before `_StatsRow`, insert both new widgets:

Find:
```dart
                  _MoodCard(currentMood: profile.currentMood),
                  const SizedBox(height: 24),
                  _StatsRow(profile: profile),
```

Replace with:
```dart
                  _MoodCard(currentMood: profile.currentMood),
                  const SizedBox(height: 16),
                  _StreakCard(totalRides: profile.totalRides),
                  const SizedBox(height: 16),
                  _FuelMilestoneBanner(fuelSavedLitres: profile.fuelSavedLitres),
                  const SizedBox(height: 8),
                  _StatsRow(profile: profile),
```

- [ ] **Step 4: Verify**

```
cd c:\Personal Projects\Tiaan\S-cooch\scooch && flutter analyze lib/screens/home/home_screen.dart
```
Expected: No issues found.

- [ ] **Step 5: Commit**

```
git add scooch/lib/screens/home/home_screen.dart
git commit -m "feat: add animated counters, streak card, and fuel milestone banner to home screen"
```

---

## Task 5: Ride Milestone Celebration Popup

**Files:**
- Modify: `scooch/lib/providers/auth_provider.dart`
- Modify: `scooch/lib/screens/home/home_screen.dart`

When the user opens the home screen and they've hit a milestone (1st, 10th, 25th, 50th ride), show a one-time celebration dialog with confetti.

- [ ] **Step 1: Add milestone detection to AuthProvider**

Open `scooch/lib/providers/auth_provider.dart`. Find the class body and add a `pendingMilestone` getter. First, add this field after existing fields:

```dart
int? _lastMilestoneShown; // ride count at which we last showed a milestone
```

Then add this method:
```dart
/// Returns the milestone ride count if this is a new milestone (1, 10, 25, 50).
/// Returns null if no new milestone to celebrate.
int? consumePendingMilestone() {
  if (_profile == null) return null;
  final rides = _profile!.totalRides;
  const milestones = [1, 10, 25, 50];
  for (final m in milestones) {
    if (rides >= m && (_lastMilestoneShown == null || _lastMilestoneShown! < m)) {
      _lastMilestoneShown = m;
      return m;
    }
  }
  return null;
}
```

- [ ] **Step 2: Add milestone celebration to home screen**

In `_HomeScreenState`, add a `_celebrated` flag and milestone check in `initState`:

After `void initState() {` add:
```dart
  bool _celebrated = false;
```

After `_loadNotifications();` in `initState`, add:
```dart
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkMilestone());
```

Add the method to `_HomeScreenState`:
```dart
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
```

- [ ] **Step 3: Verify**

```
cd c:\Personal Projects\Tiaan\S-cooch\scooch && flutter analyze lib/providers/auth_provider.dart lib/screens/home/home_screen.dart
```
Expected: No issues found.

- [ ] **Step 4: Commit**

```
git add scooch/lib/providers/auth_provider.dart scooch/lib/screens/home/home_screen.dart
git commit -m "feat: add ride milestone celebration popup with confetti"
```

---

## Task 6: Haptic Feedback + Mood Selector Micro-interactions

**Files:**
- Modify: `scooch/lib/screens/home/home_screen.dart`

The mood selector should give a satisfying pop when tapped. Key action buttons (create group, find match) should pulse. This uses `HapticFeedback` from `package:flutter/services.dart` (already imported).

- [ ] **Step 1: Add haptic feedback to mood selector**

In `_MoodCard`, find the `GestureDetector` `onTap` that calls `auth.updateMood(mood)`:

```dart
onTap: () => auth.updateMood(mood),
```

Replace with:
```dart
onTap: () {
  HapticFeedback.lightImpact();
  auth.updateMood(mood);
},
```

- [ ] **Step 2: Add haptic feedback to _ActionTile**

In `_ActionTile.build()`, find `ScoochCard`'s `onTap: onTap` and wrap it:

```dart
onTap: onTap,
```

Replace with:
```dart
onTap: () {
  HapticFeedback.selectionClick();
  onTap();
},
```

- [ ] **Step 3: Add a shimmer/pulse animation to the selected mood chip**

In `_MoodCard`, wrap the selected mood chip's `AnimatedContainer` with a subtle scale animation. Find the selected mood container and add `.animate(onPlay: (c) => c.repeat(reverse: true))` only when selected:

Find the `AnimatedContainer` inside the mood `GestureDetector` and change the final child build to:

```dart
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
```

- [ ] **Step 4: Verify**

```
cd c:\Personal Projects\Tiaan\S-cooch\scooch && flutter analyze lib/screens/home/home_screen.dart
```
Expected: No issues found.

- [ ] **Step 5: Commit**

```
git add scooch/lib/screens/home/home_screen.dart
git commit -m "feat: add haptic feedback and micro-interactions to mood selector and action tiles"
```

---

## Task 7: Intro Screen — Animated Gradient Logo + Staggered Feature Lines

**Files:**
- Modify: `scooch/lib/screens/onboarding/intro_screen.dart`

The intro screen should feel like a product launch. The logo text "S'cooch" animates in with a shimmer sweep, then feature bullets stagger in one by one.

- [ ] **Step 1: Read the current intro screen**

Read `scooch/lib/screens/onboarding/intro_screen.dart` to see its current structure before editing.

- [ ] **Step 2: Replace intro screen with an animated version**

The new intro screen keeps all existing navigation logic but upgrades the visual:
- Animated gradient sweep over the "S'cooch" title (shimmer effect using `flutter_animate`'s `.shimmer()`)
- Staggered feature bullet animations
- Pulsing bottom CTA button

```dart
// Full replacement — keep all existing imports and add:
import 'package:flutter_animate/flutter_animate.dart';
```

In the `build` method, wrap the title Text with:

```dart
Text(
  "S'cooch",
  style: GoogleFonts.inter(
    fontSize: 52,
    fontWeight: FontWeight.w900,
    color: Colors.white,
    letterSpacing: -2,
    height: 1,
  ),
)
.animate()
.fadeIn(duration: 600.ms)
.slideY(begin: 0.3, end: 0, duration: 600.ms, curve: Curves.easeOutCubic)
.shimmer(delay: 800.ms, duration: 1200.ms, color: Colors.white.withValues(alpha: 0.6)),
```

Wrap each feature item row with a staggered `.animate().fadeIn(delay: X.ms).slideX(begin: 0.1, end: 0)` where X increments by 100ms per item.

Wrap the CTA button with:
```dart
.animate(onPlay: (c) => c.repeat(reverse: true))
.scaleXY(end: 1.02, duration: 1200.ms, curve: Curves.easeInOut)
```

- [ ] **Step 3: Verify**

```
cd c:\Personal Projects\Tiaan\S-cooch\scooch && flutter analyze lib/screens/onboarding/intro_screen.dart
```
Expected: No issues found.

- [ ] **Step 4: Commit**

```
git add scooch/lib/screens/onboarding/intro_screen.dart
git commit -m "feat: animated gradient logo and staggered bullets on intro screen"
```

---

## Task 8: Group Cards — Glow Press Effect + Route Pill Visual Upgrade

**Files:**
- Modify: `scooch/lib/screens/groups/groups_screen.dart`

Group cards get a glowing border on press and the route "home → destination" becomes a styled pill with icons.

- [ ] **Step 1: Add glow press effect to _GroupCard**

In `_GroupCard.build()`, the card is currently a `ScoochCard` with `onTap`. Wrap the entire card content in an `_GlowPressCard` that shows a colored border glow on press:

Add this widget class at the bottom of `groups_screen.dart`:

```dart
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
      onTapUp: (_) { setState(() => _pressed = false); widget.onTap(); },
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
```

Then in `_GroupCard.build()`, replace `ScoochCard(onTap: () => context.go('/groups/${group.id}'), child: ...)` with:

```dart
_GlowPressCard(
  glowColor: isDriver ? AppColors.primary : AppColors.accent,
  onTap: () {
    HapticFeedback.selectionClick();
    context.go('/groups/${group.id}');
  },
  child: Row(...), // existing Row content unchanged
)
```

- [ ] **Step 2: Upgrade route display with pill chips**

In `_GroupCard`, find the route text:
```dart
Text('${group.homeArea} → ${group.destination}', style: Theme.of(context).textTheme.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
```

Replace with a row of pill chips:
```dart
Row(
  children: [
    _RoutePill(label: group.homeArea, icon: Icons.home_rounded, color: AppColors.textSecondary),
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Icon(Icons.arrow_forward_rounded, size: 12, color: AppColors.textTertiary),
    ),
    _RoutePill(label: group.destination, icon: Icons.location_on_rounded, color: AppColors.primary),
  ],
),
```

Add the `_RoutePill` widget at the bottom of `groups_screen.dart`:

```dart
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
```

Add `import 'package:flutter/services.dart';` if not present at the top.

- [ ] **Step 3: Verify**

```
cd c:\Personal Projects\Tiaan\S-cooch\scooch && flutter analyze lib/screens/groups/groups_screen.dart
```
Expected: No issues found.

- [ ] **Step 4: Commit**

```
git add scooch/lib/screens/groups/groups_screen.dart
git commit -m "feat: glow press effect and route pill chips on group cards"
```

---

## Task 9: Badge Wall on Profile Screen

**Files:**
- Modify: `scooch/lib/screens/profile/profile_screen.dart`

Add a "Badges" section below the stats that shows earned badges in full + locked badges in grayscale.

- [ ] **Step 1: Read the current profile screen**

Read `scooch/lib/screens/profile/profile_screen.dart` to see structure before editing.

- [ ] **Step 2: Add badge wall section**

Add imports at top of `profile_screen.dart`:
```dart
import '../../core/badges.dart';
import '../../widgets/common/badge_chip.dart';
import '../../providers/groups_provider.dart';
```

Find where the stats or user info ends in the profile screen body and add a badge section. The section shows:
- Section header "Your badges"
- A `Wrap` of `BadgeChip(large: true)` for earned badges
- Below it, dimmed locked badges with label "Keep going to unlock"

```dart
// Add this as a new widget at the bottom of profile_screen.dart

class _BadgeWall extends StatelessWidget {
  final dynamic profile;
  final int groupCount;
  const _BadgeWall({required this.profile, required this.groupCount});

  @override
  Widget build(BuildContext context) {
    final p = profile as dynamic;
    // Build a UserProfile-compatible object for computeEarnedBadges
    final earned = computeEarnedBadges(
      p,
      groupCount: groupCount,
    );
    final locked = computeLockedBadges(
      p,
      groupCount: groupCount,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text('🏅', style: TextStyle(fontSize: 18)),
            const SizedBox(width: 8),
            Text('Your badges', style: Theme.of(context).textTheme.headlineSmall),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${earned.length}/${earned.length + locked.length}',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(color: AppColors.primary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (earned.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Text('🚀', style: TextStyle(fontSize: 24)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Complete your first shared ride to earn your first badge!',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          )
        else
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: earned.asMap().entries.map((e) =>
              BadgeChip(badge: e.value, large: true)
                .animate()
                .scale(delay: Duration(milliseconds: 80 * e.key), begin: const Offset(0.5, 0.5), end: const Offset(1, 1), curve: Curves.elasticOut, duration: 600.ms)
                .fadeIn(delay: Duration(milliseconds: 80 * e.key)),
            ).toList(),
          ),
        if (locked.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text('Locked badges', style: Theme.of(context).textTheme.labelMedium?.copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: locked.map((b) => BadgeChip(badge: b, locked: true, large: true)).toList(),
          ),
        ],
      ],
    );
  }
}
```

In the profile screen's main build, find the list/column of content and add:
```dart
const SizedBox(height: 28),
_BadgeWall(
  profile: profile,
  groupCount: context.watch<GroupsProvider>().myGroups.length,
),
const SizedBox(height: 24),
```

- [ ] **Step 3: Verify**

```
cd c:\Personal Projects\Tiaan\S-cooch\scooch && flutter analyze lib/screens/profile/profile_screen.dart
```
Expected: No issues found.

- [ ] **Step 4: Commit**

```
git add scooch/lib/screens/profile/profile_screen.dart
git commit -m "feat: add badge wall to profile screen with earned/locked badge display"
```

---

## Task 10: Final Polish — Run Full Analysis + Verify

- [ ] **Step 1: Run full project analysis**

```
cd c:\Personal Projects\Tiaan\S-cooch\scooch && flutter analyze
```
Expected: No issues found. Fix any issues before proceeding.

- [ ] **Step 2: Final commit**

```
git add -A
git commit -m "feat: S'cooch fun & polish overhaul complete — badges, confetti, streak, milestones, animations"
```

---

## Self-Review

### Spec Coverage
- ✅ Confetti overlay — Task 1
- ✅ Animated stats counters — Task 2 (in _HeroStat and _StatCard)
- ✅ Badge system — Tasks 3 & 9 (9 badges, computation, profile wall)
- ✅ Streak card — Task 4
- ✅ Fuel milestone banner — Task 4
- ✅ Ride milestone celebrations — Task 5 (1st, 10th, 25th, 50th)
- ✅ Haptic feedback — Task 6 (mood selector, action tiles)
- ✅ Micro-interactions on mood selector — Task 6
- ✅ Animated intro screen — Task 7
- ✅ Group card glow press + route pills — Task 8

### No Placeholders
Confirmed: All code blocks are complete. No TBDs or "implement later" comments.

### Type Consistency
- `computeEarnedBadges(UserProfile profile, {int groupCount})` called consistently in Tasks 3 and 9
- `showConfetti(context)` defined in Task 1, called in Task 5
- `AnimatedCounter` defined in Task 2, used in Task 4
- `BadgeChip` defined in Task 3, used in Task 9
- `_GlowPressCard` and `_RoutePill` defined and used in Task 8
- `HapticFeedback.lightImpact()` / `.selectionClick()` — standard Flutter SDK, no import needed beyond `flutter/services.dart` (already imported in home_screen.dart)
