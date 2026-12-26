import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jamcon/app/router/app_paths.dart';
import 'package:jamcon/app/theme/app_colors.dart';
import 'package:jamcon/services/appearance_service.dart';
import 'package:jamcon/widgets/app_button.dart';
import 'package:jamcon/widgets/motion.dart';
import 'package:jamcon/widgets/progress_motion.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/app_harness.dart';

double _opacity(WidgetTester tester, Finder child) => tester
    .widget<FadeTransition>(
      find.ancestor(of: child, matching: find.byType(FadeTransition)).first,
    )
    .opacity
    .value;

Widget _app(Widget child, {bool reduced = false}) => MaterialApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
      child: Scaffold(body: child),
    ),
  ),
);

void main() {
  setUpAll(loadFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => AppearanceService.instance.value = ThemeMode.dark);

  const list = SingleChildScrollView(
    child: Column(
      children: [
        Reveal(child: SizedBox(height: 100, child: Text('top'))),
        SizedBox(height: 1500),
        Reveal(child: SizedBox(height: 100, child: Text('below'))),
      ],
    ),
  );

  testWidgets('what is further down appears when scrolled to', (tester) async {
    await tester.pumpWidget(_app(list));
    await settle(tester);
    expect(_opacity(tester, find.text('top')), 1);
    expect(_opacity(tester, find.text('below')), 0);
    await tester.drag(find.byType(Scrollable), const Offset(0, -1400));
    await settle(tester);
    expect(_opacity(tester, find.text('below')), 1);
  });

  testWidgets('nothing moves with reduced motion', (tester) async {
    await tester.pumpWidget(
      _app(
        const Column(
          children: [
            Expanded(child: list),
            Skeleton(height: 20),
            JamSpinner(),
            SuccessMark(),
            AnimatedBorder(radius: 8, child: Text('border')),
          ],
        ),
        reduced: true,
      ),
    );
    await tester.pump();
    expect(_opacity(tester, find.text('below')), 1);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('buttons lean towards a mouse and not a finger', (tester) async {
    await tester.pumpWidget(
      _app(Center(child: AppButton('Go', onPressed: () {}))),
    );
    final rest = tester.getCenter(find.text('Go'));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(rest + const Offset(200, 10));
    await settle(tester);
    expect(tester.getCenter(find.text('Go')).dx, greaterThan(rest.dx));
    await mouse.moveTo(Offset.zero);
    await settle(tester);
    expect(tester.getCenter(find.text('Go')), rest);
  });

  testWidgets('the appearance changes everywhere and keeps the page', (
    tester,
  ) async {
    await startApp(tester, AppPaths.profile, email: 'alex.music@gmail.com');
    expect(AppColors.isDark, isTrue);
    await tester.ensureVisible(find.text('Appearance'));
    await settle(tester);
    await tester.tap(find.text('Appearance'));
    await settle(tester);
    await tester.tap(find.text('Light'));
    await settle(tester);
    expect(AppColors.isDark, isFalse);
    expect(find.text('My Profile'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('My Profile')).style!.color,
      AppPalette.light.text,
    );
    expect(
      (await SharedPreferences.getInstance()).getString('appearance'),
      'light',
    );
  });
}
