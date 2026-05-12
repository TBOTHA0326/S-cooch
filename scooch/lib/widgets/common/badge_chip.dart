import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/badges.dart';
import '../../core/theme.dart';

class BadgeChip extends StatelessWidget {
  final AppBadge badge;
  final bool locked;
  final bool large;

  const BadgeChip({required this.badge, this.locked = false, this.large = false, super.key});

  void _showDetail(BuildContext context) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _BadgeDetailSheet(badge: badge, locked: locked),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = large ? 68.0 : 56.0;
    final emojiSize = large ? 26.0 : 22.0;
    final color = locked ? const Color(0xFFCBD5E1) : badge.color;

    return GestureDetector(
      onTap: () => _showDetail(context),
      child: Opacity(
        opacity: locked ? 0.45 : 1.0,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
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
              const SizedBox(height: 7),
              SizedBox(
                width: size,
                child: Text(
                  badge.name,
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: locked ? const Color(0xFF94A3B8) : color,
                    height: 1.3,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BadgeDetailSheet extends StatelessWidget {
  final AppBadge badge;
  final bool locked;

  const _BadgeDetailSheet({required this.badge, required this.locked});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.divider,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 28),
          Opacity(
            opacity: locked ? 0.45 : 1.0,
            child: Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: locked ? const Color(0xFFF1F5F9) : badge.color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
                border: Border.all(
                  color: locked ? const Color(0xFFE2E8F0) : badge.color.withValues(alpha: 0.35),
                  width: 2.5,
                ),
                boxShadow: locked
                    ? null
                    : [
                        BoxShadow(
                          color: badge.color.withValues(alpha: 0.3),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
              ),
              child: Center(
                child: Text(
                  locked ? '🔒' : badge.emoji,
                  style: const TextStyle(fontSize: 36),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            badge.name,
            style: GoogleFonts.inter(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: locked ? AppColors.textSecondary : badge.color,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              badge.description,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: locked
                  ? AppColors.surfaceVariant
                  : badge.color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: locked
                    ? AppColors.divider
                    : badge.color.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  locked ? Icons.lock_outline_rounded : Icons.check_circle_rounded,
                  size: 14,
                  color: locked ? AppColors.textTertiary : badge.color,
                ),
                const SizedBox(width: 6),
                Text(
                  locked ? 'Not yet earned' : 'Earned',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: locked ? AppColors.textTertiary : badge.color,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
