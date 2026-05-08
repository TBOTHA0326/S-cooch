import 'package:flutter/material.dart';
import '../../core/theme.dart';

class AvatarWidget extends StatelessWidget {
  final String? avatarUrl;
  final String displayName;
  final double size;

  const AvatarWidget({
    super.key,
    this.avatarUrl,
    required this.displayName,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    final initials = displayName.isNotEmpty
        ? displayName.trim().split(' ').take(2).map((w) => w[0].toUpperCase()).join()
        : '?';

    return CircleAvatar(
      radius: size / 2,
      backgroundColor: AppColors.primary.withValues(alpha: 0.15),
      backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl!) : null,
      child: avatarUrl == null
          ? Text(
              initials,
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
                fontSize: size * 0.35,
              ),
            )
          : null,
    );
  }
}
