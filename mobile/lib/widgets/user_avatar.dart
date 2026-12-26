import 'package:flutter/material.dart';

import '../app/theme/app_colors.dart';
import '../models/app_user.dart';
import 'app_image.dart';

/// A round photo. Shows the design's plain white circle without one.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.size, this.photo});

  UserAvatar.of(AppUser user, {super.key, required this.size})
    : photo = user.pickedPhoto != null
          ? MemoryImage(user.pickedPhoto!)
          : user.photo != null
          ? imageFor(user.photo!)
          : null;

  final double size;
  final ImageProvider? photo;

  static ImageProvider? asset(String? path) =>
      path == null ? null : imageFor(path);

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: photo == null ? AppColors.emptyAvatar : null,
      image: photo == null
          ? null
          : DecorationImage(
              image: photo!,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.medium,
            ),
    ),
  );
}
