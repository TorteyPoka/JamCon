import 'package:url_launcher/url_launcher.dart';

import '../../models/studio.dart';

/// Opens Google Maps with the way from where the phone is to [studio]. Google
/// Maps suggests the fastest one. Without a pin it looks for the address.
Future<bool> openBestRoute(Studio studio) => launchUrl(
  Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': studio.pinned
        ? '${studio.latitude},${studio.longitude}'
        : '${studio.name}, ${studio.place}',
    'travelmode': 'driving',
  }),
  mode: LaunchMode.externalApplication,
);
