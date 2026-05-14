class CommunityGroup {
  final String id;
  final String name;
  final String type;
  final String? description;
  final String? city;
  final String? inviteCode;
  final String? createdBy;
  final int memberCount;
  final bool isVerified;
  final DateTime createdAt;

  const CommunityGroup({
    required this.id,
    required this.name,
    required this.type,
    this.description,
    this.city,
    this.inviteCode,
    this.createdBy,
    required this.memberCount,
    required this.isVerified,
    required this.createdAt,
  });

  factory CommunityGroup.fromMap(Map<String, dynamic> m) => CommunityGroup(
    id: m['id'] as String,
    name: m['name'] as String,
    type: m['type'] as String,
    description: m['description'] as String?,
    city: m['city'] as String?,
    inviteCode: m['invite_code'] as String?,
    createdBy: m['created_by'] as String?,
    memberCount: (m['member_count'] as int?) ?? 0,
    isVerified: (m['is_verified'] as bool?) ?? false,
    createdAt: DateTime.parse(m['created_at'] as String),
  );

  Map<String, dynamic> toMap() => {
    'name': name,
    'type': type,
    if (description != null) 'description': description,
    if (city != null) 'city': city,
    if (inviteCode != null) 'invite_code': inviteCode,
    if (createdBy != null) 'created_by': createdBy,
  };
}
