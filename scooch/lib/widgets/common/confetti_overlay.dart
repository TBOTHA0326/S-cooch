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
  final double x;
  final double speed;
  final double drift;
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
  final double progress;

  _ConfettiPainter(this.particles, this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    for (final p in particles) {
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
