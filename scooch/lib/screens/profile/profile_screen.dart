import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../core/badges.dart';
import '../../providers/auth_provider.dart';
import '../../providers/groups_provider.dart';
import '../../services/supabase_service.dart';
import '../../services/biometric_service.dart';
import '../../widgets/common/scooch_card.dart';
import '../../widgets/common/avatar_widget.dart';
import '../../widgets/common/role_badge.dart';
import '../../widgets/common/badge_chip.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;

    if (profile == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final co2Saved = profile.fuelSavedLitres * AppConstants.co2GramsPerLitre / 1000;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My profile'),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/home')),
        actions: [
          IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => context.go('/profile/edit')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // Profile header
          ScoochCard(
            child: Column(
              children: [
                AvatarWidget(avatarUrl: profile.avatarUrl, displayName: profile.displayName, size: 72),
                const SizedBox(height: 12),
                Text(profile.displayName, style: Theme.of(context).textTheme.titleLarge),
                if (profile.nickname.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(profile.nickname, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w500, fontSize: 14)),
                ],
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    RoleBadge(role: profile.role),
                    if (profile.isDriver && profile.vehicleMake != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: AppColors.textSecondary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                        child: Text(
                          '${profile.vehicleMake} ${profile.vehicleModel ?? ''}'.trim(),
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textSecondary),
                        ),
                      ),
                    ],
                  ],
                ),
                if (profile.currentMood != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20)),
                    child: Text(profile.currentMood!, style: const TextStyle(fontSize: 13)),
                  ),
                ],
              ],
            ),
          ).animate().fadeIn(duration: 400.ms),

          const SizedBox(height: 16),

          // Trust & community panel
          _TrustPanel(profile: profile).animate().fadeIn(delay: 80.ms),

          const SizedBox(height: 20),

          // Stats
          Row(
            children: [
              Expanded(child: _StatTile(label: 'Total rides', value: '${profile.totalRides}', icon: Icons.directions_car_outlined, color: AppColors.primary)),
              const SizedBox(width: 12),
              Expanded(child: _StatTile(label: 'Fuel saved', value: '${profile.fuelSavedLitres.toStringAsFixed(1)}L', icon: Icons.local_gas_station_outlined, color: AppColors.accent)),
              const SizedBox(width: 12),
              Expanded(child: _StatTile(label: 'CO₂ saved', value: '${co2Saved.toStringAsFixed(1)}kg', icon: Icons.eco_outlined, color: AppColors.success)),
            ],
          ).animate().fadeIn(delay: 100.ms),

          const SizedBox(height: 20),

          // Route info
          ScoochCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('My route', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 16),
                _InfoRow(icon: Icons.home_outlined, label: 'From', value: profile.homeArea),
                const SizedBox(height: 8),
                _InfoRow(icon: Icons.place_outlined, label: 'To', value: profile.destination),
                const SizedBox(height: 8),
                _InfoRow(icon: Icons.wb_sunny_outlined, label: 'Departs', value: profile.departureTime),
                const SizedBox(height: 8),
                _InfoRow(icon: Icons.nights_stay_outlined, label: 'Returns', value: profile.returnTime),
              ],
            ),
          ).animate().fadeIn(delay: 150.ms),

          const SizedBox(height: 20),

          // Badge wall
          _BadgeWall(
            profile: profile,
            groupCount: context.watch<GroupsProvider>().myGroups.length,
          ).animate().fadeIn(delay: 200.ms),

          const SizedBox(height: 20),

          if (profile.isDriver)
            ScoochCard(
              onTap: () => context.go('/driver/earnings'),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.trending_up, color: AppColors.accent),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Driver Earnings', style: Theme.of(context).textTheme.titleSmall),
                        const SizedBox(height: 2),
                        Text('View trip revenue & analytics', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios, color: AppColors.textSecondary, size: 16),
                ],
              ),
            ).animate().fadeIn(delay: 200.ms),

          const SizedBox(height: 32),

          FutureBuilder<bool>(
            future: BiometricService.isAvailable(),
            builder: (context, snap) {
              if (snap.data != true) return const SizedBox.shrink();
              return _BiometricTile(auth: auth).animate().fadeIn(delay: 230.ms);
            },
          ),

          const SizedBox(height: 16),

          OutlinedButton.icon(
            onPressed: () async {
              await context.read<AuthProvider>().signOut();
            },
            icon: const Icon(Icons.logout, color: AppColors.error),
            label: const Text('Sign out', style: TextStyle(color: AppColors.error)),
            style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.error)),
          ).animate().fadeIn(delay: 250.ms),

          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _StatTile({required this.label, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return ScoochCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: color)),
          Text(label, style: Theme.of(context).textTheme.labelSmall, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 16),
        const SizedBox(width: 10),
        Text('$label: ', style: Theme.of(context).textTheme.bodyMedium),
        Expanded(child: Text(value, style: Theme.of(context).textTheme.bodyLarge, maxLines: 1, overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}

class _BadgeWall extends StatelessWidget {
  final dynamic profile;
  final int groupCount;
  const _BadgeWall({required this.profile, required this.groupCount});

  @override
  Widget build(BuildContext context) {
    final earned = computeEarnedBadges(profile, groupCount: groupCount);
    final locked = computeLockedBadges(profile, groupCount: groupCount);

    return ScoochCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('🏅', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Text('Your badges', style: Theme.of(context).textTheme.titleMedium),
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
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(14),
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
              spacing: 12,
              runSpacing: 16,
              alignment: WrapAlignment.center,
              children: earned.asMap().entries.map((e) => BadgeChip(badge: e.value, large: true)
                .animate()
                .scale(
                  delay: Duration(milliseconds: 80 * e.key),
                  begin: const Offset(0.5, 0.5),
                  end: const Offset(1, 1),
                  curve: Curves.elasticOut,
                  duration: 600.ms,
                )
                .fadeIn(delay: Duration(milliseconds: 80 * e.key)),
              ).toList(),
            ),
          if (locked.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              'Keep going to unlock',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 16,
              alignment: WrapAlignment.center,
              children: locked.map((b) => BadgeChip(badge: b, locked: true, large: true)).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _TrustPanel extends StatelessWidget {
  final dynamic profile;
  const _TrustPanel({required this.profile});

  @override
  Widget build(BuildContext context) {
    final isVerified = profile.isVerified as bool? ?? false;
    final womenOnly = profile.womenOnly as bool? ?? false;
    final communityName = profile.communityName as String?;
    final communityType = profile.communityType as String?;

    final communityLabel = communityType != null
        ? (AppConstants.communityTypes.firstWhere(
            (c) => c['type'] == communityType,
            orElse: () => {'label': communityType},
          )['label'] ?? communityType)
        : null;

    return ScoochCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.shield_rounded, color: AppColors.primary, size: 18),
              const SizedBox(width: 8),
              Text('Trust & Safety', style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 16),

          // Verification status
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isVerified ? AppColors.success.withValues(alpha: 0.1) : AppColors.textSecondary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isVerified ? Icons.verified_rounded : Icons.verified_outlined,
                  color: isVerified ? AppColors.success : AppColors.textSecondary,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isVerified ? 'Identity verified' : 'Not yet verified',
                      style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13, color: isVerified ? AppColors.success : AppColors.textPrimary),
                    ),
                    Text(
                      isVerified ? 'Your community members can trust you.' : 'Verify your ID to build trust with your lift club.',
                      style: GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              if (!isVerified)
                TextButton(
                  onPressed: () => showVerificationSheet(context),
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6)),
                  child: const Text('Verify', style: TextStyle(fontSize: 12)),
                ),
            ],
          ),

          const Divider(height: 24),

          // Community
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.location_city_rounded, color: AppColors.primary, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      communityName?.isNotEmpty == true ? communityName! : (communityLabel ?? 'No community set'),
                      style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.textPrimary),
                    ),
                    if (communityLabel != null && communityName?.isNotEmpty == true)
                      Text(communityLabel, style: GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ],
          ),

          if (womenOnly) ...[
            const Divider(height: 24),
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEC4899).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.woman_rounded, color: Color(0xFFEC4899), size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Women-only trips', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13, color: const Color(0xFFEC4899))),
                      Text('You will only match with women', style: GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
          ],

          if (!isVerified) ...[
            const Divider(height: 24),
            SizedBox(
              width: double.infinity,
              child: Builder(
                builder: (ctx) => ElevatedButton.icon(
                  onPressed: () => showVerificationSheet(ctx),
                  icon: const Icon(Icons.verified_user_outlined, size: 16),
                  label: const Text('Get verified'),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Verification Sheet ───────────────────────────────────────────────────────

Future<void> showVerificationSheet(BuildContext context) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => const _VerificationSheet(),
  );
}

class _VerificationSheet extends StatefulWidget {
  const _VerificationSheet();

  @override
  State<_VerificationSheet> createState() => _VerificationSheetState();
}

class _VerificationSheetState extends State<_VerificationSheet> {
  String _type = 'id';
  final _nameCtrl = TextEditingController();
  bool _loading = false;
  bool _done = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthProvider>();
    final profile = auth.profile;
    if (profile == null) return;

    setState(() => _loading = true);
    try {
      await SupabaseService.submitVerificationRequest(
        userId: profile.id,
        type: _type,
        communityName: _type != 'id' ? _nameCtrl.text.trim() : null,
      );
      if (mounted) setState(() { _loading = false; _done = true; });
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to submit: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24, right: 24, top: 24,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: _done ? _DoneView(onClose: () => Navigator.pop(context)) : _FormView(
        type: _type,
        nameCtrl: _nameCtrl,
        loading: _loading,
        onTypeChanged: (t) => setState(() => _type = t),
        onSubmit: _submit,
        onCancel: () => Navigator.pop(context),
      ),
    );
  }
}

class _DoneView extends StatelessWidget {
  final VoidCallback onClose;
  const _DoneView({required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 56),
        const SizedBox(height: 16),
        Text('Request submitted!', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(
          'We\'ll review your verification request and update your profile within 1–2 business days.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 24),
        SizedBox(width: double.infinity, child: ElevatedButton(onPressed: onClose, child: const Text('Done'))),
      ],
    );
  }
}

class _FormView extends StatelessWidget {
  final String type;
  final TextEditingController nameCtrl;
  final bool loading;
  final void Function(String) onTypeChanged;
  final VoidCallback onSubmit;
  final VoidCallback onCancel;

  const _FormView({
    required this.type,
    required this.nameCtrl,
    required this.loading,
    required this.onTypeChanged,
    required this.onSubmit,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.textSecondary.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: 20),
        Row(
          children: [
            const Icon(Icons.verified_user_rounded, color: AppColors.primary),
            const SizedBox(width: 10),
            Text('Get verified', style: Theme.of(context).textTheme.titleLarge),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Choose the type of verification that applies to you.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 8,
          children: [
            _TypeChip(label: 'ID document', value: 'id', selected: type == 'id', onTap: onTypeChanged),
            _TypeChip(label: 'Employer', value: 'employer', selected: type == 'employer', onTap: onTypeChanged),
            _TypeChip(label: 'Student', value: 'student', selected: type == 'student', onTap: onTypeChanged),
          ],
        ),
        if (type != 'id') ...[
          const SizedBox(height: 16),
          TextField(
            controller: nameCtrl,
            decoration: InputDecoration(
              labelText: type == 'employer' ? 'Company name' : 'Institution name',
              hintText: type == 'employer' ? 'e.g. ABC Company' : 'e.g. University of Pretoria',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
            textCapitalization: TextCapitalization.words,
          ),
        ],
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(12)),
          child: Row(
            children: [
              const Icon(Icons.info_outline, color: AppColors.primary, size: 16),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'We review requests manually. No documents need to be uploaded — just confirm your details and we\'ll reach out if needed.',
                  style: GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondary, height: 1.4),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: loading ? null : onSubmit,
            child: loading ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Submit verification request'),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(width: double.infinity, child: TextButton(onPressed: onCancel, child: const Text('Cancel'))),
      ],
    );
  }
}

class _TypeChip extends StatelessWidget {
  final String label;
  final String value;
  final bool selected;
  final void Function(String) onTap;
  const _TypeChip({required this.label, required this.value, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onTap(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? AppColors.primary : AppColors.divider),
        ),
        child: Text(label, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: selected ? Colors.white : AppColors.textPrimary)),
      ),
    );
  }
}

// ─── Biometric Settings Tile ──────────────────────────────────────────────────

class _BiometricTile extends StatelessWidget {
  final AuthProvider auth;
  const _BiometricTile({required this.auth});

  @override
  Widget build(BuildContext context) {
    final enabled = auth.biometricEnabled;
    return FutureBuilder<bool>(
      future: BiometricService.isFacePrimary(),
      builder: (_, snap) {
        final isFace = snap.data ?? false;
        final icon = isFace ? Icons.face_rounded : Icons.fingerprint_rounded;
        final label = isFace ? 'Face ID login' : 'Fingerprint login';

        return ScoochCard(
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: enabled
                      ? AppColors.primary.withValues(alpha: 0.1)
                      : AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: enabled ? AppColors.primary : AppColors.textSecondary, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      enabled
                          ? 'Active — log in with one touch'
                          : 'Sign in with your password to enable',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: enabled ? AppColors.success : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (enabled)
                Switch(
                  value: true,
                  activeThumbColor: AppColors.primary,
                  onChanged: (_) async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: const Text('Disable biometric login?'),
                        content: const Text("You'll need to enter your password next time you sign in."),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Disable', style: TextStyle(color: AppColors.error))),
                        ],
                      ),
                    );
                    if (confirmed == true) await auth.disableBiometricLogin();
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}
