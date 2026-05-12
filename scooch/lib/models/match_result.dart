class MatchResult {
  final String userId;
  final String displayName;
  final String nickname;
  final String role;
  final String homeArea;
  final String destination;
  final String departureTime;
  final String? avatarUrl;
  final String? currentMood;
  final int matchScore;
  final bool isVerified;
  final bool womenOnly;
  final String? communityName;

  const MatchResult({
    required this.userId,
    required this.displayName,
    required this.nickname,
    required this.role,
    required this.homeArea,
    required this.destination,
    required this.departureTime,
    this.avatarUrl,
    this.currentMood,
    required this.matchScore,
    this.isVerified = false,
    this.womenOnly = false,
    this.communityName,
  });

  factory MatchResult.fromMap(Map<String, dynamic> map, {int score = 0}) {
    return MatchResult(
      userId: map['id'] as String,
      displayName: map['display_name'] as String,
      nickname: map['nickname'] as String? ?? '',
      role: map['role'] as String? ?? 'Passenger',
      homeArea: map['home_area'] as String? ?? '',
      destination: map['destination'] as String? ?? '',
      departureTime: map['departure_time'] as String? ?? '07:00',
      avatarUrl: map['avatar_url'] as String?,
      currentMood: map['current_mood'] as String?,
      matchScore: score,
      isVerified: map['is_verified'] as bool? ?? false,
      womenOnly: map['women_only'] as bool? ?? false,
      communityName: map['community_name'] as String?,
    );
  }
}
