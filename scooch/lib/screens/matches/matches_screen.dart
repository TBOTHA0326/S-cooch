import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme.dart';
import '../../models/match_result.dart';
import '../../providers/auth_provider.dart';
import '../../services/supabase_service.dart';
import '../../widgets/common/scooch_card.dart';
import '../../widgets/common/avatar_widget.dart';
import '../../widgets/common/role_badge.dart';

class MatchesScreen extends StatefulWidget {
  const MatchesScreen({super.key});

  @override
  State<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends State<MatchesScreen> {
  List<MatchResult> _matches = [];
  bool _loading = false;
  bool _searched = false;

  @override
  void initState() {
    super.initState();
    _loadMatches();
  }

  Future<void> _loadMatches() async {
    final profile = context.read<AuthProvider>().profile;
    if (profile == null) return;
    setState(() => _loading = true);
    try {
      final results = await SupabaseService.findMatches(profile);
      setState(() => _matches = results);
    } catch (_) {
      setState(() => _matches = []);
    } finally {
      setState(() {
        _loading = false;
        _searched = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Find matches'),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/home')),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_outlined), onPressed: _loadMatches),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _searched && _matches.isEmpty
              ? _EmptyMatches()
              : ListView.separated(
                  padding: const EdgeInsets.all(24),
                  itemCount: _matches.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => _MatchCard(match: _matches[i], index: i),
                ),
    );
  }
}

class _EmptyMatches extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.search_off, color: AppColors.primary, size: 48),
            ),
            const SizedBox(height: 24),
            Text('No matches found', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'No one is travelling your route yet. Invite friends or check back later.',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _MatchCard extends StatelessWidget {
  final MatchResult match;
  final int index;
  const _MatchCard({required this.match, required this.index});

  @override
  Widget build(BuildContext context) {
    final scoreColor = match.matchScore >= 70
        ? AppColors.success
        : match.matchScore >= 40
            ? AppColors.warning
            : AppColors.textSecondary;

    return ScoochCard(
      onTap: () => _showMatchDetails(context, match),
      child: Row(
        children: [
          AvatarWidget(avatarUrl: match.avatarUrl, displayName: match.displayName, size: 52),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(match.displayName, style: Theme.of(context).textTheme.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                    const SizedBox(width: 8),
                    RoleBadge(role: match.role),
                  ],
                ),
                if (match.nickname.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(match.nickname, style: TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w500)),
                ],
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.home_outlined, size: 13, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Expanded(child: Text(match.homeArea, style: Theme.of(context).textTheme.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    const Icon(Icons.place_outlined, size: 13, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Expanded(child: Text(match.destination, style: Theme.of(context).textTheme.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis)),
                    const SizedBox(width: 8),
                    Text(match.departureTime, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.primary)),
                  ],
                ),
                if (match.currentMood != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(match.currentMood!, style: const TextStyle(fontSize: 11, color: AppColors.secondary)),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            children: [
              Text('${match.matchScore}%', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: scoreColor)),
              Text('match', style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: 50 * index)).slideY(begin: 0.05, end: 0);
  }

  void _showMatchDetails(BuildContext context, MatchResult match) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _MatchDetailSheet(match: match),
    );
  }
}

class _MatchDetailSheet extends StatelessWidget {
  final MatchResult match;
  const _MatchDetailSheet({required this.match});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.textSecondary.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 24),
          Row(
            children: [
              AvatarWidget(avatarUrl: match.avatarUrl, displayName: match.displayName, size: 56),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(match.displayName, style: Theme.of(context).textTheme.titleLarge),
                    if (match.nickname.isNotEmpty) Text(match.nickname, style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 4),
                    RoleBadge(role: match.role),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _InfoRow(icon: Icons.home_outlined, label: 'From', value: match.homeArea),
          const SizedBox(height: 12),
          _InfoRow(icon: Icons.place_outlined, label: 'To', value: match.destination),
          const SizedBox(height: 12),
          _InfoRow(icon: Icons.access_time, label: 'Departs', value: match.departureTime),
          if (match.currentMood != null) ...[
            const SizedBox(height: 12),
            _InfoRow(icon: Icons.mood, label: 'Mood', value: match.currentMood!),
          ],
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              context.go('/groups');
            },
            icon: const Icon(Icons.group_add_outlined),
            label: const Text('Find a shared group'),
          ),
          const SizedBox(height: 16),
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
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 12),
        Text('$label: ', style: Theme.of(context).textTheme.bodyMedium),
        Expanded(child: Text(value, style: Theme.of(context).textTheme.bodyLarge, maxLines: 1, overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}
