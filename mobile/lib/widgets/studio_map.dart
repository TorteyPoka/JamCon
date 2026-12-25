import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:latlong2/latlong.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_typography.dart';
import '../models/studio.dart';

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
      backgroundColor: AppColors.surfaceDark,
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
              style: AppTypography.geist(9),
            ),
          ),
        ),
      ),
    ],
  );
}

/// A still map of a studio that has a pin.
class PinnedMap extends StatelessWidget {
  const PinnedMap({super.key, required this.studio, this.onTap});

  final Studio studio;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final place = LatLng(studio.latitude!, studio.longitude!);
    return StreetMap(
      // Shows another place after the pin was moved.
      key: ValueKey(place),
      center: place,
      interactive: false,
      onTap: onTap,
      children: [
        MarkerLayer(
          markers: [
            Marker(
              point: place,
              width: 40,
              height: 40,
              alignment: Alignment.topCenter,
              child: const IgnorePointer(child: MapPin()),
            ),
          ],
        ),
      ],
    );
  }
}
