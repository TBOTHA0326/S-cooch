import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_profile.dart';
import '../models/ride_group.dart';
import '../models/ride_request.dart';
import '../models/trip_cost.dart';
import '../models/match_result.dart';

class SupabaseService {
  static final _client = Supabase.instance.client;

  static User? get currentUser => _client.auth.currentUser;
  static bool get isAuthenticated => currentUser != null;

  // ── Auth ──────────────────────────────────────────────────────────────────

  static Future<AuthResponse> signUp(String email, String password) {
    return _client.auth.signUp(email: email, password: password);
  }

  static Future<AuthResponse> signIn(String email, String password) {
    return _client.auth.signInWithPassword(email: email, password: password);
  }

  static Future<void> signOut() => _client.auth.signOut();

  static Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  // ── Profile ───────────────────────────────────────────────────────────────

  static Future<UserProfile?> getProfile(String userId) async {
    final data = await _client.from('profiles').select().eq('id', userId).maybeSingle();
    if (data == null) return null;
    return UserProfile.fromMap(data);
  }

  static Future<void> upsertProfile(UserProfile profile) async {
    await _client.from('profiles').upsert(profile.toMap());
  }

  static Future<void> updateMood(String userId, String mood) async {
    await _client.from('profiles').update({'current_mood': mood}).eq('id', userId);
  }

  // ── Matching ──────────────────────────────────────────────────────────────

  static Future<List<MatchResult>> findMatches(UserProfile me) async {
    final complementaryRole = me.role == 'Driver' ? 'Passenger' : 'Driver';

    final rows = await _client
        .from('profiles')
        .select()
        .neq('id', me.id)
        .or('role.eq.$complementaryRole,role.eq.Both')
        .eq('destination', me.destination);

    final results = rows.map((r) {
      int score = 0;
      if ((r['home_area'] as String?)?.toLowerCase() == me.homeArea.toLowerCase()) score += 50;
      if ((r['departure_time'] as String?) == me.departureTime) score += 30;
      if ((r['destination'] as String?)?.toLowerCase() == me.destination.toLowerCase()) score += 20;
      return MatchResult.fromMap(r, score: score);
    }).toList();

    results.sort((a, b) => b.matchScore.compareTo(a.matchScore));
    return results;
  }

  // ── Ride Groups ───────────────────────────────────────────────────────────

  static Future<List<RideGroup>> getMyGroups(String userId) async {
    final rows = await _client
        .from('ride_groups')
        .select()
        .or('driver_id.eq.$userId,id.in.(${await _getMemberGroupIds(userId)})')
        .eq('is_active', true)
        .order('created_at', ascending: false);
    return rows.map(RideGroup.fromMap).toList();
  }

  static Future<String> _getMemberGroupIds(String userId) async {
    final rows = await _client.from('group_members').select('group_id').eq('user_id', userId);
    if (rows.isEmpty) return "'none'";
    return rows.map((r) => "'${r['group_id']}'").join(',');
  }

  static Future<List<RideGroup>> searchGroups({
    required String destination,
    String? homeArea,
  }) async {
    var query = _client.from('ride_groups').select().eq('is_active', true).ilike('destination', '%$destination%');
    if (homeArea != null && homeArea.isNotEmpty) {
      query = query.ilike('home_area', '%$homeArea%');
    }
    final rows = await query.order('created_at', ascending: false);
    return rows.map(RideGroup.fromMap).toList();
  }

  static Future<String> createGroup(RideGroup group) async {
    final result = await _client.from('ride_groups').insert(group.toMap()).select().single();
    return result['id'] as String;
  }

  static Future<void> joinGroup(String groupId, String userId) async {
    await _client.from('group_members').insert({'group_id': groupId, 'user_id': userId});
    await _client.rpc('increment_group_members', params: {'gid': groupId});
  }

  // ── Ride Requests ─────────────────────────────────────────────────────────

  static Future<void> sendRideRequest(RideRequest request) async {
    await _client.from('ride_requests').insert(request.toMap());
  }

  static Future<List<RideRequest>> getPendingRequests(String driverId) async {
    final rows = await _client
        .from('ride_requests')
        .select()
        .eq('status', 'pending')
        .inFilter('group_id', await _getDriverGroupIds(driverId));
    return rows.map(RideRequest.fromMap).toList();
  }

  static Future<List<String>> _getDriverGroupIds(String driverId) async {
    final rows = await _client.from('ride_groups').select('id').eq('driver_id', driverId);
    return rows.map((r) => r['id'] as String).toList();
  }

  static Future<void> respondToRequest(String requestId, RequestStatus status) async {
    await _client.from('ride_requests').update({'status': status.name}).eq('id', requestId);
  }

  // ── Trip Costs ────────────────────────────────────────────────────────────

  static Future<String> recordTripCost(TripCost cost) async {
    final result = await _client.from('trip_costs').insert(cost.toMap()).select().single();
    return result['id'] as String;
  }

  static Future<List<TripCost>> getGroupCosts(String groupId) async {
    final rows = await _client
        .from('trip_costs')
        .select()
        .eq('group_id', groupId)
        .order('trip_date', ascending: false);
    return rows.map(TripCost.fromMap).toList();
  }

  static Future<List<PassengerPayment>> getTripPayments(String tripCostId) async {
    final rows = await _client.from('passenger_payments').select().eq('trip_cost_id', tripCostId);
    return rows.map(PassengerPayment.fromMap).toList();
  }

  static Future<void> markPaymentPaid(String paymentId) async {
    await _client.from('passenger_payments').update({
      'status': 'paid',
      'paid_at': DateTime.now().toIso8601String(),
    }).eq('id', paymentId);
  }

  // ── Trip Requests (Diversions) ────────────────────────────────────────────

  static Future<void> createTripRequest(String tripId, String passengerId, String pickupLocation, double? diversionKm) async {
    await _client.from('trip_requests').insert({
      'trip_id': tripId,
      'passenger_id': passengerId,
      'pickup_location': pickupLocation,
      'pickup_diversion_km': diversionKm,
      'status': 'pending',
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  static Future<List<RideRequest>> getPendingRequestsForTrip(String tripId) async {
    final rows = await _client
        .from('trip_requests')
        .select()
        .eq('trip_id', tripId)
        .eq('status', 'pending')
        .order('created_at', ascending: false);
    return rows.map(RideRequest.fromMap).toList();
  }

  static Future<void> respondToTripRequest(String requestId, String status) async {
    await _client.from('trip_requests').update({
      'status': status,
      'responded_at': DateTime.now().toIso8601String(),
    }).eq('id', requestId);
  }
}
