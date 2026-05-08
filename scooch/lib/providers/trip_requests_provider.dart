import 'package:flutter/foundation.dart';
import '../models/ride_request.dart';
import '../services/supabase_service.dart';

class TripRequestsProvider extends ChangeNotifier {
  List<RideRequest> _pendingRequests = [];
  bool _loading = false;
  String? _error;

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
  }

  Future<bool> approveRequest(String requestId, String tripId) async {
    try {
      await SupabaseService.respondToTripRequest(requestId, 'accepted');
      final idx = _pendingRequests.indexWhere((r) => r.id == requestId);
      if (idx >= 0) {
        _pendingRequests[idx] = _pendingRequests[idx].copyWith(
          status: RequestStatus.accepted,
          respondedAt: DateTime.now(),
        );
        notifyListeners();
      }
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    }
  }

  Future<bool> declineRequest(String requestId) async {
    try {
      await SupabaseService.respondToTripRequest(requestId, 'declined');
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
