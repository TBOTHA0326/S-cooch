import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../models/trip.dart';
import '../../providers/trips_provider.dart';
import '../driver/trip_planner_steps/step1_basics.dart';
import '../driver/trip_planner_steps/step2_schedule.dart';
import '../driver/trip_planner_steps/step3_vehicle.dart';
import '../driver/trip_planner_steps/step4_costs.dart';
import '../driver/trip_planner_steps/step5_review.dart';

class EditTripScreen extends StatefulWidget {
  final String tripId;
  const EditTripScreen({required this.tripId, super.key});

  @override
  State<EditTripScreen> createState() => _EditTripScreenState();
}

class _EditTripScreenState extends State<EditTripScreen> {
  int _currentStep = 0;
  late Trip _trip;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadTrip();
  }

  Future<void> _loadTrip() async {
    try {
      final trip = await context.read<TripsProvider>().getTripById(widget.tripId);
      if (mounted) {
        setState(() {
          _trip = trip!;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  void _updateTrip(Trip updatedTrip) {
    setState(() => _trip = updatedTrip);
  }

  Future<void> _saveTrip() async {
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final success = await context.read<TripsProvider>().updateTrip(_trip);
      if (!mounted) return;
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Trip updated!'), duration: Duration(seconds: 2)),
        );
        context.go('/driver/trip/${_trip.id}/analytics');
      } else {
        setState(() => _error = 'Failed to save trip');
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _saving = false);
    }
  }

  void _nextStep() {
    if (_currentStep < 4) {
      setState(() => _currentStep++);
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit Trip')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null && _loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit Trip')),
        body: Center(child: Text('Error: $_error')),
      );
    }

    final steps = [
      Step1Basics(trip: _trip, onUpdate: _updateTrip),
      Step2Schedule(trip: _trip, onUpdate: _updateTrip),
      Step3Vehicle(trip: _trip, onUpdate: _updateTrip),
      Step4Costs(trip: _trip, onUpdate: _updateTrip),
      Step5Review(trip: _trip),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Trip'),
        centerTitle: true,
        elevation: 0,
      ),
      body: Column(
        children: [
          _StepIndicator(currentStep: _currentStep, totalSteps: steps.length),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  steps[_currentStep],
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                        ),
                        child: Text(_error!, style: TextStyle(color: AppColors.error, fontSize: 12)),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                if (_currentStep > 0)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving ? null : _prevStep,
                      child: const Text('Back'),
                    ),
                  ),
                if (_currentStep > 0) const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _saving ? null : (_currentStep == 4 ? _saveTrip : _nextStep),
                    child: _saving
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : Text(_currentStep == 4 ? 'Save Changes' : 'Next'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StepIndicator extends StatelessWidget {
  final int currentStep;
  final int totalSteps;

  const _StepIndicator({required this.currentStep, required this.totalSteps});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        children: [
          Row(
            children: List.generate(
              totalSteps,
              (i) => Expanded(
                child: Column(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: i <= currentStep ? AppColors.primary : AppColors.surface,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: i <= currentStep ? AppColors.primary : AppColors.textSecondary.withValues(alpha: 0.3),
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          '${i + 1}',
                          style: TextStyle(
                            color: i <= currentStep ? Colors.white : AppColors.textSecondary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    if (i < totalSteps - 1)
                      Expanded(
                        child: Container(
                          height: 2,
                          color: i < currentStep ? AppColors.primary : AppColors.textSecondary.withValues(alpha: 0.2),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Step ${currentStep + 1} of $totalSteps',
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}
