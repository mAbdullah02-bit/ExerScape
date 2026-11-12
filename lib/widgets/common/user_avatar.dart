import 'dart:typed_data';

import 'package:flutter/material.dart';
import '../../core/app_colors.dart';

/// Circular avatar: the profile photo when [image] is set, otherwise a
/// gradient circle with the user's initials ([style] picks the gradient).
class UserAvatar extends StatelessWidget {
  final String initials;
  final int style;
  final Uint8List? image;
  final double size;
  final bool showEditBadge;
  final VoidCallback? onTap;

  const UserAvatar({
    super.key,
    required this.initials,
    this.style = 0,
    this.image,
    this.size = 42,
    this.showEditBadge = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final avatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: image != null
            ? null
            : LinearGradient(
                colors: AppColors.avatarGradient(style),
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        image: image == null
            ? null
            : DecorationImage(image: MemoryImage(image!), fit: BoxFit.cover),
        color: image != null ? AppColors.cardSecondary : null,
        shape: BoxShape.circle,
        border: Border.all(
            color: AppColors.accentBorder, width: size > 60 ? 2 : 1.5),
      ),
      child: image != null
          ? null
          : Center(
              child: Text(
                initials,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: size * 0.35,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
    );

    final content = showEditBadge
        ? Stack(children: [
            avatar,
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                width: size * 0.32,
                height: size * 0.32,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.background, width: 2),
                ),
                child: Icon(Icons.edit_rounded,
                    size: size * 0.16, color: Colors.white),
              ),
            ),
          ])
        : avatar;

    if (onTap == null) return content;
    return GestureDetector(onTap: onTap, child: content);
  }
}
