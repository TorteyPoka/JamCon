import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jamcon/app/router/app_paths.dart';
import 'package:jamcon/models/studio_shift.dart';
import 'package:jamcon/services/auth_service.dart';
import 'package:jamcon/services/appearance_service.dart';
import 'package:jamcon/services/database_service.dart';

import 'support/app_harness.dart';

const _artist = AuthService.demoArtistId;
const _manager = AuthService.demoManagerId;
const _admin = AuthService.demoAdminId;

/// The booking behind the design's "Audio Temple" ticket.
String get _bookingId => DatabaseService.instance.nextBooking(_artist)!.id;

final _friday = DateTime(2024, 10, 25);

final _screens = <(String, String?, String Function())>[
  ('splash', null, () => AppPaths.splash),
  ('onboarding', null, () => AppPaths.onboarding),
  ('login', null, () => AppPaths.login),
  ('home', _artist, () => AppPaths.home),
  ('jamnotes', _artist, () => AppPaths.jamNotes),
  ('discover', _artist, () => AppPaths.studios),
  ('studio_details', _artist, () => AppPaths.studio('s1')),
  ('date_shift', _artist, () => AppPaths.book('s1')),
  (
    'summary',
    _artist,
    () => AppPaths.summary('s1', _friday, StudioShift.evening),
  ),
  (
    'payment',
    _artist,
    () => AppPaths.payment('s1', _friday, StudioShift.evening),
  ),
  ('confirmation', _artist, () => AppPaths.confirmed(_bookingId)),
  ('ticket', _artist, () => AppPaths.ticket(_bookingId)),
  ('my_bookings', _artist, () => AppPaths.bookings),
  ('booking_details', _artist, () => AppPaths.booking(_bookingId)),
  ('artist_profile', _artist, () => AppPaths.profile),
  ('dashboard', _manager, () => AppPaths.dashboard),
  ('studio_mgmt', _manager, () => AppPaths.manageStudio),
  ('shifts', _manager, () => AppPaths.shifts),
  ('active', _manager, () => AppPaths.activeJams),
  ('verify', _manager, () => AppPaths.verify('JC-4091')),
  ('revenue', _manager, () => AppPaths.revenue),
  ('note', _artist, () => AppPaths.note(DatabaseService.generalNote)),
  ('complaints', _artist, () => AppPaths.complaints),
  ('pin_location', _manager, () => AppPaths.pinLocation),
  ('admin_studios', _admin, () => AppPaths.adminStudios),
  ('admin_studio', _admin, () => AppPaths.adminStudio('s1')),
  ('admin_complaints', _admin, () => AppPaths.adminComplaints),
  ('admin_profile', _admin, () => AppPaths.adminProfile),
  ('manager_profile', _manager, () => AppPaths.managerProfile),
];

const _sizes = {
  'phone': phone,
  'small': Size(320, 568),
  'tablet': Size(820, 1180),
  'desktop': Size(1440, 900),
};

/// Set THEME to `light` for the light theme.
/// Every screen must lay out without overflow at every size. Set
/// SCREENSHOT_DIR to also save the screens as PNGs.
void main() {
  final folder = Platform.environment['SCREENSHOT_DIR'];
  setUpAll(loadFonts);
  if (Platform.environment['THEME'] == 'light') {
    AppearanceService.instance.value = ThemeMode.light;
  }

  for (final MapEntry(key: sizeName, value: size) in _sizes.entries) {
    group(sizeName, () {
      for (final (name, email, path) in _screens) {
        testWidgets(name, (tester) async {
          DatabaseService.instance.reset();
          await startApp(tester, '/onboarding');
          await startApp(tester, path(), email: email, size: size);
          if (name == 'verify') {
            await tester.tap(find.text('Verify Code'));
            await settle(tester);
          }
          expect(find.text('Page not found'), findsNothing);
          if (folder != null) {
            debugDisableShadows = false;
            await capture(tester, '$folder/$sizeName/$name.png');
            debugDisableShadows = true;
          }
          await tester.pumpWidget(const SizedBox());
        });
      }
    });
  }
}
