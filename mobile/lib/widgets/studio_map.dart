import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:latlong2/latlong.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_radius.dart';
import '../app/theme/app_typography.dart';
import '../core/utils/areas.dart';
import '../models/studio.dart';
import 'app_button.dart';
import 'app_messages.dart';
import 'app_sheet.dart';
import 'menu_rows.dart';
import 'motion.dart';
import 'route_button.dart';

/// The pin of the design, with its tip on the location.
class MapPin extends StatelessWidget {
  const MapPin({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/icons/map_marker.svg',
    // The shape of the file, which stretches otherwise.
    width: size * 15 / 18.3333,
    height: size,
  );
}

/// The street map. The only place that knows where the map comes from.
class StreetMap extends StatelessWidget {
  const StreetMap({
    super.key,
    required this.center,
    this.zoom = 16,
    this.controller,
    this.interactive = true,
    this.onTap,
    this.children = const [],
  });

  final LatLng center;
  final double zoom;
  final MapController? controller;
  final bool interactive;
  final VoidCallback? onTap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => FlutterMap(
    mapController: controller,
    options: MapOptions(
      initialCenter: center,
      initialZoom: zoom,
      minZoom: 5,
      maxZoom: 19,
      backgroundColor: AppColors.surface,
      onTap: onTap == null ? null : (_, _) => onTap!(),
      interactionOptions: InteractionOptions(
        flags: interactive
            ? InteractiveFlag.all & ~InteractiveFlag.rotate
            : InteractiveFlag.none,
      ),
    ),
    children: [
      TileLayer(
        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
        // OpenStreetMap wants to know which app asks.
        tileProvider: NetworkTileProvider(
          headers: {'User-Agent': 'JamCon/1.0 (Android and iOS app)'},
        ),
      ),
      ...children,
      Align(
        alignment: Alignment.bottomRight,
        child: ColoredBox(
          color: AppColors.scrim,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            child: Text(
              '© OpenStreetMap contributors',
              style: AppTypography.geist(9, color: Colors.white),
            ),
          ),
        ),
      ),
    ],
  );
}

/// A studio on the street map: its pin, or the area in its address while the
/// manager has not put one.
class StudioMap extends StatelessWidget {
  const StudioMap({
    super.key,
    required this.studio,
    this.interactive = false,
    this.onTap,
  });

  final Studio studio;
  final bool interactive;
  final VoidCallback? onTap;

  /// The middle of Bangladesh, for an address without a known area.
  static const _country = LatLng(23.7, 90.35);

  @override
  Widget build(BuildContext context) {
    final place = mapPlaceOf(studio);
    final exact = place?.exact ?? false;
    final center = place?.center ?? _country;
    return Stack(
      fit: StackFit.expand,
      children: [
        StreetMap(
          // Shows another place after the pin was moved.
          key: ValueKey((center, exact)),
          center: center,
          zoom: place?.zoom ?? 6,
          interactive: interactive,
          onTap: onTap,
          children: [
            if (place != null && !exact)
              CircleLayer(
                circles: [
                  CircleMarker(
                    point: center,
                    radius: 42,
                    color: AppColors.primary.withValues(alpha: .18),
                    borderColor: AppColors.primary,
                    borderStrokeWidth: 2,
                  ),
                ],
              ),
            if (exact)
              MarkerLayer(
                markers: [
                  Marker(
                    point: center,
                    width: 40,
                    height: 40,
                    alignment: Alignment.topCenter,
                    child: const IgnorePointer(
                      child: PopIn(
                        alignment: Alignment.bottomCenter,
                        duration: Duration(milliseconds: 600),
                        child: MapPin(),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
        if (!exact)
          Positioned(
            left: 8,
            top: 8,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.scrim,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  child: Text(
                    place == null ? 'Location not set yet' : 'Approximate area',
                    style: AppTypography.geist(
                      11,
                      weight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The rounded map in a page. Opens [onTap], or the large map.
class MapPreview extends StatelessWidget {
  const MapPreview({
    super.key,
    required this.studio,
    this.height = 160,
    this.label = 'Open the map',
    this.onTap,
  });

  final Studio studio;
  final double height;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: SizedBox(
        height: height,
        child: StudioMap(
          studio: studio,
          onTap: onTap ?? () => showStudioMap(context, studio),
        ),
      ),
    ),
  );
}

/// A map to move around in, with the address and the way there.
Future<void> showStudioMap(BuildContext context, Studio studio) =>
    showAppSheet<void>(
      context,
      title: studio.name,
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height * .4,
              child: StudioMap(studio: studio, interactive: true),
            ),
          ),
          IconLine(icon: 'map_pin', text: studio.place),
          if (studio.landmark.isNotEmpty)
            IconLine(icon: 'info', text: 'Landmark: ${studio.landmark}'),
          BestRouteButton(studio: studio),
          AppButton(
            'Copy Address',
            height: 44,
            fontSize: 13,
            style: AppButtonStyle.surface,
            onPressed: () {
              Navigator.pop(sheet);
              copyText(context, studio.place, 'Copied');
            },
          ),
        ],
      ),
    );
