import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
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
    setState(() {
      _selectedRole = role;
      _loading = true;
    });

    try {
      final auth = context.read<AuthProvider>();
      final profile = auth.profile!;

      final updated = profile.copyWith(role: role);
      final success = await auth.saveProfile(updated);

      if (!mounted) return;
      if (success) {
        await Future.delayed(const Duration(milliseconds: 500));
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

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 24),
              Text(
                'What\'s your role?',
                style: Theme.of(context).textTheme.displayMedium,
                textAlign: TextAlign.center,
              ).animate().fadeIn(duration: 400.ms),
              const SizedBox(height: 8),
              Text(
                'Choose how you\'d like to use S\'cooch. You can change this anytime in settings.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ).animate().fadeIn(delay: 100.ms),
              const SizedBox(height: 48),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: _loading ? null : () => _selectRole('Driver'),
                        child: ScoochCard(
                          color: _selectedRole == 'Driver'
                              ? AppColors.primary.withValues(alpha: 0.12)
                              : null,
                          border: Border.all(
                            color: _selectedRole == 'Driver' ? AppColors.primary : Colors.transparent,
                            width: 2,
                          ),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.directions_car, color: AppColors.primary, size: 56),
                              ),
                              const SizedBox(height: 20),
                              Text(
                                'Driver',
                                style: Theme.of(context).textTheme.headlineSmall,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Create routes and manage passengers',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                alignment: WrapAlignment.center,
                                children: [
                                  _PillTag(label: 'Plan trips'),
                                  _PillTag(label: 'Split costs'),
                                  _PillTag(label: 'Earn extra'),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ).animate().fadeIn(delay: 150.ms).slideY(begin: 0.1, end: 0),
                      const SizedBox(height: 20),
                      GestureDetector(
                        onTap: _loading ? null : () => _selectRole('Passenger'),
                        child: ScoochCard(
                          color: _selectedRole == 'Passenger'
                              ? AppColors.accent.withValues(alpha: 0.12)
                              : null,
                          border: Border.all(
                            color: _selectedRole == 'Passenger' ? AppColors.accent : Colors.transparent,
                            width: 2,
                          ),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: AppColors.accent.withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.person, color: AppColors.accent, size: 56),
                              ),
                              const SizedBox(height: 20),
                              Text(
                                'Passenger',
                                style: Theme.of(context).textTheme.headlineSmall,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Find rides and save on commute costs',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                alignment: WrapAlignment.center,
                                children: [
                                  _PillTag(label: 'Find matches'),
                                  _PillTag(label: 'Save fuel'),
                                  _PillTag(label: 'Social'),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1, end: 0),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PillTag extends StatelessWidget {
  final String label;
  const _PillTag({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.textSecondary.withValues(alpha: 0.2)),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textSecondary),
      ),
    );
  }
}
