import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../models/passenger_post.dart';
import '../../providers/auth_provider.dart';
import '../../services/supabase_service.dart';
import '../../widgets/common/places_autocomplete_field.dart';

class PostLiftRequestScreen extends StatefulWidget {
  const PostLiftRequestScreen({super.key});

  @override
  State<PostLiftRequestScreen> createState() => _PostLiftRequestScreenState();
}

class _PostLiftRequestScreenState extends State<PostLiftRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _homeCtrl;
  late final TextEditingController _destCtrl;
  final _notesCtrl = TextEditingController();
  String _departureTime = '07:00';
  String _returnTime = '17:00';
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final profile = context.read<AuthProvider>().profile;
    _homeCtrl = TextEditingController(text: profile?.homeArea ?? '');
    _destCtrl = TextEditingController(text: profile?.destination ?? '');
    _departureTime = profile?.departureTime ?? '07:00';
    _returnTime = profile?.returnTime ?? '17:00';
  }

  @override
  void dispose() {
    _homeCtrl.dispose();
    _destCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickTime(bool isDeparture) async {
    final parts = (isDeparture ? _departureTime : _returnTime).split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1])),
    );
    if (picked == null || !mounted) return;
    final formatted = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() {
      if (isDeparture) {
        _departureTime = formatted;
      } else {
        _returnTime = formatted;
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final profile = context.read<AuthProvider>().profile;
    if (profile == null) return;
    setState(() => _loading = true);
    try {
      final post = PassengerPost(
        id: '',
        passengerId: profile.id,
        passengerName: profile.displayName,
        homeArea: _homeCtrl.text.trim(),
        destination: _destCtrl.text.trim(),
        departureTime: _departureTime,
        returnTime: _returnTime,
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
        isActive: true,
        createdAt: DateTime.now(),
      );
      await SupabaseService.createPassengerPost(post);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lift request posted! Drivers near you can now find you.'), backgroundColor: AppColors.success),
      );
      context.pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Post a lift request'),
        centerTitle: true,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.close), onPressed: () => context.pop()),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.accent.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, color: AppColors.accentDark, size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Drivers browsing the app can see your post and offer you a lift.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.accentDark),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text('Your route', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                PlacesAutocompleteField(
                  controller: _homeCtrl,
                  labelText: 'Pickup area',
                  hintText: 'e.g. Vanderbijlpark, Midrand',
                  prefixIcon: Icons.home_outlined,
                  validator: (v) => (v?.trim().isEmpty ?? true) ? 'Required' : null,
                ),
                const SizedBox(height: 14),
                PlacesAutocompleteField(
                  controller: _destCtrl,
                  labelText: 'Destination',
                  hintText: 'e.g. Johannesburg CBD, Sandton',
                  prefixIcon: Icons.flag_outlined,
                  validator: (v) => (v?.trim().isEmpty ?? true) ? 'Required' : null,
                ),
                const SizedBox(height: 24),
                Text('Schedule', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _TimeTile(label: 'Depart', time: _departureTime, onTap: () => _pickTime(true))),
                    const SizedBox(width: 12),
                    Expanded(child: _TimeTile(label: 'Return', time: _returnTime, onTap: () => _pickTime(false))),
                  ],
                ),
                const SizedBox(height: 24),
                Text('Notes (optional)', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Any extra info for drivers — e.g. "Near the Spar on Main Rd"',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('Post lift request'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TimeTile extends StatelessWidget {
  final String label;
  final String time;
  final VoidCallback onTap;
  const _TimeTile({required this.label, required this.time, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.access_time, size: 15, color: AppColors.primary),
                const SizedBox(width: 6),
                Text(time, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.primary)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
