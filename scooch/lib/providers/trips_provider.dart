import 'package:flutter/foundation.dart';
import '../models/trip.dart';
import '../services/trip_service.dart';

class TripsProvider extends ChangeNotifier {
  List<Trip> _trips = [];
  bool _loading = false;
  String? _error;

  List<Trip> get trips => _trips;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> loadDriverTrips(String driverId) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _trips = await TripService.getDriverTrips(driverId);
    } catch (e) {
      _error = e.toString();
      _trips = [];
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<Trip?> getTripById(String tripId) async {
    return await TripService.getTripById(tripId);
  }

  Future<bool> createTrip(Trip trip) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final created = await TripService.createTrip(trip);
      _trips.insert(0, created);
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> updateTrip(Trip trip) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final updated = await TripService.updateTrip(trip);
      final idx = _trips.indexWhere((t) => t.id == trip.id);
      if (idx >= 0) {
        _trips[idx] = updated;
      }
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> deleteTrip(String tripId) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await TripService.deleteTrip(tripId);
      _trips.removeWhere((t) => t.id == tripId);
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> toggleTripActive(String tripId, bool isActive) async {
    try {
      await TripService.toggleTripActive(tripId, isActive);
      final idx = _trips.indexWhere((t) => t.id == tripId);
      if (idx >= 0) {
        _trips[idx] = _trips[idx].copyWith(isActive: isActive);
        notifyListeners();
      }
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    }
  }
}
