import 'package:latlong2/latlong.dart';

import '../../models/studio.dart';

/// Where on the map to show a studio.
typedef MapPlace = ({LatLng center, double zoom, bool exact});

const _areaZoom = 15.0;
const _cityZoom = 12.0;

/// The middle of areas that studios name in their address. More specific
/// names come first, since `Mirpur` is also part of `Mirpur 10`.
const _areas = [
  ('baridhara dohs', LatLng(23.8125, 90.4135), _areaZoom),
  ('bashundhara', LatLng(23.8193, 90.4300), _areaZoom),
  ('west dhanmondi', LatLng(23.7480, 90.3690), _areaZoom),
  ('dhanmondi', LatLng(23.7461, 90.3742), _areaZoom),
  ('mirpur 10', LatLng(23.8069, 90.3687), _areaZoom),
  ('mirpur 12', LatLng(23.8280, 90.3650), _areaZoom),
  ('mirpur', LatLng(23.8042, 90.3627), _areaZoom),
  ('mohammadpur', LatLng(23.7658, 90.3585), _areaZoom),
  ('moghbazar', LatLng(23.7485, 90.4085), _areaZoom),
  ('uttara', LatLng(23.8690, 90.3950), _areaZoom),
  ('green road', LatLng(23.7497, 90.3870), _areaZoom),
  ('west rampura', LatLng(23.7630, 90.4170), _areaZoom),
  ('rampura', LatLng(23.7612, 90.4208), _areaZoom),
  ('matikata', LatLng(23.8210, 90.3930), _areaZoom),
  ('gulshan', LatLng(23.7925, 90.4150), _areaZoom),
  ('banani', LatLng(23.7937, 90.4043), _areaZoom),
  ('cheragi pahar', LatLng(22.3432, 91.8337), _areaZoom),
  ('jail road, sylhet', LatLng(24.8985, 91.8705), _areaZoom),
  ('andheri', LatLng(19.1364, 72.8296), 14.0),
  ('dhaka', LatLng(23.7806, 90.4070), _cityZoom),
  ('chattogram', LatLng(22.3569, 91.7832), _cityZoom),
  ('chittagong', LatLng(22.3569, 91.7832), _cityZoom),
  ('sylhet', LatLng(24.8949, 91.8687), _cityZoom),
  ('khulna', LatLng(22.8456, 89.5403), _cityZoom),
  ('rajshahi', LatLng(24.3745, 88.6042), _cityZoom),
  ('barishal', LatLng(22.7010, 90.3535), _cityZoom),
  ('rangpur', LatLng(25.7439, 89.2752), _cityZoom),
  ('mymensingh', LatLng(24.7471, 90.4203), _cityZoom),
  ('cumilla', LatLng(23.4607, 91.1809), _cityZoom),
];

/// The pin of [studio], or else the area in its address. Null when neither is
/// known.
MapPlace? mapPlaceOf(Studio studio) {
  if (studio.pinned) {
    return (
      center: LatLng(studio.latitude!, studio.longitude!),
      zoom: 16,
      exact: true,
    );
  }
  for (final text in [studio.location, studio.address]) {
    final place = text.toLowerCase();
    for (final (name, center, zoom) in _areas) {
      if (place.contains(name)) {
        return (center: center, zoom: zoom, exact: false);
      }
    }
  }
  return null;
}
