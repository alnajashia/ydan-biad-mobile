import 'package:flutter/material.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/domain/entities/app_user.dart';

/// Gender avatar (Ahmed's supplied artwork, circular-cropped
/// clean with a transparent edge) inside a brand ring:
/// orange ring, turquoise accent dot. Unknown gender falls
/// back to the name initial — never a guessed avatar.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.user, this.radius = 52});

  final AppUser? user;
  final double radius;

  static const String maleAsset = 'assets/images/avatar_male.png';
  static const String femaleAsset = 'assets/images/avatar_female.png';

  @override
  Widget build(BuildContext context) {
    final gender = user?.gender;
    final asset = switch (gender) {
      Gender.male => maleAsset,
      Gender.female => femaleAsset,
      null => null,
    };
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primary, width: 2.5),
          ),
          child: CircleAvatar(
            radius: radius,
            backgroundColor: AppColors.primaryTint(
              Theme.of(context).brightness,
            ),
            backgroundImage: asset == null ? null : AssetImage(asset),
            child: asset == null
                ? Text(
                    user?.initial ?? '؟',
                    style: TextStyle(
                      fontSize: radius * 0.8,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  )
                : null,
          ),
        ),
        PositionedDirectional(
          end: 2,
          bottom: 2,
          child: Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: AppColors.secondary,
              shape: BoxShape.circle,
              border: Border.all(
                color: Theme.of(context).colorScheme.surface,
                width: 2.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
