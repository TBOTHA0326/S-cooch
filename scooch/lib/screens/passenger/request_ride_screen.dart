import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../models/trip.dart';
import '../../providers/auth_provider.dart';
import '../../providers/trip_requests_provider.dart';
import '../../services/google_maps_service.dart';

class RequestRideScreen extends StatefulWidget {
  final Trip trip;
  const RequestRideScreen({required this.trip, super.key});

  @override
  State<RequestRideScreen> createState() => _RequestRideScreenState();
}

class _RequestRideScreenState extends State<RequestRideScreen> {
  late TextEditingController _pickupCtrl;
  bool _calculatingDiversion = false;
  double? _diversionKm;
  String? _diversionError;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _pickupCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _pickupCtrl.dispose();
    super.dispose();
  }

  Future<void> _calculateDiversion() async {
    if (_pickupCtrl.text.isEmpty) return;

    setState(() {
      _calculatingDiversion = true;
      _diversionError = null;
      _diversionKm = null;
    });

    try {
      final result = await GoogleMapsService.getDistance(_pickupCtrl.text, widget.trip.homeArea);
      if (!mounted) return;
      setState(() {
        _diversionKm = (result['distance_km'] as int).toDouble();
        _calculatingDiversion = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _diversionError = e.toString().replaceAll('Exception: ', '');
        _calculatingDiversion = false;
      });
    }
  }

  Future<void> _submitRequest() async {
    if (_pickupCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your pickup location')),
      );
      return;
    }

    setState(() => _submitting = true);

    try {
      final auth = context.read<AuthProvider>();
      final success = await context.read<TripRequestsProvider>().createRideRequest(
            widget.trip.id,
            auth.profile?.id ?? '',
            _pickupCtrl.text,
            _diversionKm,
          );

      if (!mounted) return;
      setState(() => _submitting = false);

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Request sent! Driver will review shortly.')),
        );
        Future.delayed(const Duration(milliseconds: 1500), () {
          if (mounted) context.go('/home');
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to send request')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Request Ride'),
        centerTitle: true,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Trip Details', style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 12),
                    Text(widget.trip.name, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.location_on_outlined, color: AppColors.primary, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${widget.trip.homeArea} → ${widget.trip.destination}',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.schedule, color: AppColors.primary, size: 16),
                        const SizedBox(width: 8),
                        Text(
                          '${widget.trip.departureTime} - ${widget.trip.returnTime}',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.attach_money, color: AppColors.accent, size: 16),
                        const SizedBox(width: 8),
                        Text(
                          'R${(widget.trip.totalCost / (widget.trip.maxPassengers + 1)).toStringAsFixed(2)}/person',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text('Your Pickup Location', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              TextFormField(
                controller: _pickupCtrl,
                decoration: const InputDecoration(
                  labelText: 'Where will we pick you up?',
                  hintText: 'e.g., "Sandton City Shopping Centre"',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
                onChanged: (_) => setState(() => _diversionKm = null),
              ),
              const SizedBox(height: 12),
              if (_pickupCtrl.text.isNotEmpty)
                ElevatedButton.icon(
                  onPressed: _calculatingDiversion ? null : _calculateDiversion,
                  icon: _calculatingDiversion
                      ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.route),
                  label: Text(_calculatingDiversion ? 'Calculating...' : 'Calculate Diversion'),
                ),
              const SizedBox(height: 12),
              if (_diversionKm != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle_outline, color: AppColors.success, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Diversion from route: +${_diversionKm!.toStringAsFixed(1)} km',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(color: AppColors.success, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Driver will see this and decide if it works for them.',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(color: AppColors.success, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              if (_diversionError != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(top: 12),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: AppColors.error, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _diversionError!,
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.error),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submitting ? null : _submitRequest,
                  child: _submitting
                      ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Send Request'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
