import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/ride_request.dart';
import '../services/supabase_service.dart';

class TripRequestsProvider extends ChangeNotifier {
  List<RideRequest> _pendingRequests = [];
  bool _loading = false;
  String? _error;
  String? _subscribedTripId;
  RealtimeChannel? _channel;

  List<RideRequest> get pendingRequests => _pendingRequests;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> loadPendingRequestsForTrip(String tripId) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _pendingRequests = await SupabaseService.getPendingRequestsForTrip(tripId);
    } catch (e) {
      _error = e.toString();
      _pendingRequests = [];
    } finally {
      _loading = false;
      notifyListeners();
    }
    _subscribeToTrip(tripId);
  }

  void _subscribeToTrip(String tripId) {
    if (_subscribedTripId == tripId) return;
    _channel?.unsubscribe();
    _subscribedTripId = tripId;
    _channel = Supabase.instance.client
        .channel('trip_requests:$tripId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'trip_requests',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'trip_id', value: tripId),
          callback: (payload) async {
            // Re-fetch from DB to get joined profile data
            final newRequests = await SupabaseService.getPendingRequestsForTrip(tripId);
            _pendingRequests = newRequests;
            notifyListeners();
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'trip_requests',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'trip_id', value: tripId),
          callback: (payload) {
            final updated = RideRequest.fromMap(payload.newRecord);
            final idx = _pendingRequests.indexWhere((r) => r.id == updated.id);
            if (updated.status != RequestStatus.pending) {
              _pendingRequests.removeWhere((r) => r.id == updated.id);
            } else if (idx >= 0) {
              _pendingRequests[idx] = updated;
            }
            notifyListeners();
          },
        )
        .subscribe();
  }

  @override
  void dispose() {
    _channel?.unsubscribe();
    super.dispose();
  }

  Future<bool> approveRequest(String requestId, String tripId) async {
    try {
      final req = _pendingRequests.firstWhere((r) => r.id == requestId, orElse: () => throw Exception('not found'));
      await SupabaseService.respondToTripRequest(requestId, 'accepted');
      await SupabaseService.incrementRideStats(req.passengerId);
      await SupabaseService.sendNotification(
        req.passengerId,
        title: 'Ride request accepted! 🎉',
        body: 'Your pickup request has been approved. You\'re in the lift club!',
        type: 'success',
        link: '/passenger/my-requests',
      );
      _pendingRequests.removeWhere((r) => r.id == requestId);
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    }
  }

  Future<bool> declineRequest(String requestId) async {
    try {
      final req = _pendingRequests.firstWhere((r) => r.id == requestId, orElse: () => throw Exception('not found'));
      await SupabaseService.respondToTripRequest(requestId, 'declined');
      await SupabaseService.sendNotification(
        req.passengerId,
        title: 'Ride request declined',
        body: 'Unfortunately the driver couldn\'t accommodate your pickup. Try another trip.',
        type: 'warning',
        link: '/matches',
      );
      _pendingRequests.removeWhere((r) => r.id == requestId);
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    }
  }

  Future<bool> createRideRequest(String tripId, String passengerId, String pickupLocation, double? diversionKm) async {
    try {
      await SupabaseService.createTripRequest(tripId, passengerId, pickupLocation, diversionKm);
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    }
  }
}
