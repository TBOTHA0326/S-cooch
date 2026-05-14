import 'package:flutter/foundation.dart';
import '../models/ride_group.dart';
import '../models/ride_request.dart';
import '../models/trip_cost.dart';
import '../models/community_group.dart';
import '../services/supabase_service.dart';

class GroupsProvider extends ChangeNotifier {
  List<RideGroup> _myGroups = [];
  List<RideRequest> _pendingRequests = [];
  List<Map<String, dynamic>> _pendingGroupRequests = [];
  List<CommunityGroup> _myCommunities = [];
  bool _loading = false;
  bool _communitiesLoading = false;

  List<RideGroup> get myGroups => _myGroups;
  List<RideRequest> get pendingRequests => _pendingRequests;
  List<Map<String, dynamic>> get pendingGroupRequests => _pendingGroupRequests;
  List<CommunityGroup> get myCommunities => _myCommunities;
  bool get loading => _loading;
  bool get communitiesLoading => _communitiesLoading;

  Future<void> loadMyGroups(String userId) async {
    _loading = true;
    notifyListeners();
    try {
      _myGroups = await SupabaseService.getMyGroups(userId);
    } catch (_) {
      _myGroups = [];
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadPendingRequests(String driverId) async {
    try {
      _pendingRequests = await SupabaseService.getPendingRequests(driverId);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> loadPendingGroupRequests(String driverId) async {
    try {
      _pendingGroupRequests = await SupabaseService.getPendingGroupRequests(driverId);
      notifyListeners();
    } catch (_) {}
  }

  Future<bool> createGroup(RideGroup group) async {
    try {
      final id = await SupabaseService.createGroup(group);
      final created = RideGroup.fromMap({...group.toMap(), 'id': id, 'created_at': DateTime.now().toIso8601String()});
      _myGroups.insert(0, created);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> respondToGroupRequest(
    String requestId,
    String status,
    String driverId, {
    String? groupId,
    String? passengerId,
  }) async {
    try {
      await SupabaseService.respondToGroupRequest(requestId, status, groupId: groupId, passengerId: passengerId);
      _pendingGroupRequests.removeWhere((r) => r['id'] == requestId);
      notifyListeners();

      // Send notification to passenger
      if (passengerId != null) {
        final accepted = status == 'accepted';
        await SupabaseService.sendNotification(
          passengerId,
          title: accepted ? 'Join request accepted!' : 'Join request declined',
          body: accepted
              ? 'You\'ve been added to the lift club. Check your groups.'
              : 'The driver couldn\'t accommodate your request. Try another group.',
          type: accepted ? 'success' : 'info',
          link: '/groups',
        );
      }

      // Refresh groups if accepted (member count changed)
      if (status == 'accepted') {
        await loadMyGroups(driverId);
      }

      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> respondToRequest(String requestId, RequestStatus status, String driverId) async {
    try {
      await SupabaseService.respondToRequest(requestId, status);
      _pendingRequests.removeWhere((r) => r.id == requestId);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<List<TripCost>> getGroupCosts(String groupId) async {
    try {
      return await SupabaseService.getGroupCosts(groupId);
    } catch (_) {
      return [];
    }
  }

  Future<void> loadMyCommunities(String userId) async {
    _communitiesLoading = true;
    notifyListeners();
    try {
      _myCommunities = await SupabaseService.getMyCommunityGroups(userId);
    } catch (_) {
      _myCommunities = [];
    } finally {
      _communitiesLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createCommunityGroup(CommunityGroup group) async {
    try {
      final id = await SupabaseService.createCommunityGroup(group);
      final created = CommunityGroup.fromMap({...group.toMap(), 'id': id, 'member_count': 1, 'is_verified': false, 'created_at': DateTime.now().toIso8601String()});
      _myCommunities.insert(0, created);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> joinCommunity(String communityId, String userId) async {
    try {
      await SupabaseService.joinCommunityGroup(communityId, userId);
      final updated = await SupabaseService.getMyCommunityGroups(userId);
      _myCommunities = updated;
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> leaveCommunity(String communityId, String userId) async {
    try {
      await SupabaseService.leaveCommunityGroup(communityId, userId);
      _myCommunities.removeWhere((c) => c.id == communityId);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }
}
