import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../providers/auth_provider.dart';
import '../../services/supabase_service.dart';
import '../../widgets/common/avatar_widget.dart';
import '../../widgets/common/places_autocomplete_field.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _nicknameCtrl;
  late final TextEditingController _homeCtrl;
  late final TextEditingController _destCtrl;
  late final TextEditingController _vehicleMakeCtrl;
  late final TextEditingController _vehicleModelCtrl;
  late final TextEditingController _consumptionCtrl;
  late final TextEditingController _fuelPriceCtrl;
  late String _role;
  late TimeOfDay _departure;
  late TimeOfDay _returnTime;
  late int _vehicleSeats;
  bool _uploadingAvatar = false;

  @override
  void initState() {
    super.initState();
    final p = context.read<AuthProvider>().profile!;
    _nameCtrl = TextEditingController(text: p.displayName);
    _nicknameCtrl = TextEditingController(text: p.nickname);
    _homeCtrl = TextEditingController(text: p.homeArea);
    _destCtrl = TextEditingController(text: p.destination);
    _vehicleMakeCtrl = TextEditingController(text: p.vehicleMake ?? '');
    _vehicleModelCtrl = TextEditingController(text: p.vehicleModel ?? '');
    _consumptionCtrl = TextEditingController(text: (p.fuelConsumption ?? 8.5).toStringAsFixed(1));
    _fuelPriceCtrl = TextEditingController(text: (p.fuelPricePerLitre ?? 22.00).toStringAsFixed(2));
    _role = p.role;
    _vehicleSeats = p.vehicleSeats ?? 3;

    final dep = p.departureTime.split(':');
    _departure = TimeOfDay(hour: int.parse(dep[0]), minute: int.parse(dep[1]));
    final ret = p.returnTime.split(':');
    _returnTime = TimeOfDay(hour: int.parse(ret[0]), minute: int.parse(ret[1]));
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _nicknameCtrl.dispose();
    _homeCtrl.dispose();
    _destCtrl.dispose();
    _vehicleMakeCtrl.dispose();
    _vehicleModelCtrl.dispose();
    _consumptionCtrl.dispose();
    _fuelPriceCtrl.dispose();
    super.dispose();
  }

  String _fmt(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _pickAvatar() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 512, maxHeight: 512, imageQuality: 80);
    if (picked == null || !mounted) return;
    final auth = context.read<AuthProvider>();
    final profile = auth.profile;
    if (profile == null) return;
    setState(() => _uploadingAvatar = true);
    try {
      final url = await SupabaseService.uploadAvatar(profile.id, picked.path);
      if (url != null && mounted) {
        await auth.saveProfile(profile.copyWith(avatarUrl: url));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Upload failed: $e'), backgroundColor: AppColors.error));
      }
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final current = auth.profile!;
    final updated = current.copyWith(
      displayName: _nameCtrl.text.trim(),
      nickname: _nicknameCtrl.text.trim(),
      role: _role,
      homeArea: _homeCtrl.text.trim(),
      destination: _destCtrl.text.trim(),
      departureTime: _fmt(_departure),
      returnTime: _fmt(_returnTime),
      vehicleMake: _vehicleMakeCtrl.text.trim().isEmpty ? null : _vehicleMakeCtrl.text.trim(),
      vehicleModel: _vehicleModelCtrl.text.trim().isEmpty ? null : _vehicleModelCtrl.text.trim(),
      vehicleSeats: _role != 'Passenger' ? _vehicleSeats : null,
      fuelConsumption: _role != 'Passenger' ? (double.tryParse(_consumptionCtrl.text) ?? 8.5) : null,
      fuelPricePerLitre: _role != 'Passenger' ? (double.tryParse(_fuelPriceCtrl.text) ?? 22.00) : null,
    );
    final ok = await auth.saveProfile(updated);
    if (mounted) {
      if (ok) {
        context.go('/profile');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(auth.error ?? 'Failed to save'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  Future<void> _pickTime(bool isDep) async {
    final picked = await showTimePicker(context: context, initialTime: isDep ? _departure : _returnTime);
    if (picked != null) {
      setState(() {
        if (isDep) { _departure = picked; } else { _returnTime = picked; }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isDriver = _role != 'Passenger';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit profile'),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/profile')),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: GestureDetector(
                  onTap: _uploadingAvatar ? null : _pickAvatar,
                  child: Stack(
                    children: [
                      AvatarWidget(avatarUrl: auth.profile?.avatarUrl, displayName: auth.profile?.displayName ?? '', size: 80),
                      Positioned(
                        right: 0, bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                          child: _uploadingAvatar
                              ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.camera_alt, color: Colors.white, size: 14),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              TextFormField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person_outline)), validator: (v) => v?.trim().isNotEmpty == true ? null : 'Required'),
              const SizedBox(height: 12),
              TextFormField(controller: _nicknameCtrl, decoration: const InputDecoration(labelText: 'Commuter nickname', prefixIcon: Icon(Icons.tag))),
              const SizedBox(height: 20),
              Text('I am a...', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 10),
              Row(
                children: AppConstants.userRoles.map((r) {
                  final sel = _role == r;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: GestureDetector(
                        onTap: () => setState(() => _role = r),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: sel ? AppColors.primary : AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: sel ? AppColors.primary : AppColors.textSecondary.withValues(alpha: 0.2)),
                          ),
                          child: Text(r, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: sel ? Colors.white : AppColors.textPrimary)),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              Text('Route', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              PlacesAutocompleteField(controller: _homeCtrl, labelText: 'Home area', hintText: 'e.g. Northcliff, Sandton', prefixIcon: Icons.home_outlined, validator: (v) => v?.trim().isNotEmpty == true ? null : 'Required'),
              const SizedBox(height: 12),
              PlacesAutocompleteField(controller: _destCtrl, labelText: 'Destination', hintText: 'e.g. Rosebank, Midrand', prefixIcon: Icons.place_outlined, validator: (v) => v?.trim().isNotEmpty == true ? null : 'Required'),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _TimeTile(label: 'Departure', time: _fmt(_departure), onTap: () => _pickTime(true))),
                  const SizedBox(width: 12),
                  Expanded(child: _TimeTile(label: 'Return', time: _fmt(_returnTime), onTap: () => _pickTime(false))),
                ],
              ),
              if (isDriver) ...[
                const SizedBox(height: 20),
                Text('Vehicle', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                TextFormField(controller: _vehicleMakeCtrl, decoration: const InputDecoration(labelText: 'Make', prefixIcon: Icon(Icons.directions_car_outlined))),
                const SizedBox(height: 12),
                TextFormField(controller: _vehicleModelCtrl, decoration: const InputDecoration(labelText: 'Model', prefixIcon: Icon(Icons.directions_car_filled_outlined))),
                const SizedBox(height: 16),
                Text('Fuel cost settings', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                Text('Used to auto-calculate trip costs from distance.', style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _consumptionCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Consumption (L/100km)',
                          prefixIcon: Icon(Icons.local_gas_station_outlined),
                          hintText: '8.5',
                        ),
                        validator: (v) => double.tryParse(v ?? '') != null ? null : 'Enter a number',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _fuelPriceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Fuel price (R/L)',
                          prefixIcon: Icon(Icons.attach_money_outlined),
                          hintText: '22.00',
                        ),
                        validator: (v) => double.tryParse(v ?? '') != null ? null : 'Enter a number',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text('Passenger seats', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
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
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: sel ? AppColors.primary : AppColors.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: sel ? AppColors.primary : AppColors.textSecondary.withValues(alpha: 0.2)),
                            ),
                            child: Text('$s', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, color: sel ? Colors.white : AppColors.textPrimary)),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 40),
              ElevatedButton(
                onPressed: auth.loading ? null : _save,
                child: auth.loading
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Save changes'),
              ),
            ],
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
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.textSecondary.withValues(alpha: 0.2))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            const SizedBox(height: 4),
            Text(time, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
