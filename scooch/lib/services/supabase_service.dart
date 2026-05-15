import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_profile.dart';
import '../models/ride_group.dart';
import '../models/ride_request.dart';
import '../models/trip_cost.dart';
import '../models/match_result.dart';
import '../models/passenger_post.dart';
import '../models/community_group.dart';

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

  static Future<RideGroup?> getGroupById(String groupId) async {
    final data = await _client.from('ride_groups').select().eq('id', groupId).maybeSingle();
    if (data == null) return null;
    final memberRows = await _client.from('group_members').select('id').eq('group_id', groupId);
    data['current_members'] = memberRows.length + 1; // passengers + driver
    return RideGroup.fromMap(data);
  }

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

    // Patch each group with the real member count from group_members
    if (all.isNotEmpty) {
      final groupIds = all.map((r) => r['id'] as String).toList();
      final passengerRows = await _client
          .from('group_members')
          .select('group_id')
          .inFilter('group_id', groupIds);
      final countMap = <String, int>{};
      for (final r in passengerRows) {
        final gid = r['group_id'] as String;
        countMap[gid] = (countMap[gid] ?? 0) + 1;
      }
      for (final row in all) {
        row['current_members'] = (countMap[row['id'] as String] ?? 0) + 1; // passengers + driver
      }
    }

    return all.map(RideGroup.fromMap).toList();
  }

  static Future<List<RideGroup>> searchGroups({required String query, String? excludeUserId}) async {
    final term = query.trim();
    var q = _client
        .from('ride_groups')
        .select()
        .eq('is_active', true)
        .or('name.ilike.%$term%,destination.ilike.%$term%,home_area.ilike.%$term%');
    if (excludeUserId != null) {
      q = q.neq('driver_id', excludeUserId);
    }
    final rows = await q.order('created_at', ascending: false);
    if (rows.isNotEmpty) {
      final groupIds = rows.map((r) => r['id'] as String).toList();
      final passengerRows = await _client
          .from('group_members')
          .select('group_id')
          .inFilter('group_id', groupIds);
      final countMap = <String, int>{};
      for (final r in passengerRows) {
        final gid = r['group_id'] as String;
        countMap[gid] = (countMap[gid] ?? 0) + 1;
      }
      for (final row in rows) {
        row['current_members'] = (countMap[row['id'] as String] ?? 0) + 1;
      }
    }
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

  static Future<List<Map<String, dynamic>>> getGroupMembers(String groupId) async {
    final rows = await _client
        .from('group_members')
        .select('user_id, profiles!user_id(id, display_name, nickname, avatar_url, role)')
        .eq('group_id', groupId);
    return List<Map<String, dynamic>>.from(rows);
  }

  // ── Group Join Requests (approval flow) ──────────────────────────────────

  static Future<void> sendGroupJoinRequest(String groupId, String passengerId, String passengerName, {String pickupAddress = ''}) async {
    await _client.from('ride_requests').upsert({
      'group_id': groupId,
      'passenger_id': passengerId,
      'passenger_name': passengerName,
      'status': 'pending',
      if (pickupAddress.isNotEmpty) 'pickup_address': pickupAddress,
    }, onConflict: 'group_id,passenger_id');
  }

  static Future<String?> getPassengerGroupRequestStatus(String groupId, String userId) async {
    final row = await _client
        .from('ride_requests')
        .select('status')
        .eq('group_id', groupId)
        .eq('passenger_id', userId)
        .maybeSingle();
    return row?['status'] as String?;
  }

  static Future<List<Map<String, dynamic>>> getPendingGroupRequests(String driverId) async {
    final groupRows = await _client
        .from('ride_groups')
        .select('id')
        .eq('driver_id', driverId);
    final groupIds = groupRows.map((r) => r['id'] as String).toList();
    if (groupIds.isEmpty) return [];
    final rows = await _client
        .from('ride_requests')
        .select('*, profiles!passenger_id(display_name, nickname, avatar_url)')
        .eq('status', 'pending')
        .inFilter('group_id', groupIds)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  static Future<List<Map<String, dynamic>>> getPendingGroupRequestsForGroup(String groupId) async {
    final rows = await _client
        .from('ride_requests')
        .select('*, profiles!passenger_id(display_name, nickname, avatar_url)')
        .eq('group_id', groupId)
        .eq('status', 'pending')
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  static Future<void> respondToGroupRequest(
    String requestId,
    String status, {
    String? groupId,
    String? passengerId,
  }) async {
    await _client.from('ride_requests').update({'status': status}).eq('id', requestId);
    if (status == 'accepted' && groupId != null && passengerId != null) {
      try {
        await _client.from('group_members').insert({'group_id': groupId, 'user_id': passengerId});
        await _client.rpc('increment_group_members', params: {'gid': groupId});
        await incrementRideStats(passengerId);
      } catch (_) {}
    }
  }

  // ── Ride Requests (legacy) ────────────────────────────────────────────────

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
    // Join profiles to get passenger name and avatar
    final rows = await _client
        .from('trip_requests')
        .select('*, profiles!passenger_id(display_name, nickname, avatar_url)')
        .eq('trip_id', tripId)
        .eq('status', 'pending')
        .order('created_at', ascending: false);

    return rows.map((row) {
      final profile = row['profiles'] as Map<String, dynamic>?;
      return RideRequest.fromMap({
        ...row,
        'passenger_name': profile?['display_name'] as String?,
        'passenger_nickname': profile?['nickname'] as String?,
        'passenger_avatar_url': profile?['avatar_url'] as String?,
      });
    }).toList();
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

  // ── Notifications ─────────────────────────────────────────────────────────

  static Future<void> sendNotification(String userId, {required String title, required String body, String type = 'info', String? link}) async {
    await _client.from('notifications').insert({
      'user_id': userId,
      'title': title,
      'body': body,
      'type': type,
      if (link != null) 'link': link,
    });
  }

  static Future<List<Map<String, dynamic>>> getRecentNotifications(String userId) async {
    return await _client
        .from('notifications')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(30);
  }

  static Future<void> markNotificationRead(String notifId) async {
    await _client.from('notifications').update({'read': true}).eq('id', notifId);
  }

  static Future<void> markAllNotificationsRead(String userId) async {
    await _client.from('notifications').update({'read': true}).eq('user_id', userId).eq('read', false);
  }

  // ── Passenger Requests ────────────────────────────────────────────────────

  static Future<List<Map<String, dynamic>>> getMyRideRequests(String passengerId) async {
    // Join trips to show route context
    final rows = await _client
        .from('trip_requests')
        .select('*, trips!trip_id(name, home_area, destination, departure_time)')
        .eq('passenger_id', passengerId)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  static Future<void> cancelRideRequest(String requestId) async {
    await _client.from('trip_requests').delete().eq('id', requestId);
  }

  // ── Passenger Posts ───────────────────────────────────────────────────────

  static Future<String> createPassengerPost(PassengerPost post) async {
    final result = await _client.from('passenger_posts').insert(post.toInsertMap()).select().single();
    return result['id'] as String;
  }

  static Future<List<PassengerPost>> getPassengerPosts({String? excludeUserId, String? nearArea, String? nearDestination}) async {
    var q = _client
        .from('passenger_posts')
        .select('*, profiles!passenger_id(display_name, nickname, avatar_url)')
        .eq('is_active', true);

    if (excludeUserId != null) q = q.neq('passenger_id', excludeUserId);

    final keywords = [
      ..._locationKeywords(nearArea ?? ''),
      ..._locationKeywords(nearDestination ?? ''),
    ];

    if (keywords.isNotEmpty) {
      final orFilter = keywords
          .map((k) => 'home_area.ilike.%$k%,destination.ilike.%$k%')
          .join(',');
      q = q.or(orFilter);
    }

    final rows = await q.order('created_at', ascending: false).limit(30);
    return rows.map(PassengerPost.fromMap).toList();
  }

  static Future<List<PassengerPost>> getMyPassengerPosts(String userId) async {
    final rows = await _client
        .from('passenger_posts')
        .select()
        .eq('passenger_id', userId)
        .eq('is_active', true)
        .order('created_at', ascending: false);
    return rows.map((r) => PassengerPost.fromMap(r)).toList();
  }

  static Future<void> deactivatePassengerPost(String postId) async {
    await _client.from('passenger_posts').update({'is_active': false}).eq('id', postId);
  }

  static Future<void> deletePassengerPost(String postId) async {
    await _client.from('passenger_posts').delete().eq('id', postId);
  }

  static Future<List<PassengerPost>> searchPassengerPosts({required String query, String? excludeUserId}) async {
    final term = query.trim();
    var q = _client
        .from('passenger_posts')
        .select('*, profiles!passenger_id(display_name, nickname, avatar_url)')
        .eq('is_active', true)
        .or('home_area.ilike.%$term%,destination.ilike.%$term%,passenger_name.ilike.%$term%');
    if (excludeUserId != null) q = q.neq('passenger_id', excludeUserId);
    final rows = await q.order('created_at', ascending: false);
    return rows.map(PassengerPost.fromMap).toList();
  }

  // ── Activity Feed ─────────────────────────────────────────────────────────

  static Future<List<Map<String, dynamic>>> getActivityFeed(String userId) async {
    final notifs = await _client
        .from('notifications')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(10);
    return List<Map<String, dynamic>>.from(notifs);
  }

  // ── Trip Passengers ───────────────────────────────────────────────────────

  static Future<List<Map<String, dynamic>>> getTripPassengers(String tripId) async {
    final rows = await _client
        .from('trip_requests')
        .select('*, profiles!passenger_id(display_name, nickname, avatar_url)')
        .eq('trip_id', tripId)
        .eq('status', 'accepted')
        .order('responded_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  // ── Driver Active Trips (for match -> request flow) ───────────────────────

  static Future<List<Map<String, dynamic>>> getDriverActiveTrips(String driverId) async {
    final rows = await _client
        .from('trips')
        .select()
        .eq('driver_id', driverId)
        .eq('is_active', true)
        .order('departure_time', ascending: true);
    return List<Map<String, dynamic>>.from(rows);
  }

  // ── Near Me Groups ────────────────────────────────────────────────────────

  static Future<List<RideGroup>> getNearMeGroups(UserProfile profile) async {
    final memberRows = await _client
        .from('group_members')
        .select('group_id')
        .eq('user_id', profile.id);
    final memberGroupIds = memberRows.map((r) => r['group_id'] as String).toSet();

    // Build OR filter from all meaningful keywords in both home_area and destination
    final keywords = _locationKeywords(profile.homeArea) + _locationKeywords(profile.destination);
    if (keywords.isEmpty) return [];

    final orFilter = keywords
        .map((k) => 'home_area.ilike.%$k%,destination.ilike.%$k%')
        .join(',');

    final rows = await _client
        .from('ride_groups')
        .select()
        .eq('is_active', true)
        .neq('driver_id', profile.id)
        .or(orFilter)
        .order('created_at', ascending: false)
        .limit(30);

    final seen = <String>{};
    final all = <Map<String, dynamic>>[];
    for (final row in rows) {
      final id = row['id'] as String;
      if (!memberGroupIds.contains(id) && seen.add(id)) all.add(row);
    }
    return all.map(RideGroup.fromMap).toList();
  }

  // ── Suggested Groups (for browse) ─────────────────────────────────────────

  static Future<List<RideGroup>> getSuggestedGroups(UserProfile profile) async {
    final memberRows = await _client
        .from('group_members')
        .select('group_id')
        .eq('user_id', profile.id);
    final memberGroupIds = memberRows.map((r) => r['group_id'] as String).toSet();

    final keywords = _locationKeywords(profile.homeArea) + _locationKeywords(profile.destination);
    if (keywords.isEmpty) return [];

    final orFilter = keywords
        .map((k) => 'home_area.ilike.%$k%,destination.ilike.%$k%')
        .join(',');

    final rows = await _client
        .from('ride_groups')
        .select()
        .eq('is_active', true)
        .neq('driver_id', profile.id)
        .or(orFilter)
        .order('current_members', ascending: false)
        .limit(25);

    final seen = <String>{};
    final all = <Map<String, dynamic>>[];
    for (final row in rows) {
      final id = row['id'] as String;
      if (!memberGroupIds.contains(id) && seen.add(id)) all.add(row);
    }
    return all.map(RideGroup.fromMap).toList();
  }

  // ── Verification Requests ─────────────────────────────────────────────────

  static Future<void> submitVerificationRequest({
    required String userId,
    required String type, // 'id', 'employer', or 'student'
    String? communityName,
    String? documentUrl,
  }) async {
    await _client.from('verification_requests').insert({
      'user_id': userId,
      'type': type,
      'status': 'pending',
      if (communityName != null && communityName.isNotEmpty) 'community_name': communityName,
      if (documentUrl != null) 'document_url': documentUrl,
    });
  }

  static Future<Map<String, dynamic>?> getLatestVerificationRequest(String userId) async {
    return await _client
        .from('verification_requests')
        .select()
        .eq('user_id', userId)
        .order('submitted_at', ascending: false)
        .limit(1)
        .maybeSingle();
  }

  // ── Community Groups ──────────────────────────────────────────────────────

  static Future<List<CommunityGroup>> getMyCommunityGroups(String userId) async {
    final rows = await _client
        .from('community_members')
        .select('community_id, communities(*)')
        .eq('user_id', userId);
    return rows
        .map((r) => CommunityGroup.fromMap(r['communities'] as Map<String, dynamic>))
        .toList();
  }

  static Future<List<CommunityGroup>> getAllCommunityGroups({String? search}) async {
    var query = _client.from('communities').select();
    if (search != null && search.isNotEmpty) {
      query = query.ilike('name', '%$search%');
    }
    final rows = await query.order('member_count', ascending: false).limit(50);
    return rows.map((r) => CommunityGroup.fromMap(r)).toList();
  }

  static Future<String> createCommunityGroup(CommunityGroup group) async {
    final row = await _client.from('communities').insert(group.toMap()).select().single();
    final id = row['id'] as String;
    // Auto-join as admin
    await _client.from('community_members').insert({
      'community_id': id,
      'user_id': group.createdBy,
      'role': 'admin',
    });
    return id;
  }

  static Future<void> joinCommunityGroup(String communityId, String userId) async {
    await _client.from('community_members').upsert({
      'community_id': communityId,
      'user_id': userId,
      'role': 'member',
    }, onConflict: 'community_id,user_id');
    await _client.rpc('increment_community_members', params: {'p_community_id': communityId});
  }

  static Future<void> leaveCommunityGroup(String communityId, String userId) async {
    await _client
        .from('community_members')
        .delete()
        .eq('community_id', communityId)
        .eq('user_id', userId);
  }

  static Future<bool> isCommunityMember(String communityId, String userId) async {
    final row = await _client
        .from('community_members')
        .select('id')
        .eq('community_id', communityId)
        .eq('user_id', userId)
        .maybeSingle();
    return row != null;
  }

  static Future<List<RideGroup>> getLiftClubsForCommunity(String communityId) async {
    final rows = await _client
        .from('ride_groups')
        .select()
        .eq('community_id', communityId)
        .eq('is_active', true)
        .order('created_at', ascending: false);
    return rows.map((r) => RideGroup.fromMap(r)).toList();
  }

  // Extracts meaningful place-name words from a location string.
  // Skips numbers, single chars, and common street-type words.
  static const _skipWords = {'st', 'str', 'rd', 'ave', 'blvd', 'dr', 'ln', 'the', 'and', 'of', 'to'};

  static List<String> _locationKeywords(String location) {
    return location
        .trim()
        .split(RegExp(r'[\s,/\-]+'))
        .where((w) {
          final lower = w.toLowerCase();
          return w.length > 2 &&
              !RegExp(r'^\d+$').hasMatch(w) &&
              !_skipWords.contains(lower);
        })
        .map((w) => w.toLowerCase())
        .toSet() // deduplicate
        .toList();
  }
}
