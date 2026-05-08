import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/trip.dart';

class TripService {
  static final _supabase = Supabase.instance.client;

  static Future<List<Trip>> getDriverTrips(String driverId) async {
    try {
      final data = await _supabase
          .from('trips')
          .select()
          .eq('driver_id', driverId)
          .order('created_at', ascending: false);

      return (data as List).map((e) => Trip.fromMap(Map<String, dynamic>.from(e))).toList();
    } catch (e) {
      throw Exception('Failed to load trips: $e');
    }
  }

  static Future<Trip?> getTripById(String tripId) async {
    try {
      final data = await _supabase
          .from('trips')
          .select()
          .eq('id', tripId)
          .single();

      return Trip.fromMap(Map<String, dynamic>.from(data));
    } catch (e) {
      return null;
    }
  }

  static Future<Trip> createTrip(Trip trip) async {
    try {
      final tripMap = trip.toMap();
      tripMap.remove('id');

      final data = await _supabase
          .from('trips')
          .insert(tripMap)
          .select()
          .single();

      return Trip.fromMap(Map<String, dynamic>.from(data));
    } catch (e) {
      throw Exception('Failed to create trip: $e');
    }
  }

  static Future<Trip> updateTrip(Trip trip) async {
    try {
      final tripMap = trip.toMap();
      tripMap.remove('created_at');

      final data = await _supabase
          .from('trips')
          .update(tripMap)
          .eq('id', trip.id)
          .select()
          .single();

      return Trip.fromMap(Map<String, dynamic>.from(data));
    } catch (e) {
      throw Exception('Failed to update trip: $e');
    }
  }

  static Future<void> deleteTrip(String tripId) async {
    try {
      await _supabase
          .from('trips')
          .delete()
          .eq('id', tripId);
    } catch (e) {
      throw Exception('Failed to delete trip: $e');
    }
  }

  static Future<void> toggleTripActive(String tripId, bool isActive) async {
    try {
      await _supabase
          .from('trips')
          .update({'is_active': isActive})
          .eq('id', tripId);
    } catch (e) {
      throw Exception('Failed to update trip status: $e');
    }
  }
}
