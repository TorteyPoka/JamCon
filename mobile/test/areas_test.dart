import 'package:flutter_test/flutter_test.dart';
import 'package:jamcon/core/utils/areas.dart';
import 'package:jamcon/models/studio.dart';

void main() {
  Studio studio(String location, {String address = '', double? at}) => Studio(
    id: '1',
    ownerId: '2',
    name: 'Studio',
    location: location,
    address: address,
    ratePerShift: 1200,
    latitude: at,
    longitude: at,
  );

  test('a pin wins over the address', () {
    final place = mapPlaceOf(studio('Mirpur, Dhaka', at: 12))!;
    expect(place.exact, isTrue);
    expect(place.center.latitude, 12);
  });

  test('without a pin it is the most specific area of the address', () {
    final ten = mapPlaceOf(studio('Mirpur 10, Dhaka'))!;
    final mirpur = mapPlaceOf(studio('Mirpur, Dhaka'))!;
    final dhaka = mapPlaceOf(studio('Dhaka'))!;
    expect(ten.exact, isFalse);
    expect({ten.center, mirpur.center, dhaka.center}, hasLength(3));
    expect(dhaka.zoom, lessThan(ten.zoom));
    expect(
      mapPlaceOf(studio('', address: '65 Green Road, Dhaka')),
      isNot(dhaka),
    );
  });

  test('an unknown address has no place', () {
    expect(mapPlaceOf(studio('Somewhere')), isNull);
  });
}
