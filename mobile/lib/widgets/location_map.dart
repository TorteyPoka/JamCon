import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../app/theme/app_colors.dart';

/// The map strip with its pin.
class LocationMap extends StatelessWidget {
  const LocationMap({
    super.key,
    required this.height,
    required this.radius,
    required this.pin,
    required this.onTap,
    required this.label,
    this.outlined = false,
  });

  final double height;
  final double radius;

  /// Top left corner of the pin.
  final Offset pin;
  final VoidCallback onTap;
  final String label;
  final bool outlined;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: Material(
      clipBehavior: Clip.antiAlias,
      color: AppColors.surfaceDark,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: outlined
            ? const BorderSide(color: AppColors.border)
            : BorderSide.none,
      ),
      child: Ink.image(
        image: const AssetImage('assets/images/map.jpg'),
        fit: BoxFit.cover,
        height: height,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Positioned(
                left: pin.dx,
                top: pin.dy,
                child: SvgPicture.asset('assets/icons/map_marker.svg'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
