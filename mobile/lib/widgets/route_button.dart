import 'package:flutter/material.dart';

import '../core/utils/directions.dart';
import '../models/studio.dart';
import 'app_button.dart';
import 'app_icon.dart';
import 'app_messages.dart';

/// Shows the fastest way to the studio in Google Maps.
class BestRouteButton extends StatelessWidget {
  const BestRouteButton({super.key, required this.studio});

  final Studio studio;

  @override
  Widget build(BuildContext context) => AppButton(
    'Best Route',
    height: 44,
    fontSize: 13,
    icon: const AppIcon('map_pin', size: 16),
    onPressed: () async {
      final opened = await openBestRoute(studio).catchError((_) => false);
      if (!opened && context.mounted) {
        showMessage(context, 'Could not open Google Maps.');
      }
    },
  );
}
