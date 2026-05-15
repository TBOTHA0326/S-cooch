import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../models/trip.dart';
import '../../providers/auth_provider.dart';
import '../../providers/trips_provider.dart';
import 'trip_planner_steps/step1_basics.dart';
import 'trip_planner_steps/step2_schedule.dart';
import 'trip_planner_steps/step3_vehicle.dart';
import 'trip_planner_steps/step4_costs.dart';
import 'trip_planner_steps/step5_review.dart';

class TripPlannerScreen extends StatefulWidget {
  final String? tripId;
  const TripPlannerScreen({this.tripId, super.key});

  @override
  State<TripPlannerScreen> createState() => _TripPlannerScreenState();
}

class _TripPlannerScreenState extends State<TripPlannerScreen> {
  int _currentStep = 0;
  bool _loading = false;
  String? _error;

  late Trip _trip;

  @override
  void initState() {
    super.initState();
    _initializeTrip();
  }

  void _initializeTrip() {
    final auth = context.read<AuthProvider>();
    final driverId = auth.profile?.id ?? '';
    final now = DateTime.now();
    _trip = Trip(
      id: '',
      driverId: driverId,
      name: '',
      homeArea: '',
      destination: '',
      schedule: 'daily',
      departureTime: '07:00',
      returnTime: '17:00',
      startDate: now,
      fuelCost: 0,
      tollsCost: 0,
      otherCost: 0,
      totalCost: 0,
      maxPassengers: 3,
      isActive: true,
      createdAt: now,
    );
  }

  void _updateTrip(Trip updatedTrip) {
    setState(() => _trip = updatedTrip);
  }

  Future<void> _submitTrip() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final trips = context.read<TripsProvider>();
      final success = await trips.createTrip(_trip);
      if (!mounted) return;
      if (success) {
        context.go('/driver/trips');
      } else {
        setState(() => _error = trips.error ?? 'Failed to create trip');
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _loading = false);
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
    final steps = [
      Step1Basics(trip: _trip, onUpdate: _updateTrip),
      Step2Schedule(trip: _trip, onUpdate: _updateTrip),
      Step3Vehicle(trip: _trip, onUpdate: _updateTrip),
      Step4Costs(trip: _trip, onUpdate: _updateTrip),
      Step5Review(trip: _trip),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Trip'),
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
                      onPressed: _loading ? null : _prevStep,
                      child: const Text('Back'),
                    ),
                  ),
                if (_currentStep > 0) const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _loading ? null : (_currentStep == 4 ? _submitTrip : _nextStep),
                    child: _loading
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : Text(_currentStep == 4 ? 'Create Trip' : 'Next'),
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

  static const _labels = ['Route', 'Schedule', 'Vehicle', 'Costs', 'Review'];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Circles connected by horizontal lines — Expanded only in this top-level Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (int i = 0; i < totalSteps; i++) ...[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: i <= currentStep ? AppColors.primary : AppColors.surfaceVariant,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: i <= currentStep ? AppColors.primary : AppColors.divider,
                      width: i == currentStep ? 2.5 : 1.5,
                    ),
                    boxShadow: i == currentStep
                        ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 2))]
                        : null,
                  ),
                  child: Center(
                    child: i < currentStep
                        ? const Icon(Icons.check_rounded, color: Colors.white, size: 16)
                        : Text(
                            '${i + 1}',
                            style: TextStyle(
                              color: i == currentStep ? Colors.white : AppColors.textTertiary,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                  ),
                ),
                if (i < totalSteps - 1)
                  Expanded(
                    child: Container(
                      height: 2,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: i < currentStep ? AppColors.primary : AppColors.divider,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _labels[currentStep.clamp(0, _labels.length - 1)],
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Step ${currentStep + 1} of $totalSteps',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
