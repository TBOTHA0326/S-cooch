import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../models/user_profile.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/places_autocomplete_field.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  int _step = 0;

  final _nameCtrl = TextEditingController();
  final _nicknameCtrl = TextEditingController();
  final _homeAreaCtrl = TextEditingController();
  final _destinationCtrl = TextEditingController();
  final _vehicleMakeCtrl = TextEditingController();
  final _vehicleModelCtrl = TextEditingController();
  final _communityNameCtrl = TextEditingController();

  String _role = 'Passenger';
  TimeOfDay _departure = const TimeOfDay(hour: 7, minute: 0);
  TimeOfDay _returnTime = const TimeOfDay(hour: 17, minute: 0);
  int _vehicleSeats = 3;
  String? _communityType;
  bool _womenOnly = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _nicknameCtrl.dispose();
    _homeAreaCtrl.dispose();
    _destinationCtrl.dispose();
    _vehicleMakeCtrl.dispose();
    _vehicleModelCtrl.dispose();
    _communityNameCtrl.dispose();
    super.dispose();
  }

  String _formatTime(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _pickTime(bool isDeparture) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isDeparture ? _departure : _returnTime,
    );
    if (picked != null) {
      setState(() {
        if (isDeparture) { _departure = picked; } else { _returnTime = picked; }
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    final profile = UserProfile(
      id: user.id,
      email: user.email ?? '',
      displayName: _nameCtrl.text.trim(),
      nickname: _nicknameCtrl.text.trim(),
      role: _role,
      homeArea: _homeAreaCtrl.text.trim(),
      destination: _destinationCtrl.text.trim(),
      departureTime: _formatTime(_departure),
      returnTime: _formatTime(_returnTime),
      vehicleMake: _role != 'Passenger' ? _vehicleMakeCtrl.text.trim() : null,
      vehicleModel: _role != 'Passenger' ? _vehicleModelCtrl.text.trim() : null,
      vehicleSeats: _role != 'Passenger' ? _vehicleSeats : null,
      communityType: _communityType,
      communityName: _communityNameCtrl.text.trim().isNotEmpty ? _communityNameCtrl.text.trim() : null,
      womenOnly: _womenOnly,
      createdAt: DateTime.now(),
    );

    final auth = context.read<AuthProvider>();
    final ok = await auth.saveProfile(profile);
    if (ok && mounted) context.go('/home');
  }

  Widget _buildStep0() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Who are you?', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text('Let\'s set up your commuter profile.', style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 32),
        TextFormField(
          controller: _nameCtrl,
          decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person_outline)),
          validator: (v) => (v?.trim().isNotEmpty ?? false) ? null : 'Name required',
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _nicknameCtrl,
          decoration: const InputDecoration(
            labelText: 'Commuter nickname (optional)',
            hintText: 'e.g. The Sandton Shuttle',
            prefixIcon: Icon(Icons.tag),
          ),
        ),
        const SizedBox(height: 24),
        Text('I am a...', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        Row(
          children: AppConstants.userRoles.map((r) {
            final selected = _role == r;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: GestureDetector(
                  onTap: () => setState(() => _role = r),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primary : AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected ? AppColors.primary : AppColors.textSecondary.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Text(
                      r,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: selected ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Your route', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text('Where do you travel daily?', style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 32),
        PlacesAutocompleteField(
          controller: _homeAreaCtrl,
          labelText: 'Home area / suburb',
          hintText: 'e.g. Northcliff, Sandton',
          prefixIcon: Icons.home_outlined,
          validator: (v) => (v?.trim().isNotEmpty ?? false) ? null : 'Required',
        ),
        const SizedBox(height: 16),
        PlacesAutocompleteField(
          controller: _destinationCtrl,
          labelText: 'Destination',
          hintText: 'e.g. Rosebank, Midrand CBD',
          prefixIcon: Icons.place_outlined,
          validator: (v) => (v?.trim().isNotEmpty ?? false) ? null : 'Required',
        ),
        const SizedBox(height: 24),
        Text('Travel times', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _TimePickerTile(
                label: 'Departure',
                time: _formatTime(_departure),
                icon: Icons.wb_sunny_outlined,
                onTap: () => _pickTime(true),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _TimePickerTile(
                label: 'Return',
                time: _formatTime(_returnTime),
                icon: Icons.nights_stay_outlined,
                onTap: () => _pickTime(false),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Your community', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text('S\'cooch works best within closed communities. Tell us about yours.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.5)),
        const SizedBox(height: 24),
        Text('Community type', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: AppConstants.communityTypes.map((c) {
            final type = c['type']!;
            final label = c['label']!;
            final selected = _communityType == type;
            return GestureDetector(
              onTap: () { HapticFeedback.selectionClick(); setState(() => _communityType = type); },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: selected ? AppColors.primary : AppColors.divider, width: selected ? 2 : 1),
                  boxShadow: selected ? AppShadows.sm : null,
                ),
                child: Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : AppColors.textPrimary,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 24),
        TextFormField(
          controller: _communityNameCtrl,
          decoration: const InputDecoration(
            labelText: 'Community name (optional)',
            hintText: 'e.g. VUT, Sasol, Clearwater Estate',
            prefixIcon: Icon(Icons.location_city_outlined),
          ),
        ),
        const SizedBox(height: 24),
        // Women-only preference
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _womenOnly ? const Color(0xFFEC4899) : AppColors.divider, width: _womenOnly ? 1.5 : 1),
          ),
          child: SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            title: Text('Women-only trips', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14)),
            subtitle: Text('Only match with women drivers/passengers', style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary)),
            secondary: Icon(Icons.woman_rounded, color: _womenOnly ? const Color(0xFFEC4899) : AppColors.textSecondary),
            value: _womenOnly,
            activeColor: const Color(0xFFEC4899),
            onChanged: (v) => setState(() => _womenOnly = v),
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
          ),
          child: Row(
            children: [
              const Icon(Icons.shield_outlined, color: AppColors.primary, size: 16),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'You can verify your ID and employer after signing up. Verified accounts get more ride requests.',
                  style: GoogleFonts.inter(fontSize: 12, color: AppColors.primary),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStep3() {
    final isDriver = _role != 'Passenger';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(isDriver ? 'Your vehicle' : 'Almost done!', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(
          isDriver ? 'Tell passengers about your car.' : 'You\'re all set. Time to find your lift club!',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 32),
        if (isDriver) ...[
          TextFormField(
            controller: _vehicleMakeCtrl,
            decoration: const InputDecoration(labelText: 'Vehicle make', hintText: 'e.g. Toyota', prefixIcon: Icon(Icons.directions_car_outlined)),
            validator: (v) => isDriver && (v?.trim().isEmpty ?? true) ? 'Required for drivers' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _vehicleModelCtrl,
            decoration: const InputDecoration(labelText: 'Vehicle model', hintText: 'e.g. Corolla', prefixIcon: Icon(Icons.directions_car_filled_outlined)),
          ),
          const SizedBox(height: 24),
          Text('Available seats (excluding driver)', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          Row(
            children: [1, 2, 3, 4].map((s) {
              final sel = _vehicleSeats == s;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: GestureDetector(
                    onTap: () => setState(() => _vehicleSeats = s),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: sel ? AppColors.primary : AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: sel ? AppColors.primary : AppColors.textSecondary.withValues(alpha: 0.2)),
                      ),
                      child: Text(
                        '$s',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontWeight: FontWeight.bold, color: sel ? Colors.white : AppColors.textPrimary),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ] else ...[
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle_outline, color: AppColors.primary, size: 32),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Ready to scooch!', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text('We\'ll match you with verified drivers on your route.', style: Theme.of(context).textTheme.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final steps = [_buildStep0, _buildStep1, _buildStep2, _buildStep3];
    final isLast = _step == steps.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),
                Row(
                  children: List.generate(steps.length, (i) {
                    return Expanded(
                      child: Container(
                        margin: EdgeInsets.only(right: i < steps.length - 1 ? 8 : 0),
                        height: 4,
                        decoration: BoxDecoration(
                          color: i <= _step ? AppColors.primary : AppColors.textSecondary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 32),
                Expanded(child: SingleChildScrollView(child: steps[_step]())),
                const SizedBox(height: 24),
                Row(
                  children: [
                    if (_step > 0)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setState(() => _step--),
                          child: const Text('Back'),
                        ),
                      ),
                    if (_step > 0) const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: auth.loading
                            ? null
                            : isLast
                                ? _save
                                : () => setState(() => _step++),
                        child: auth.loading
                            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : Text(isLast ? 'Join the community!' : 'Continue'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TimePickerTile extends StatelessWidget {
  final String label;
  final String time;
  final IconData icon;
  final VoidCallback onTap;

  const _TimePickerTile({required this.label, required this.time, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.textSecondary.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.primary, size: 20),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            Text(time, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          ],
        ),
      ),
    );
  }
}
