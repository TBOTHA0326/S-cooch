import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../models/ride_group.dart';
import '../../providers/auth_provider.dart';
import '../../providers/groups_provider.dart';
import '../../widgets/common/places_autocomplete_field.dart';

class CreateGroupScreen extends StatefulWidget {
  final String? communityId;
  final String? communityName;
  const CreateGroupScreen({super.key, this.communityId, this.communityName});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _homeAreaCtrl = TextEditingController();
  final _destinationCtrl = TextEditingController();

  TimeOfDay _departure = const TimeOfDay(hour: 7, minute: 0);
  TimeOfDay _returnTime = const TimeOfDay(hour: 17, minute: 0);
  int _maxSeats = 3;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final profile = context.read<AuthProvider>().profile;
    if (profile != null) {
      _homeAreaCtrl.text = profile.homeArea;
      _destinationCtrl.text = profile.destination;
      final parts = profile.departureTime.split(':');
      if (parts.length == 2) {
        _departure = TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _homeAreaCtrl.dispose();
    _destinationCtrl.dispose();
    super.dispose();
  }

  String _formatTime(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _create() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all required fields'), backgroundColor: AppColors.warning),
      );
      return;
    }
    final profile = context.read<AuthProvider>().profile;
    if (profile == null) return;

    setState(() => _loading = true);

    final group = RideGroup(
      id: '',
      name: _nameCtrl.text.trim(),
      driverId: profile.id,
      driverName: profile.displayName,
      homeArea: _homeAreaCtrl.text.trim(),
      destination: _destinationCtrl.text.trim(),
      departureTime: _formatTime(_departure),
      returnTime: _formatTime(_returnTime),
      maxSeats: _maxSeats,
      currentMembers: 1,
      isActive: true,
      createdAt: DateTime.now(),
      communityId: widget.communityId,
    );

    final ok = await context.read<GroupsProvider>().createGroup(group);
    setState(() => _loading = false);

    if (mounted) {
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lift club created! 🎉'), backgroundColor: AppColors.success),
        );
        context.go('/groups');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not create lift club. Check your connection and try again.'),
            backgroundColor: AppColors.error,
            duration: Duration(seconds: 5),
          ),
        );
      }
    }
  }

  Future<void> _pickTime(bool isDeparture) async {
    final picked = await showTimePicker(context: context, initialTime: isDeparture ? _departure : _returnTime);
    if (picked != null) {
      setState(() {
        if (isDeparture) { _departure = picked; } else { _returnTime = picked; }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create lift club'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => widget.communityId != null ? context.go('/community-groups/${widget.communityId}') : context.go('/groups'),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.communityName != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.group_outlined, color: AppColors.primary, size: 16),
                      const SizedBox(width: 8),
                      Expanded(child: Text('Part of: ${widget.communityName}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary))),
                    ],
                  ),
                ),
              ],
              Text('Name your club', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text('Give your lift club a memorable name.', style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 24),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Club name', hintText: 'e.g. Northcliff to Sandton Express', prefixIcon: Icon(Icons.group_outlined)),
                validator: (v) => (v?.trim().isNotEmpty ?? false) ? null : 'Required',
              ),
              const SizedBox(height: 24),
              Text('Route', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              PlacesAutocompleteField(
                controller: _homeAreaCtrl,
                labelText: 'Pickup area',
                hintText: 'e.g. Northcliff',
                prefixIcon: Icons.home_outlined,
                validator: (v) => (v?.trim().isNotEmpty ?? false) ? null : 'Required',
              ),
              const SizedBox(height: 12),
              PlacesAutocompleteField(
                controller: _destinationCtrl,
                labelText: 'Destination',
                hintText: 'e.g. Sandton CBD',
                prefixIcon: Icons.place_outlined,
                validator: (v) => (v?.trim().isNotEmpty ?? false) ? null : 'Required',
              ),
              const SizedBox(height: 24),
              Text('Schedule', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _TimeTile(label: 'Departure', time: _formatTime(_departure), onTap: () => _pickTime(true))),
                  const SizedBox(width: 12),
                  Expanded(child: _TimeTile(label: 'Return', time: _formatTime(_returnTime), onTap: () => _pickTime(false))),
                ],
              ),
              const SizedBox(height: 24),
              Text('Passenger seats', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text('How many passengers can you take?', style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 12),
              Row(
                children: [1, 2, 3, 4].map((s) {
                  final sel = _maxSeats == s;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: GestureDetector(
                        onTap: () => setState(() => _maxSeats = s),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: sel ? AppColors.primary : AppColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: sel ? AppColors.primary : AppColors.textSecondary.withValues(alpha: 0.2)),
                          ),
                          child: Text('$s', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, color: sel ? Colors.white : AppColors.textPrimary)),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 40),
              ElevatedButton(
                onPressed: _loading ? null : _create,
                child: _loading
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Create lift club'),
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
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.textSecondary.withValues(alpha: 0.2)),
        ),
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
