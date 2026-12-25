import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/router/navigation.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../models/studio.dart';
import '../../../../services/database_service.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_messages.dart';
import '../../../../widgets/responsive.dart';
import '../../../../widgets/studio_map.dart';

/// The manager moves the map until the pin is on the studio.
class PinLocationScreen extends StatefulWidget {
  const PinLocationScreen({super.key, required this.studio});

  final Studio studio;

  @override
  State<PinLocationScreen> createState() => _PinLocationScreenState();
}

class _PinLocationScreenState extends State<PinLocationScreen> {
  static const _dhaka = LatLng(23.7806, 90.4070);

  final _map = MapController();
  late final Studio _studio = widget.studio;
  late final _start = _studio.pinned
      ? LatLng(_studio.latitude!, _studio.longitude!)
      : _dhaka;

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  void _zoom(double by) => _map.move(_map.camera.center, _map.camera.zoom + by);

  void _save() {
    final LatLng(:latitude, :longitude) = _map.camera.center;
    // The data may have been loaded again while the map was open.
    final studio = DatabaseService.instance.studioById(_studio.id) ?? _studio;
    studio
      ..latitude = latitude
      ..longitude = longitude;
    DatabaseService.instance.updateStudio(studio);
    showMessage(context, 'Location saved');
    context.popOr(AppPaths.manageStudio);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    bottomNavigationBar: BottomActionBar(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: AppButton('Save Location', onPressed: _save),
      ),
    ),
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          ContentWidth(
            child: ScreenHeader(
              'Studio Location',
              onBack: () => context.popOr(AppPaths.manageStudio),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Text(
              'Move the map until the pin is on your entrance.',
              textAlign: TextAlign.center,
              style: AppTypography.geist(
                13,
                color: AppColors.textSecondaryDark,
              ),
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                StreetMap(
                  controller: _map,
                  center: _start,
                  zoom: _studio.pinned ? 17 : 12,
                ),
                const Center(
                  child: IgnorePointer(
                    child: Padding(
                      // Puts the tip of the pin in the middle.
                      padding: EdgeInsets.only(bottom: 40),
                      child: MapPin(),
                    ),
                  ),
                ),
                Positioned(
                  right: 16,
                  top: 16,
                  child: Column(
                    spacing: 8,
                    children: [
                      _zoomButton('+', 'Zoom in', 1),
                      _zoomButton('–', 'Zoom out', -1),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _zoomButton(String sign, String tooltip, double by) =>
      CircleIconButton(
        tooltip: tooltip,
        size: 44,
        border: AppColors.border,
        icon: Text(sign, style: AppTypography.sora(18)),
        onPressed: () => _zoom(by),
      );
}
