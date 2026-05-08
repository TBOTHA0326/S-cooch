import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../core/theme.dart';
import '../../models/trip_cost.dart';
import '../../providers/auth_provider.dart';
import '../../services/supabase_service.dart';

class RecordCostScreen extends StatefulWidget {
  final String groupId;
  const RecordCostScreen({super.key, required this.groupId});

  @override
  State<RecordCostScreen> createState() => _RecordCostScreenState();
}

class _RecordCostScreenState extends State<RecordCostScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fuelCtrl = TextEditingController(text: '0.00');
  final _tollsCtrl = TextEditingController(text: '0.00');
  final _otherCtrl = TextEditingController(text: '0.00');
  final _notesCtrl = TextEditingController();

  DateTime _tripDate = DateTime.now();
  int _passengerCount = 2;
  bool _loading = false;

  double get _total {
    final fuel = double.tryParse(_fuelCtrl.text) ?? 0;
    final tolls = double.tryParse(_tollsCtrl.text) ?? 0;
    final other = double.tryParse(_otherCtrl.text) ?? 0;
    return fuel + tolls + other;
  }

  double get _perPerson => _passengerCount > 0 ? _total / (_passengerCount + 1) : _total;

  @override
  void dispose() {
    _fuelCtrl.dispose();
    _tollsCtrl.dispose();
    _otherCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _tripDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _tripDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final profile = context.read<AuthProvider>().profile;
    if (profile == null) return;

    setState(() => _loading = true);

    final cost = TripCost(
      id: '',
      groupId: widget.groupId,
      driverId: profile.id,
      totalCost: _total,
      fuelCost: double.tryParse(_fuelCtrl.text) ?? 0,
      tollsCost: double.tryParse(_tollsCtrl.text) ?? 0,
      otherCost: double.tryParse(_otherCtrl.text) ?? 0,
      passengerCount: _passengerCount,
      notes: _notesCtrl.text.trim(),
      tripDate: _tripDate,
      createdAt: DateTime.now(),
    );

    try {
      await SupabaseService.recordTripCost(cost);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Trip cost recorded and shared with passengers!'), backgroundColor: AppColors.success),
        );
        context.go('/groups/${widget.groupId}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('d MMM yyyy');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Record trip cost'),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/groups/${widget.groupId}')),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Cost summary card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [AppColors.primary, AppColors.primary.withValues(alpha: 0.7)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Total trip cost', style: TextStyle(color: Colors.white70, fontSize: 13)),
                            ListenableBuilder(
                              listenable: Listenable.merge([_fuelCtrl, _tollsCtrl, _otherCtrl]),
                              builder: (_, __) => Text(
                                'R${_total.toStringAsFixed(2)}',
                                style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text('Per person', style: TextStyle(color: Colors.white70, fontSize: 13)),
                            ListenableBuilder(
                              listenable: Listenable.merge([_fuelCtrl, _tollsCtrl, _otherCtrl]),
                              builder: (_, __) => Text(
                                'R${_perPerson.toStringAsFixed(2)}',
                                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Date
              Text('Trip date', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _pickDate,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.textSecondary.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined, color: AppColors.primary, size: 18),
                      const SizedBox(width: 12),
                      Text(fmt.format(_tripDate), style: Theme.of(context).textTheme.bodyLarge),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Costs
              Text('Costs', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              _CostField(controller: _fuelCtrl, label: 'Fuel (R)', icon: Icons.local_gas_station_outlined),
              const SizedBox(height: 12),
              _CostField(controller: _tollsCtrl, label: 'Tolls (R)', icon: Icons.toll_outlined),
              const SizedBox(height: 12),
              _CostField(controller: _otherCtrl, label: 'Other (R)', icon: Icons.more_horiz),
              const SizedBox(height: 24),

              // Passenger count
              Text('Number of passengers (excluding you)', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              Row(
                children: [1, 2, 3, 4].map((n) {
                  final sel = _passengerCount == n;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: GestureDetector(
                        onTap: () => setState(() => _passengerCount = n),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: sel ? AppColors.primary : AppColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: sel ? AppColors.primary : AppColors.textSecondary.withValues(alpha: 0.2)),
                          ),
                          child: Text('$n', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, color: sel ? Colors.white : AppColors.textPrimary)),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),

              // Notes
              TextFormField(
                controller: _notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  hintText: 'e.g. E-toll refill included',
                  prefixIcon: Icon(Icons.notes_outlined),
                ),
              ),
              const SizedBox(height: 40),
              ElevatedButton.icon(
                onPressed: _loading ? null : _save,
                icon: _loading
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.send_outlined),
                label: const Text('Record & share with passengers'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CostField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  const _CostField({required this.controller, required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
      validator: (v) {
        if (v == null || v.isEmpty) return null;
        if (double.tryParse(v) == null) return 'Enter a valid amount';
        return null;
      },
    );
  }
}
