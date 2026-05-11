import 'dart:io';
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

    // Fetch anyone with a complementary role heading to the same general area
    final rows = await _client
        .from('profiles')
        .select()
        .neq('id', me.id)
        .or('role.eq.$complementaryRole,role.eq.Both')
        .ilike('destination', '%${_areaKeyword(me.destination)}%');

    final results = rows.map((r) {
      int score = 0;

      // Destination similarity (up to 40 pts)
      final theirDest = (r['destination'] as String? ?? '').toLowerCase();
      final myDest = me.destination.toLowerCase();
      if (theirDest == myDest) {
        score += 40;
      } else if (_fuzzyContains(theirDest, myDest)) {
        score += 25;
      }

      // Home area similarity (up to 35 pts)
      final theirHome = (r['home_area'] as String? ?? '').toLowerCase();
      final myHome = me.homeArea.toLowerCase();
      if (theirHome == myHome) {
        score += 35;
      } else if (_fuzzyContains(theirHome, myHome)) {
        score += 20;
      }

      // Departure time proximity (up to 25 pts)
      final theirTime = r['departure_time'] as String? ?? '';
      score += _timeProximityScore(me.departureTime, theirTime);

      return MatchResult.fromMap(r, score: score.clamp(0, 100));
    }).where((m) => m.matchScore >= 20).toList();

    results.sort((a, b) => b.matchScore.compareTo(a.matchScore));
    return results;
  }

  static String _areaKeyword(String area) {
    // Use first significant word for ilike query
    final words = area.trim().split(RegExp(r'\s+'));
    return words.firstWhere((w) => w.length > 2, orElse: () => area);
  }

  static bool _fuzzyContains(String a, String b) {
    final aWords = a.split(RegExp(r'\s+'));
    final bWords = b.split(RegExp(r'\s+'));
    return bWords.any((bw) => bw.length > 2 && aWords.any((aw) => aw.contains(bw) || bw.contains(aw)));
  }

  static int _timeProximityScore(String myTime, String theirTime) {
    try {
      final myMins = _toMinutes(myTime);
      final theirMins = _toMinutes(theirTime);
      final diff = (myMins - theirMins).abs();
      if (diff == 0) return 25;
      if (diff <= 15) return 20;
      if (diff <= 30) return 15;
      if (diff <= 60) return 8;
      return 0;
    } catch (_) {
      return 0;
    }
  }

  static int _toMinutes(String time) {
    final parts = time.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  // ── Ride Groups ───────────────────────────────────────────────────────────

  static Future<List<RideGroup>> getMyGroups(String userId) async {
    // Fetch groups where user is driver
    final driverRows = await _client
        .from('ride_groups')
        .select()
        .eq('driver_id', userId)
        .eq('is_active', true)
        .order('created_at', ascending: false);

    // Fetch group IDs where user is a member
    final memberRows = await _client
        .from('group_members')
        .select('group_id')
        .eq('user_id', userId);

    final memberGroupIds = memberRows.map((r) => r['group_id'] as String).toList();

    List<Map<String, dynamic>> memberGroups = [];
    if (memberGroupIds.isNotEmpty) {
      memberGroups = await _client
          .from('ride_groups')
          .select()
          .inFilter('id', memberGroupIds)
          .eq('is_active', true)
          .order('created_at', ascending: false);
    }

    // Merge, deduplicate by id
    final seen = <String>{};
    final all = <Map<String, dynamic>>[];
    for (final row in [...driverRows, ...memberGroups]) {
      final id = row['id'] as String;
      if (seen.add(id)) all.add(row);
    }
    return all.map(RideGroup.fromMap).toList();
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
    await incrementRideStats(userId);
  }

  // ── Ride Requests ─────────────────────────────────────────────────────────

  static Future<void> sendRideRequest(RideRequest request) async {
    await _client.from('ride_requests').insert(request.toMap());
  }

  static Future<List<RideRequest>> getPendingRequests(String driverId) async {
    final groupRows = await _client
        .from('ride_groups')
        .select('id')
        .eq('driver_id', driverId);
    final groupIds = groupRows.map((r) => r['id'] as String).toList();
    if (groupIds.isEmpty) return [];
    final rows = await _client
        .from('ride_requests')
        .select()
        .eq('status', 'pending')
        .inFilter('group_id', groupIds);
    return rows.map(RideRequest.fromMap).toList();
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

  static Future<String?> uploadAvatar(String userId, String filePath) async {
    final ext = filePath.split('.').last.toLowerCase();
    final storagePath = 'avatars/$userId.$ext';
    final bytes = await File(filePath).readAsBytes();
    await _client.storage.from('avatars').uploadBinary(
      storagePath,
      bytes,
      fileOptions: FileOptions(upsert: true, contentType: 'image/$ext'),
    );
    return _client.storage.from('avatars').getPublicUrl(storagePath);
  }

  static Future<void> incrementRideStats(String userId, {double fuelLitres = 0}) async {
    await _client.rpc('increment_ride_stats', params: {
      'uid': userId,
      'fuel_litres': fuelLitres,
    });
  }

  // ── Notifications ──────────────────────────────────────────────────────────

  static Future<void> sendNotification(String userId, {required String title, required String body, String type = 'info'}) async {
    await _client.from('notifications').insert({
      'user_id': userId,
      'title': title,
      'body': body,
      'type': type,
    });
  }

  static Future<List<Map<String, dynamic>>> getUnreadNotifications(String userId) async {
    return await _client
        .from('notifications')
        .select()
        .eq('user_id', userId)
        .eq('read', false)
        .order('created_at', ascending: false);
  }

  static Future<void> markAllNotificationsRead(String userId) async {
    await _client.from('notifications').update({'read': true}).eq('user_id', userId).eq('read', false);
  }

  // ── Passenger Requests ────────────────────────────────────────────────────

  static Future<List<Map<String, dynamic>>> getMyRideRequests(String passengerId) async {
    final rows = await _client
        .from('trip_requests')
        .select()
        .eq('passenger_id', passengerId)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  static Future<void> cancelRideRequest(String requestId) async {
    await _client.from('trip_requests').delete().eq('id', requestId);
  }

  // ── Activity Feed ──────────────────────────────────────────────────────────

  static Future<List<Map<String, dynamic>>> getActivityFeed(String userId) async {
    // Recent notifications as activity
    final notifs = await _client
        .from('notifications')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(10);
    return List<Map<String, dynamic>>.from(notifs);
  }

  // ── Trip Passengers ────────────────────────────────────────────────────────

  static Future<List<Map<String, dynamic>>> getTripPassengers(String tripId) async {
    final rows = await _client
        .from('trip_requests')
        .select()
        .eq('trip_id', tripId)
        .eq('status', 'accepted')
        .order('responded_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  // ── Driver Active Trips (for match → request flow) ────────────────────────

  static Future<List<Map<String, dynamic>>> getDriverActiveTrips(String driverId) async {
    final rows = await _client
        .from('trips')
        .select()
        .eq('driver_id', driverId)
        .eq('is_active', true)
        .order('departure_time', ascending: true);
    return List<Map<String, dynamic>>.from(rows);
  }

  // ── Suggested Groups (for browse) ──────────────────────────────────────────

  static Future<List<RideGroup>> getSuggestedGroups(UserProfile profile) async {
    final destRows = await _client
        .from('ride_groups')
        .select()
        .eq('is_active', true)
        .ilike('destination', '%${_areaKeyword(profile.destination)}%')
        .order('current_members', ascending: false)
        .limit(10);

    final homeRows = await _client
        .from('ride_groups')
        .select()
        .eq('is_active', true)
        .ilike('home_area', '%${_areaKeyword(profile.homeArea)}%')
        .order('current_members', ascending: false)
        .limit(5);

    final seen = <String>{};
    final all = <Map<String, dynamic>>[];
    for (final row in [...destRows, ...homeRows]) {
      final id = row['id'] as String;
      if (seen.add(id)) all.add(row);
    }
    return all.map(RideGroup.fromMap).toList();
  }
}
