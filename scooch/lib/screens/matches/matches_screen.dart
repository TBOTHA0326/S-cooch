import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme.dart';
import '../../models/match_result.dart';
import '../../providers/auth_provider.dart';
import '../../services/supabase_service.dart';
import '../../widgets/common/scooch_card.dart';
import '../../widgets/common/avatar_widget.dart';
import '../../widgets/common/role_badge.dart';
import '../../widgets/common/places_autocomplete_field.dart';

class MatchesScreen extends StatefulWidget {
  const MatchesScreen({super.key});

  @override
  State<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends State<MatchesScreen> {
  List<MatchResult> _matches = [];
  bool _loading = false;
  bool _searched = false;
  bool _verifiedOnly = false;
  bool _womenOnly = false;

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

  List<MatchResult> get _filteredMatches {
    return _matches.where((m) {
      if (_verifiedOnly && !(m.isVerified)) return false;
      if (_womenOnly && !(m.womenOnly)) return false;
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredMatches;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Find rides'),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/home')),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_outlined), onPressed: _loadMatches),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _searched && _matches.isEmpty
              ? _EmptyMatches()
              : Column(
                  children: [
                    _MatchesHeader(
                      verifiedOnly: _verifiedOnly,
                      womenOnly: _womenOnly,
                      onVerifiedToggle: () => setState(() => _verifiedOnly = !_verifiedOnly),
                      onWomenOnlyToggle: () => setState(() => _womenOnly = !_womenOnly),
                    ),
                    if (filtered.isEmpty && _matches.isNotEmpty)
                      Expanded(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(40),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.filter_alt_off, color: AppColors.textSecondary, size: 40),
                                const SizedBox(height: 12),
                                Text('No matches with current filters', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary), textAlign: TextAlign.center),
                                const SizedBox(height: 16),
                                TextButton(
                                  onPressed: () => setState(() { _verifiedOnly = false; _womenOnly = false; }),
                                  child: const Text('Clear filters'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else
                      Expanded(
                        child: RefreshIndicator(
                          onRefresh: _loadMatches,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (_, i) => _MatchCard(match: filtered[i], index: i),
                          ),
                        ),
                      ),
                  ],
                ),
    );
  }
}

class _MatchesHeader extends StatelessWidget {
  final bool verifiedOnly;
  final bool womenOnly;
  final VoidCallback onVerifiedToggle;
  final VoidCallback onWomenOnlyToggle;

  const _MatchesHeader({
    required this.verifiedOnly,
    required this.womenOnly,
    required this.onVerifiedToggle,
    required this.onWomenOnlyToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(24, 16, 24, 0),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              const Icon(Icons.groups_rounded, color: AppColors.primary, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'People on your route from your community. Match % is based on route and departure time.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.primary),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 4),
          child: Row(
            children: [
              _FilterChip(
                label: 'Verified only',
                icon: Icons.verified_rounded,
                active: verifiedOnly,
                activeColor: AppColors.success,
                onTap: onVerifiedToggle,
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: 'Women only',
                icon: Icons.woman_rounded,
                active: womenOnly,
                activeColor: const Color(0xFFEC4899),
                onTap: onWomenOnlyToggle,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  const _FilterChip({required this.label, required this.icon, required this.active, required this.activeColor, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () { HapticFeedback.selectionClick(); onTap(); },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active ? activeColor.withValues(alpha: 0.12) : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? activeColor : AppColors.divider,
            width: active ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: active ? activeColor : AppColors.textSecondary),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: active ? activeColor : AppColors.textSecondary),
            ),
          ],
        ),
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
              decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.08), shape: BoxShape.circle),
              child: const Icon(Icons.search_off, color: AppColors.primary, size: 48),
            ),
            const SizedBox(height: 24),
            Text('No matches yet', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'We couldn\'t find anyone on your route. Make sure your home area and destination are set in your profile.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () => context.go('/profile/edit'),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Update my route'),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: () => context.go('/groups'),
              icon: const Icon(Icons.group_outlined),
              label: const Text('Browse lift clubs instead'),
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
          Stack(
            clipBehavior: Clip.none,
            children: [
              AvatarWidget(avatarUrl: match.avatarUrl, displayName: match.displayName, size: 52),
              if (match.isVerified)
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: AppColors.success,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(Icons.verified_rounded, size: 10, color: Colors.white),
                  ),
                ),
            ],
          ),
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
                    if (match.womenOnly) ...[
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(color: const Color(0xFFFCE7F3), borderRadius: BorderRadius.circular(6)),
                        child: const Text('W', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Color(0xFFEC4899))),
                      ),
                    ],
                  ],
                ),
                if (match.communityName?.isNotEmpty == true) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(Icons.location_city_rounded, size: 11, color: AppColors.primary),
                      const SizedBox(width: 3),
                      Text(match.communityName!, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primary)),
                    ],
                  ),
                ] else if (match.nickname.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(match.nickname, style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w500)),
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
                    child: Text(match.currentMood!, style: const TextStyle(fontSize: 11, color: AppColors.navyLight)),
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
    final auth = context.read<AuthProvider>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => ChangeNotifierProvider.value(
        value: auth,
        child: _MatchDetailSheet(match: match),
      ),
    );
  }
}

class _MatchDetailSheet extends StatefulWidget {
  final MatchResult match;
  const _MatchDetailSheet({required this.match});

  @override
  State<_MatchDetailSheet> createState() => _MatchDetailSheetState();
}

class _MatchDetailSheetState extends State<_MatchDetailSheet> {
  List<Map<String, dynamic>> _trips = [];
  bool _loadingTrips = false;
  bool _requestSent = false;
  String? _selectedTripId;
  final _pickupCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.match.role == 'Driver' || widget.match.role == 'Both') {
      _loadTrips();
    }
  }

  @override
  void dispose() {
    _pickupCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadTrips() async {
    setState(() => _loadingTrips = true);
    try {
      final trips = await SupabaseService.getDriverActiveTrips(widget.match.userId);
      if (mounted) setState(() => _trips = trips);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingTrips = false);
    }
  }

  Future<void> _sendRequest() async {
    if (_selectedTripId == null) return;
    final profile = context.read<AuthProvider>().profile;
    if (profile == null) return;
    final pickup = _pickupCtrl.text.trim();
    if (pickup.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter your pickup location')));
      return;
    }
    setState(() => _submitting = true);
    try {
      await SupabaseService.createTripRequest(_selectedTripId!, profile.id, pickup, null);
      if (mounted) setState(() => _requestSent = true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e'), backgroundColor: AppColors.error));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDriver = widget.match.role == 'Driver' || widget.match.role == 'Both';

    return Padding(
      padding: EdgeInsets.only(left: 24, right: 24, top: 24, bottom: MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.textSecondary.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 24),
            Row(
              children: [
                AvatarWidget(avatarUrl: widget.match.avatarUrl, displayName: widget.match.displayName, size: 56),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.match.displayName, style: Theme.of(context).textTheme.titleLarge),
                      if (widget.match.nickname.isNotEmpty) Text(widget.match.nickname, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 4),
                      RoleBadge(role: widget.match.role),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _InfoRow(icon: Icons.home_outlined, label: 'From', value: widget.match.homeArea),
            const SizedBox(height: 10),
            _InfoRow(icon: Icons.place_outlined, label: 'To', value: widget.match.destination),
            const SizedBox(height: 10),
            _InfoRow(icon: Icons.access_time, label: 'Departs', value: widget.match.departureTime),
            if (widget.match.currentMood != null) ...[
              const SizedBox(height: 10),
              _InfoRow(icon: Icons.mood, label: 'Mood', value: widget.match.currentMood!),
            ],
            const SizedBox(height: 24),
            if (_requestSent) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: AppColors.success, size: 28),
                    const SizedBox(width: 12),
                    const Expanded(child: Text('Ride request sent! The driver will get back to you shortly.', style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w600))),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () { Navigator.pop(context); context.go('/passenger/my-requests'); },
                child: const Text('View my requests'),
              ),
            ] else if (isDriver) ...[
              Text('Request a seat on their trip', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text('Choose one of their active trips below, then enter where you\'d like to be picked up.', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: 12),
              if (_loadingTrips)
                const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))
              else if (_trips.isEmpty)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.textSecondary.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, color: AppColors.textSecondary, size: 18),
                      const SizedBox(width: 10),
                      Expanded(child: Text('This driver has no active trips right now. Try browsing lift clubs in the Groups tab instead.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary))),
                    ],
                  ),
                )
              else ...[
                Text('Choose a trip:', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                const SizedBox(height: 8),
                ..._trips.map((trip) {
                  final id = trip['id'] as String;
                  final selected = _selectedTripId == id;
                  final name = trip['name'] as String? ?? 'Trip';
                  final depTime = trip['departure_time'] as String? ?? '';
                  return GestureDetector(
                    onTap: () => setState(() => _selectedTripId = id),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.primary.withValues(alpha: 0.08) : AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: selected ? AppColors.primary : AppColors.textSecondary.withValues(alpha: 0.2)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.directions_car_outlined, color: selected ? AppColors.primary : AppColors.textSecondary, size: 18),
                          const SizedBox(width: 10),
                          Expanded(child: Text(name, style: TextStyle(fontWeight: selected ? FontWeight.w600 : FontWeight.normal, color: selected ? AppColors.primary : AppColors.textPrimary))),
                          Text(depTime, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: selected ? AppColors.primary : AppColors.textSecondary)),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 12),
                PlacesAutocompleteField(
                  controller: _pickupCtrl,
                  labelText: 'Your pickup location',
                  hintText: 'e.g. Clearwater Mall, Roodepoort',
                  prefixIcon: Icons.place_outlined,
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _submitting || _selectedTripId == null ? null : _sendRequest,
                  icon: _submitting ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.send_outlined),
                  label: const Text('Send ride request'),
                ),
              ],
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () { Navigator.pop(context); context.go('/groups'); },
                icon: const Icon(Icons.group_outlined),
                label: const Text('Browse shared groups instead'),
              ),
            ] else ...[
              ElevatedButton.icon(
                onPressed: () { Navigator.pop(context); context.go('/groups'); },
                icon: const Icon(Icons.group_add_outlined),
                label: const Text('Find a shared group'),
              ),
            ],
            const SizedBox(height: 8),
          ],
        ),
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
