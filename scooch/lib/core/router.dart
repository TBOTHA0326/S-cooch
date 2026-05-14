import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/auth_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/onboarding/intro_screen.dart';
import '../screens/onboarding/profile_setup_screen.dart';
import '../screens/onboarding/role_selection_screen.dart';
import '../screens/onboarding/feature_guide_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/driver/trip_planner_screen.dart';
import '../screens/driver/driver_trips_screen.dart';
import '../screens/driver/trip_analytics_screen.dart';
import '../screens/driver/trip_requests_screen.dart';
import '../screens/driver/edit_trip_screen.dart';
import '../screens/driver/driver_earnings_screen.dart';
import '../screens/driver/trip_manage_screen.dart';
import '../screens/passenger/request_ride_screen.dart';
import '../screens/passenger/my_requests_screen.dart';
import '../screens/passenger/post_lift_request_screen.dart';
import '../screens/matches/matches_screen.dart';
import '../screens/groups/groups_screen.dart';
import '../screens/groups/group_detail_screen.dart';
import '../screens/groups/create_group_screen.dart';
import '../screens/groups/community_group_detail_screen.dart';
import '../screens/groups/create_community_group_screen.dart';
import '../screens/cost/record_cost_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/profile/edit_profile_screen.dart';

final _rootNavKey = GlobalKey<NavigatorState>();

bool _seenIntro = false;

Future<void> initIntroFlag() async {
  final prefs = await SharedPreferences.getInstance();
  _seenIntro = prefs.getBool('seen_intro') ?? false;
}

void setSeenIntro() => _seenIntro = true;

GoRouter createRouter(AuthProvider auth) {
  return GoRouter(
    navigatorKey: _rootNavKey,
    refreshListenable: auth,
    initialLocation: '/home',
    redirect: (context, state) {
      final authenticated = auth.isAuthenticated;
      final hasProfile = auth.hasProfile;
      final loading = auth.loading;
      final onboardingDone = auth.onboardingComplete;

      if (loading) return null;

      final onIntro = state.matchedLocation == '/intro';
      final onAuth = state.matchedLocation.startsWith('/login') ||
          state.matchedLocation.startsWith('/register');

      // Not logged in — show intro first, then login
      if (!authenticated) {
        if (!_seenIntro && !onIntro) return '/intro';
        if (onIntro || onAuth) return null;
        return '/login';
      }
      if (!hasProfile && !state.matchedLocation.startsWith('/setup')) {
        return '/setup';
      }
      final onRole = state.matchedLocation == '/onboarding/role';
      final onGuide = state.matchedLocation.startsWith('/onboarding/guide/');

      if (hasProfile && !onboardingDone && !onRole && !onGuide) {
        return '/onboarding/role';
      }
      if ((onRole || onGuide) && onboardingDone) {
        return '/home';
      }
      if (onAuth || onIntro || state.matchedLocation == '/setup') {
        return onboardingDone ? '/home' : null;
      }
      return null;
    },
    routes: [
      GoRoute(path: '/intro', builder: (_, __) => const IntroScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),
      GoRoute(path: '/setup', builder: (_, __) => const ProfileSetupScreen()),
      GoRoute(
        path: '/onboarding/role',
        builder: (_, __) => const RoleSelectionScreen(),
      ),
      GoRoute(
        path: '/onboarding/guide/:role',
        builder: (_, state) => FeatureGuideScreen(role: state.pathParameters['role']!),
      ),
      GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
      GoRoute(path: '/driver/trip-planner', builder: (_, __) => const TripPlannerScreen()),
      GoRoute(path: '/driver/trips', builder: (_, __) => const DriverTripsScreen()),
      GoRoute(path: '/driver/earnings', builder: (_, __) => const DriverEarningsScreen()),
      GoRoute(
        path: '/driver/trip/:id/analytics',
        builder: (_, state) => TripAnalyticsScreen(tripId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/driver/trip/:id/edit',
        builder: (_, state) => EditTripScreen(tripId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/driver/trip/:id/requests',
        builder: (_, state) => TripRequestsScreen(tripId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/driver/trip/:id/manage',
        builder: (_, state) => TripManageScreen(tripId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/passenger/request-ride',
        builder: (_, state) => RequestRideScreen(trip: state.extra as dynamic),
      ),
      GoRoute(path: '/passenger/my-requests', builder: (_, __) => const MyRequestsScreen()),
      GoRoute(path: '/passenger/post-lift-request', builder: (_, __) => const PostLiftRequestScreen()),
      GoRoute(path: '/matches', builder: (_, __) => const MatchesScreen()),
      GoRoute(
        path: '/groups',
        builder: (_, __) => const GroupsScreen(),
        routes: [
          GoRoute(
            path: 'create',
            builder: (_, state) {
              final extra = state.extra as Map<String, dynamic>?;
              return CreateGroupScreen(
                communityId: extra?['communityId'] as String?,
                communityName: extra?['communityName'] as String?,
              );
            },
          ),
          GoRoute(
            path: ':id',
            builder: (_, state) => GroupDetailScreen(groupId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: ':id/cost',
            builder: (_, state) => RecordCostScreen(groupId: state.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: '/community-groups',
        routes: [
          GoRoute(path: 'create', builder: (_, __) => const CreateCommunityGroupScreen()),
          GoRoute(
            path: ':id',
            builder: (_, state) => CommunityGroupDetailScreen(communityId: state.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: '/profile',
        builder: (_, __) => const ProfileScreen(),
        routes: [
          GoRoute(path: 'edit', builder: (_, __) => const EditProfileScreen()),
        ],
      ),
    ],
  );
}
