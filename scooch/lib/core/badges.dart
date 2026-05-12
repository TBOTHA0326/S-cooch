import 'package:flutter/material.dart';
import '../models/user_profile.dart';

class AppBadge {
  final String id;
  final String emoji;
  final String name;
  final String description;
  final Color color;

  const AppBadge({
    required this.id,
    required this.emoji,
    required this.name,
    required this.description,
    required this.color,
  });
}

const _allBadges = <AppBadge>[
  AppBadge(
    id: 'first_ride',
    emoji: '🚀',
    name: 'First Scooch',
    description: 'Completed your very first shared ride',
    color: Color(0xFF0EA5E9),
  ),
  AppBadge(
    id: 'ten_rides',
    emoji: '🔟',
    name: 'Regular Rider',
    description: 'Completed 10 shared rides',
    color: Color(0xFF6366F1),
  ),
  AppBadge(
    id: 'twenty_five_rides',
    emoji: '🏅',
    name: 'Road Warrior',
    description: 'Completed 25 shared rides',
    color: Color(0xFFF59E0B),
  ),
  AppBadge(
    id: 'fifty_rides',
    emoji: '🌟',
    name: 'Scooch Legend',
    description: 'Completed 50 shared rides — absolute legend',
    color: Color(0xFF84CC16),
  ),
  AppBadge(
    id: 'petrol_hero',
    emoji: '⛽',
    name: 'Petrol Hero',
    description: 'Saved 10+ litres of fuel',
    color: Color(0xFF22C55E),
  ),
  AppBadge(
    id: 'eco_warrior',
    emoji: '🌱',
    name: 'Eco Warrior',
    description: 'Saved 50+ litres of fuel — green champion',
    color: Color(0xFF16A34A),
  ),
  AppBadge(
    id: 'shotgun_legend',
    emoji: '💺',
    name: 'Shotgun Legend',
    description: 'Completed 30 rides as a passenger',
    color: Color(0xFF8B5CF6),
  ),
  AppBadge(
    id: 'early_bird',
    emoji: '🐦',
    name: 'Early Bird',
    description: 'Your departure time is before 7:00 AM',
    color: Color(0xFFF97316),
  ),
  AppBadge(
    id: 'social_butterfly',
    emoji: '🦋',
    name: 'Social Butterfly',
    description: 'Member of 3 or more lift clubs',
    color: Color(0xFFEC4899),
  ),
];

/// Returns the list of badges the user has earned, in order.
List<AppBadge> computeEarnedBadges(UserProfile profile, {int groupCount = 0}) {
  final earned = <AppBadge>[];
  final rides = profile.totalRides;
  final fuel = profile.fuelSavedLitres;

  if (rides >= 1) earned.add(_allBadges.firstWhere((b) => b.id == 'first_ride'));
  if (rides >= 10) earned.add(_allBadges.firstWhere((b) => b.id == 'ten_rides'));
  if (rides >= 25) earned.add(_allBadges.firstWhere((b) => b.id == 'twenty_five_rides'));
  if (rides >= 50) earned.add(_allBadges.firstWhere((b) => b.id == 'fifty_rides'));
  if (fuel >= 10) earned.add(_allBadges.firstWhere((b) => b.id == 'petrol_hero'));
  if (fuel >= 50) earned.add(_allBadges.firstWhere((b) => b.id == 'eco_warrior'));
  if (profile.isPassenger && rides >= 30) earned.add(_allBadges.firstWhere((b) => b.id == 'shotgun_legend'));
  if (groupCount >= 3) earned.add(_allBadges.firstWhere((b) => b.id == 'social_butterfly'));
  if (_isEarlyBird(profile.departureTime)) earned.add(_allBadges.firstWhere((b) => b.id == 'early_bird'));

  return earned;
}

/// Returns badges the user hasn't earned yet (for "locked" preview).
List<AppBadge> computeLockedBadges(UserProfile profile, {int groupCount = 0}) {
  final earnedIds = computeEarnedBadges(profile, groupCount: groupCount).map((b) => b.id).toSet();
  return _allBadges.where((b) => !earnedIds.contains(b.id)).toList();
}

bool _isEarlyBird(String time) {
  try {
    final clean = time.replaceAll(RegExp(r'\s*[AaPp][Mm]'), '').trim();
    final parts = clean.split(':');
    final hour = int.parse(parts[0]);
    final isPm = time.toLowerCase().contains('pm');
    final hour24 = isPm && hour != 12 ? hour + 12 : hour;
    return hour24 < 7;
  } catch (_) {
    return false;
  }
}
