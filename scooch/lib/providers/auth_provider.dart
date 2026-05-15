import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_profile.dart';
import '../services/supabase_service.dart';
import '../services/biometric_service.dart';

class AuthProvider extends ChangeNotifier {
  UserProfile? _profile;
  bool _loading = false;
  String? _error;
  bool _onboardingComplete = false;
  int? _lastMilestoneShown;
  bool _biometricEnabled = false;

  UserProfile? get profile => _profile;
  bool get loading => _loading;
  String? get error => _error;
  bool get isAuthenticated => SupabaseService.isAuthenticated;
  bool get hasProfile => _profile != null;
  bool get onboardingComplete => _profile?.onboardingComplete ?? _onboardingComplete;
  bool get biometricEnabled => _biometricEnabled;

  AuthProvider() {
    _init();
  }

  void _init() {
    BiometricService.isEnabled().then((v) {
      _biometricEnabled = v;
      notifyListeners();
    });
    SupabaseService.authStateChanges.listen((event) {
      if (event.event == AuthChangeEvent.signedIn) {
        _loadProfile();
      } else if (event.event == AuthChangeEvent.signedOut) {
        _profile = null;
        notifyListeners();
      }
    });
    if (SupabaseService.isAuthenticated) {
      _loadProfile();
    }
  }

  Future<void> _loadProfile() async {
    final user = SupabaseService.currentUser;
    if (user == null) return;
    _loading = true;
    notifyListeners();
    try {
      _profile = await SupabaseService.getProfile(user.id);
    } catch (_) {
      _profile = null;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> signUp(String email, String password) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await SupabaseService.signUp(email, password);
      _loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> signIn(String email, String password) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final response = await SupabaseService.signIn(email, password);
      if (response.user == null) {
        _error = 'Login failed. Please check your credentials.';
        _loading = false;
        notifyListeners();
        return false;
      }
      await _loadProfile();
      return true;
    } catch (e) {
      _error = e.toString().replaceAll('AuthException: ', '');
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> signInWithBiometrics() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final passed = await BiometricService.authenticate(
        "Confirm your identity to log in to S'cooch",
      );
      if (!passed) {
        _loading = false;
        notifyListeners();
        return false;
      }
      final creds = await BiometricService.getCredentials();
      if (creds == null) {
        _error = 'Stored credentials not found. Please log in with your password.';
        _loading = false;
        notifyListeners();
        return false;
      }
      return await signIn(creds.email, creds.password);
    } catch (e) {
      _error = e.toString();
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> enableBiometricLogin(String email, String password) async {
    await BiometricService.saveCredentials(email, password);
    _biometricEnabled = true;
    notifyListeners();
  }

  Future<void> disableBiometricLogin() async {
    await BiometricService.disable();
    _biometricEnabled = false;
    notifyListeners();
  }

  Future<void> signOut() async {
    await SupabaseService.signOut();
    _profile = null;
    notifyListeners();
  }

  Future<bool> saveProfile(UserProfile profile) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await SupabaseService.upsertProfile(profile);
      _profile = profile;
      _loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> updateMood(String mood) async {
    final user = SupabaseService.currentUser;
    if (user == null || _profile == null) return;
    await SupabaseService.updateMood(user.id, mood);
    _profile = _profile!.copyWith(currentMood: mood);
    notifyListeners();
  }

  /// Returns the milestone ride count if this is a new milestone (1, 10, 25, 50).
  /// Returns null if no new milestone to celebrate.
  int? consumePendingMilestone() {
    if (_profile == null) return null;
    final rides = _profile!.totalRides;
    const milestones = [1, 10, 25, 50];
    for (final m in milestones) {
      if (rides >= m && (_lastMilestoneShown == null || _lastMilestoneShown! < m)) {
        _lastMilestoneShown = m;
        return m;
      }
    }
    return null;
  }

  Future<void> completeOnboarding() async {
    _onboardingComplete = true;
    if (_profile != null) {
      final updated = _profile!.copyWith(onboardingComplete: true);
      _profile = updated;
      notifyListeners();
      try {
        await SupabaseService.upsertProfile(updated);
      } catch (_) {}
    } else {
      notifyListeners();
    }
  }
}
