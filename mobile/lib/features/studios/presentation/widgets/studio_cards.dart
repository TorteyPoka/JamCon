import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../models/studio.dart';
import '../../../../widgets/app_image.dart';
import '../../../../widgets/app_icon.dart';
import '../../../../widgets/motion.dart';
import '../../../../widgets/surface_card.dart';

/// The yellow star with a studio's rating.
class RatingLabel extends StatelessWidget {
  const RatingLabel(this.rating, {super.key, this.iconSize = 12});

  final double rating;
  final int iconSize;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      AppIcon('star', size: iconSize, color: AppColors.warning),
      SizedBox(width: iconSize == 10 ? 3 : 4),
      Text(
        rating > 0 ? '$rating' : 'New',
        style: AppTypography.geist(11, weight: FontWeight.w600),
      ),
    ],
  );
}

String _hourly(Studio studio) => '${Format.taka(studio.ratePerHour)}/hr';

/// The wide card of the home slider.
class StudioCard extends StatelessWidget {
  const StudioCard({super.key, required this.studio, required this.onTap});

  final Studio studio;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 220,
    child: StudioPhotoHero(
      photo: studio.image,
      builder: (wrap, fly) => SurfaceCard(
        radius: AppRadius.card,
        padding: EdgeInsets.zero,
        onTap: () {
          fly();
          onTap();
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            wrap(AppImage(studio.image, height: 120)),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 20, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    studio.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.sora(14),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    studio.location,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.geist(12, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _hourly(studio),
                        style: AppTypography.sora(
                          13,
                          color: AppColors.secondary,
                        ),
                      ),
                      RatingLabel(studio.rating),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The card of the discover grid.
class StudioGridCard extends StatelessWidget {
  const StudioGridCard({super.key, required this.studio, required this.onTap});

  final Studio studio;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => StudioPhotoHero(
    photo: studio.gridImage,
    builder: (wrap, fly) => SurfaceCard(
      radius: AppRadius.card,
      padding: EdgeInsets.zero,
      onTap: () {
        fly();
        onTap();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          wrap(AppImage(studio.gridImage, height: 100)),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                Text(
                  studio.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.sora(13),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        studio.shortArea,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.geist(
                          11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                    RatingLabel(studio.rating, iconSize: 10),
                  ],
                ),
                Text(
                  _hourly(studio),
                  style: AppTypography.sora(12, color: AppColors.secondary),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// The compact row under "Recently Viewed".
class StudioRow extends StatelessWidget {
  const StudioRow({super.key, required this.studio, required this.onTap});

  final Studio studio;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => StudioPhotoHero(
    photo: studio.image,
    builder: (wrap, fly) => SurfaceCard(
      radius: AppRadius.sm,
      padding: const EdgeInsets.all(8),
      onTap: () {
        fly();
        onTap();
      },
      child: Row(
        spacing: 12,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.xs),
            child: wrap(AppImage(studio.image, width: 60, height: 60)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(studio.name, style: AppTypography.sora(14)),
                Text(
                  studio.location,
                  style: AppTypography.geist(12, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 4,
            children: [
              Text(
                _hourly(studio),
                style: AppTypography.sora(13, color: AppColors.secondary),
              ),
              RatingLabel(studio.rating),
            ],
          ),
        ],
      ),
    ),
  );
}
