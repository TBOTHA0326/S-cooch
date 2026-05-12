import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/scooch_card.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  String? _selectedRole;
  bool _loading = false;

  Future<void> _selectRole(String role) async {
    setState(() { _selectedRole = role; _loading = true; });

    try {
      final auth = context.read<AuthProvider>();
      final updated = auth.profile!.copyWith(role: role);
      final success = await auth.saveProfile(updated);

      if (!mounted) return;
      if (success) {
        await Future.delayed(const Duration(milliseconds: 300));
        if (!mounted) return;
        context.go('/onboarding/guide/$role');
      } else {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(auth.error ?? 'Failed to save role'), backgroundColor: AppColors.error),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;

    if (profile == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [AppColors.gradientStart, AppColors.gradientEnd]),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4))],
                  ),
                  child: const Icon(Icons.directions_car_rounded, color: Colors.white, size: 28),
                ).animate().scale(begin: const Offset(0.7, 0.7), end: const Offset(1, 1), duration: 400.ms, curve: Curves.elasticOut),

                const SizedBox(height: 24),

                Text(
                  'What\'s your\nrole?',
                  style: GoogleFonts.inter(
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: -1.2,
                    height: 1.1,
                  ),
                ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.05, end: 0),

                const SizedBox(height: 10),

                Text(
                  'Choose how you\'d like to use S\'cooch. You can always change this later in your profile.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.5),
                ).animate().fadeIn(delay: 150.ms),

                const SizedBox(height: 36),

                // Driver card
                _RoleCard(
                  role: 'Driver',
                  icon: Icons.directions_car_rounded,
                  gradient: const [Color(0xFF0EA5E9), Color(0xFF0284C7)],
                  title: 'I\'m a driver',
                  description: 'I drive to work and want passengers to share my route and split fuel costs.',
                  tags: const ['Create trips', 'Accept passengers', 'Earn contributions'],
                  selected: _selectedRole == 'Driver',
                  loading: _loading && _selectedRole == 'Driver',
                  disabled: _loading,
                  onTap: () => _selectRole('Driver'),
                ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.06, end: 0),

                const SizedBox(height: 16),

                // Passenger card
                _RoleCard(
                  role: 'Passenger',
                  icon: Icons.airline_seat_recline_normal_rounded,
                  gradient: const [Color(0xFF84CC16), Color(0xFF65A30D)],
                  title: 'I\'m a passenger',
                  description: 'I\'m looking for a lift and want to find drivers on my daily route.',
                  tags: const ['Find matches', 'Request rides', 'Save on costs'],
                  selected: _selectedRole == 'Passenger',
                  loading: _loading && _selectedRole == 'Passenger',
                  disabled: _loading,
                  onTap: () => _selectRole('Passenger'),
                ).animate().fadeIn(delay: 280.ms).slideY(begin: 0.06, end: 0),

                const SizedBox(height: 16),

                // Both card
                _RoleCard(
                  role: 'Both',
                  icon: Icons.swap_horiz_rounded,
                  gradient: const [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
                  title: 'I do both',
                  description: 'Sometimes I drive, sometimes I need a lift. I want access to everything.',
                  tags: const ['Full access', 'Driver + Passenger', 'Most flexible'],
                  selected: _selectedRole == 'Both',
                  loading: _loading && _selectedRole == 'Both',
                  disabled: _loading,
                  onTap: () => _selectRole('Both'),
                ).animate().fadeIn(delay: 340.ms).slideY(begin: 0.06, end: 0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final String role;
  final IconData icon;
  final List<Color> gradient;
  final String title;
  final String description;
  final List<String> tags;
  final bool selected;
  final bool loading;
  final bool disabled;
  final VoidCallback onTap;

  const _RoleCard({
    required this.role,
    required this.icon,
    required this.gradient,
    required this.title,
    required this.description,
    required this.tags,
    required this.selected,
    required this.loading,
    required this.disabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ScoochCard(
      onTap: disabled ? null : onTap,
      color: selected ? gradient.first.withValues(alpha: 0.05) : AppColors.surface,
      border: Border.all(
        color: selected ? gradient.first : AppColors.divider,
        width: selected ? 2 : 1,
      ),
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          // Icon
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: gradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(18),
              boxShadow: selected
                  ? [BoxShadow(color: gradient.first.withValues(alpha: 0.4), blurRadius: 16, offset: const Offset(0, 6))]
                  : [BoxShadow(color: gradient.first.withValues(alpha: 0.2), blurRadius: 8, offset: const Offset(0, 3))],
            ),
            child: loading
                ? const Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5)))
                : Icon(icon, color: Colors.white, size: 28),
          ),

          const SizedBox(width: 16),

          // Text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                const SizedBox(height: 4),
                Text(description, style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.45)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: tags.map((t) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: selected ? gradient.first.withValues(alpha: 0.1) : AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: selected ? gradient.first.withValues(alpha: 0.25) : AppColors.divider),
                    ),
                    child: Text(t, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: selected ? gradient.first : AppColors.textSecondary)),
                  )).toList(),
                ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          // Check indicator
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? gradient.first : Colors.transparent,
              border: Border.all(color: selected ? gradient.first : AppColors.divider, width: 2),
            ),
            child: selected ? const Icon(Icons.check_rounded, color: Colors.white, size: 14) : null,
          ),
        ],
      ),
    );
  }
}
