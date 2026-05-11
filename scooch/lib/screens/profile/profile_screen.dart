import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/scooch_card.dart';
import '../../widgets/common/avatar_widget.dart';
import '../../widgets/common/role_badge.dart';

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

          // Badges (placeholder)
          ScoochCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Badges', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _Badge(emoji: '🚗', label: 'Commuter'),
                    if (profile.totalRides >= 30) _Badge(emoji: '🏆', label: 'Shotgun Legend'),
                    if (profile.fuelSavedLitres >= 10) _Badge(emoji: '⛽', label: 'Petrol Hero'),
                    _Badge(emoji: '🌍', label: 'Green Commuter'),
                  ],
                ),
              ],
            ),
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

class _Badge extends StatelessWidget {
  final String emoji;
  final String label;
  const _Badge({required this.emoji, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}
