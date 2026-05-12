import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../core/theme.dart';
import '../../models/trip_cost.dart';
import '../../models/user_profile.dart';
import '../../providers/auth_provider.dart';
import '../../services/supabase_service.dart';

class RecordCostScreen extends StatefulWidget {
  final String groupId;
  const RecordCostScreen({super.key, required this.groupId});

  @override
  State<RecordCostScreen> createState() => _RecordCostScreenState();
}

class _RecordCostScreenState extends State<RecordCostScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  // Auto-calc mode
  final _kmCtrl = TextEditingController();
  final _consumptionCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _tollsAutoCtrl = TextEditingController(text: '0.00');
  final _otherAutoCtrl = TextEditingController(text: '0.00');

  // Manual mode
  final _fuelManualCtrl = TextEditingController(text: '0.00');
  final _tollsManualCtrl = TextEditingController(text: '0.00');
  final _otherManualCtrl = TextEditingController(text: '0.00');

  final _notesCtrl = TextEditingController();
  DateTime _tripDate = DateTime.now();
  int _passengerCount = 2;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _tabs.addListener(() => setState(() {}));

    final profile = context.read<AuthProvider>().profile;
    if (profile != null) {
      _consumptionCtrl.text = (profile.fuelConsumption ?? 8.5).toStringAsFixed(1);
      _priceCtrl.text = (profile.fuelPricePerLitre ?? 22.00).toStringAsFixed(2);
    }

    for (final c in [_kmCtrl, _consumptionCtrl, _priceCtrl, _tollsAutoCtrl, _otherAutoCtrl,
                     _fuelManualCtrl, _tollsManualCtrl, _otherManualCtrl]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    for (final c in [_kmCtrl, _consumptionCtrl, _priceCtrl, _tollsAutoCtrl, _otherAutoCtrl,
                     _fuelManualCtrl, _tollsManualCtrl, _otherManualCtrl, _notesCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _isAutoMode => _tabs.index == 0;

  double get _autoFuelCost {
    final km = double.tryParse(_kmCtrl.text) ?? 0;
    final consumption = double.tryParse(_consumptionCtrl.text) ?? 8.5;
    final price = double.tryParse(_priceCtrl.text) ?? 22.0;
    return (km / 100) * consumption * price;
  }

  double get _total {
    if (_isAutoMode) {
      return _autoFuelCost
          + (double.tryParse(_tollsAutoCtrl.text) ?? 0)
          + (double.tryParse(_otherAutoCtrl.text) ?? 0);
    } else {
      return (double.tryParse(_fuelManualCtrl.text) ?? 0)
           + (double.tryParse(_tollsManualCtrl.text) ?? 0)
           + (double.tryParse(_otherManualCtrl.text) ?? 0);
    }
  }

  double get _perPerson => _passengerCount > 0 ? _total / (_passengerCount + 1) : _total;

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
    if (_isAutoMode && (_kmCtrl.text.isEmpty || double.tryParse(_kmCtrl.text) == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid trip distance'), backgroundColor: AppColors.warning),
      );
      return;
    }
    final profile = context.read<AuthProvider>().profile;
    if (profile == null) return;
    setState(() => _loading = true);

    final fuelCost = _isAutoMode ? _autoFuelCost : (double.tryParse(_fuelManualCtrl.text) ?? 0);
    final tollsCost = _isAutoMode ? (double.tryParse(_tollsAutoCtrl.text) ?? 0) : (double.tryParse(_tollsManualCtrl.text) ?? 0);
    final otherCost = _isAutoMode ? (double.tryParse(_otherAutoCtrl.text) ?? 0) : (double.tryParse(_otherManualCtrl.text) ?? 0);

    final cost = TripCost(
      id: '',
      groupId: widget.groupId,
      driverId: profile.id,
      totalCost: _total,
      fuelCost: fuelCost,
      tollsCost: tollsCost,
      otherCost: otherCost,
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
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<AuthProvider>().profile;
    final fmt = DateFormat('d MMM yyyy');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Record trip cost'),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/groups/${widget.groupId}')),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Live cost summary
            _CostSummaryCard(total: _total, perPerson: _perPerson),
            const SizedBox(height: 24),

            // Mode tabs
            Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(14),
              ),
              child: TabBar(
                controller: _tabs,
                indicator: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(11),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                labelColor: Colors.white,
                unselectedLabelColor: AppColors.textSecondary,
                labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                dividerColor: Colors.transparent,
                tabs: const [
                  Tab(text: 'Calculate from km'),
                  Tab(text: 'Enter manually'),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Tab content
            if (_isAutoMode)
              _AutoCalcFields(
                kmCtrl: _kmCtrl,
                consumptionCtrl: _consumptionCtrl,
                priceCtrl: _priceCtrl,
                tollsCtrl: _tollsAutoCtrl,
                otherCtrl: _otherAutoCtrl,
                fuelCost: _autoFuelCost,
                profile: profile,
              )
            else
              _ManualFields(
                fuelCtrl: _fuelManualCtrl,
                tollsCtrl: _tollsManualCtrl,
                otherCtrl: _otherManualCtrl,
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
                      onTap: () { HapticFeedback.selectionClick(); setState(() => _passengerCount = n); },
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
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _loading ? null : _save,
                icon: _loading
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.send_outlined),
                label: const Text('Record & share with passengers'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Cost Summary Card ────────────────────────────────────────────────────────

class _CostSummaryCard extends StatelessWidget {
  final double total;
  final double perPerson;
  const _CostSummaryCard({required this.total, required this.perPerson});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E3A5F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Total trip cost', style: TextStyle(color: Colors.white54, fontSize: 12)),
                const SizedBox(height: 4),
                Text(
                  'R${total.toStringAsFixed(2)}',
                  style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          Container(width: 1, height: 44, color: Colors.white.withValues(alpha: 0.15)),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Per person', style: TextStyle(color: Colors.white54, fontSize: 12)),
                  const SizedBox(height: 4),
                  Text(
                    'R${perPerson.toStringAsFixed(2)}',
                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Auto-Calc Fields ─────────────────────────────────────────────────────────

class _AutoCalcFields extends StatelessWidget {
  final TextEditingController kmCtrl;
  final TextEditingController consumptionCtrl;
  final TextEditingController priceCtrl;
  final TextEditingController tollsCtrl;
  final TextEditingController otherCtrl;
  final double fuelCost;
  final UserProfile? profile;

  const _AutoCalcFields({
    required this.kmCtrl,
    required this.consumptionCtrl,
    required this.priceCtrl,
    required this.tollsCtrl,
    required this.otherCtrl,
    required this.fuelCost,
    required this.profile,
  });

  @override
  Widget build(BuildContext context) {
    final hasProfile = profile?.fuelConsumption != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Info banner if no vehicle profile yet
        if (!hasProfile)
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.warning.withValues(alpha: 0.25)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded, color: AppColors.warning, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Set your fuel consumption in Profile → Edit to pre-fill these values automatically.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),

        Text('Trip distance', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        TextField(
          controller: kmCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Total km (one way + detours)',
            prefixIcon: Icon(Icons.route_outlined),
            suffixText: 'km',
          ),
        ),
        const SizedBox(height: 16),

        Text('Fuel settings', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: consumptionCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Consumption',
                  suffixText: 'L/100km',
                  prefixIcon: Icon(Icons.local_gas_station_outlined),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: priceCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Fuel price',
                  prefixText: 'R',
                  suffixText: '/L',
                  prefixIcon: Icon(Icons.attach_money_outlined),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Calculated fuel cost chip
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.success.withValues(alpha: 0.25)),
          ),
          child: Row(
            children: [
              const Icon(Icons.calculate_outlined, color: AppColors.success, size: 18),
              const SizedBox(width: 10),
              Text(
                'Calculated fuel cost: ',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Text(
                'R${fuelCost.toStringAsFixed(2)}',
                style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.success, fontSize: 15),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        Text('Additional costs', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        _CostField(controller: tollsCtrl, label: 'Tolls (R)', icon: Icons.toll_outlined),
        const SizedBox(height: 12),
        _CostField(controller: otherCtrl, label: 'Other (R)', icon: Icons.more_horiz),
      ],
    );
  }
}

// ─── Manual Fields ────────────────────────────────────────────────────────────

class _ManualFields extends StatelessWidget {
  final TextEditingController fuelCtrl;
  final TextEditingController tollsCtrl;
  final TextEditingController otherCtrl;

  const _ManualFields({required this.fuelCtrl, required this.tollsCtrl, required this.otherCtrl});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Costs', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        _CostField(controller: fuelCtrl, label: 'Fuel (R)', icon: Icons.local_gas_station_outlined),
        const SizedBox(height: 12),
        _CostField(controller: tollsCtrl, label: 'Tolls (R)', icon: Icons.toll_outlined),
        const SizedBox(height: 12),
        _CostField(controller: otherCtrl, label: 'Other (R)', icon: Icons.more_horiz),
      ],
    );
  }
}

// ─── Cost Field ───────────────────────────────────────────────────────────────

class _CostField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  const _CostField({required this.controller, required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
    );
  }
}
