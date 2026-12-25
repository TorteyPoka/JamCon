import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jamcon/app/app.dart';
import 'package:jamcon/app/router/app_router.dart';
import 'package:jamcon/core/utils/app_clock.dart';
import 'package:jamcon/services/auth_service.dart';
import 'package:jamcon/services/database_service.dart';

const phone = Size(390, 844);

/// A Wednesday morning, as in the design's calendars.
final testNow = DateTime(2024, 10, 23, 9);

Future<void> loadFonts() async {
  // Where the map keeps its tiles.
  TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (_) async => Directory.systemTemp.path,
      );
  await (FontLoader(
    'MaterialIcons',
  )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  const files = {
    'Sora': 'Sora.ttf',
    'Geist': 'Geist.ttf',
    'Inter': 'Inter-Subset.ttf',
    'Roboto': 'Roboto-Medium-Subset.ttf',
    'Taka': 'Taka-Subset.ttf',
  };
  for (final MapEntry(key: family, value: file) in files.entries) {
    await (FontLoader(
      family,
    )..addFont(rootBundle.load('assets/fonts/$file'))).load();
  }
}

/// Starts the app on [path], signed in as [email] if given.
Future<GoRouter> startApp(
  WidgetTester tester,
  String path, {
  String? email,
  Size size = phone,
}) async {
  AppClock.now = () => testNow;
  DatabaseService.instance.reset();
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size
    // The status bar and the home indicator of the design's frames.
    ..padding = const FakeViewPadding(top: 44, bottom: 29)
    ..viewPadding = const FakeViewPadding(top: 44, bottom: 29);
  addTearDown(tester.view.reset);

  await tester.runAsync(() async {
    await AuthService.instance.signOut();
    if (email != null) {
      await AuthService.instance.signIn(email: email, password: 'password');
    }
  });
  final router = AppRouter.create(initialLocation: path);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    RepaintBoundary(
      key: const ValueKey('screen'),
      child: JamConApp(key: UniqueKey(), router: router),
    ),
  );
  await settle(tester);
  return router;
}

/// Runs animations for a second. `pumpAndSettle` never returns on the
/// onboarding screen, whose dots loop.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Saves what is on screen as a PNG.
Future<void> capture(WidgetTester tester, String path) async {
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      await precacheImage((element.widget as Image).image, element);
    }
    for (final element in find.byType(DecoratedBox).evaluate()) {
      final decoration = (element.widget as DecoratedBox).decoration;
      if (decoration is BoxDecoration && decoration.image != null) {
        await precacheImage(decoration.image!.image, element);
      }
    }
    for (final element in find.byType(Ink).evaluate()) {
      final decoration = (element.widget as Ink).decoration;
      if (decoration is BoxDecoration && decoration.image != null) {
        await precacheImage(decoration.image!.image, element);
      }
    }
    // SVG icons decode outside of the test's fake clock.
    await Future<void>.delayed(const Duration(milliseconds: 60));
  });
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('screen')),
    );
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File(path).create(recursive: true);
    await File(path).writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}
