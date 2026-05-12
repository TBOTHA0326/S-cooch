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
              boxShadow: locked
                  ? null
                  : [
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
            SizedBox(
              width: 72,
              child: Text(
                badge.name,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: locked ? const Color(0xFF94A3B8) : color,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
