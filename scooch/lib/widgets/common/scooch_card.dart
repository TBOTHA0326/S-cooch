import 'package:flutter/material.dart';
import '../../core/theme.dart';

class ScoochCard extends StatefulWidget {
  final Widget child;
  final EdgeInsets? padding;
  final VoidCallback? onTap;
  final Color? color;
  final Border? border;
  final bool hasShadow;
  final double borderRadius;

  const ScoochCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.color,
    this.border,
    this.hasShadow = true,
    this.borderRadius = 20,
  });

  @override
  State<ScoochCard> createState() => _ScoochCardState();
}

class _ScoochCardState extends State<ScoochCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = widget.color ?? AppColors.surfaceCard;
    final radius = widget.borderRadius;

    return GestureDetector(
      onTapDown: widget.onTap != null ? (_) => setState(() => _pressed = true) : null,
      onTapUp: widget.onTap != null ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: widget.onTap != null ? () => setState(() => _pressed = false) : null,
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color: _pressed ? Color.alphaBlend(Colors.black.withValues(alpha: 0.025), effectiveColor) : effectiveColor,
            borderRadius: BorderRadius.circular(radius),
            border: widget.border ?? Border.all(color: AppColors.divider, width: 1),
            boxShadow: widget.hasShadow
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: _pressed ? 0.04 : 0.07),
                      blurRadius: _pressed ? 6 : 16,
                      offset: Offset(0, _pressed ? 2 : 6),
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: Padding(
              padding: widget.padding ?? const EdgeInsets.all(16),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// A dark/navy variant of ScoochCard for hero panels
class ScoochDarkCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final VoidCallback? onTap;

  const ScoochDarkCard({super.key, required this.child, this.padding, this.onTap});

  @override
  Widget build(BuildContext context) {
    return ScoochCard(
      color: AppColors.navy,
      border: Border.all(color: AppColors.navyLight.withValues(alpha: 0.4), width: 1),
      onTap: onTap,
      padding: padding,
      child: child,
    );
  }
}
