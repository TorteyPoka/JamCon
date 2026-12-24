import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jamcon/app/router/app_paths.dart';
import 'package:jamcon/models/booking.dart';
import 'package:jamcon/models/studio_shift.dart';
import 'package:jamcon/services/auth_service.dart';
import 'package:jamcon/services/database_service.dart';
import 'package:jamcon/widgets/app_toggle.dart';

import 'support/app_harness.dart';

const _artist = AuthService.demoArtistId;
const _manager = AuthService.demoManagerId;
final _db = DatabaseService.instance;

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await settle(tester);
}

Future<void> tapText(WidgetTester tester, String text) =>
    tap(tester, find.text(text).last);

void main() {
  setUpAll(loadFonts);

  group('getting in', () {
    testWidgets('splash leads to onboarding, then login', (tester) async {
      await startApp(tester, AppPaths.splash);
      await tester.pump(const Duration(seconds: 2));
      await settle(tester);
      await tapText(tester, 'Get Started');
      expect(find.text('Welcome Back'), findsOneWidget);
    });

    testWidgets('sign in checks its input, then opens home', (tester) async {
      await startApp(tester, AppPaths.login);
      await tapText(tester, 'Sign In');
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(0), _artist);
      await tester.enterText(find.byType(TextField).at(1), 'password');
      await tapText(tester, 'Sign In');
      expect(find.text('Hey, Alex!'), findsOneWidget);
    });

    testWidgets('a new studio starts with an empty dashboard', (tester) async {
      await startApp(tester, AppPaths.login);
      await tapText(tester, 'Register');
      await tapText(tester, 'Studio');
      await tester.enterText(find.byType(TextField).at(0), 'Nadia Khan');
      await tester.enterText(find.byType(TextField).at(1), 'nadia@example.com');
      await tester.enterText(find.byType(TextField).at(2), 'password');
      await tapText(tester, 'Create Account');
      expect(find.text('Hello, Nadia!'), findsOneWidget);
      expect(find.text('No sessions today.'), findsOneWidget);
    });

    testWidgets('each role stays in its own part', (tester) async {
      final router = await startApp(tester, AppPaths.home);
      expect(find.text('Welcome Back'), findsOneWidget);
      await tester.runAsync(
        () => AuthService.instance.signIn(email: _manager, password: 'x'),
      );
      await settle(tester);
      router.go(AppPaths.home);
      await settle(tester);
      expect(find.text('Hello, Habib!'), findsOneWidget);
    });
  });

  group('artist', () {
    testWidgets('books a shift from the studio page to the ticket', (
      tester,
    ) async {
      await startApp(tester, AppPaths.studio('s1'), email: _artist);
      await tapText(tester, 'Book Now');
      await tapText(tester, 'Afternoon session');
      await tapText(tester, 'Continue');
      expect(find.text('Wed, 23 Oct 2024'), findsOneWidget);
      await tapText(tester, 'Pay ৳750 Advance');
      await tapText(tester, 'Pay Now (৳750)');
      expect(find.text('Booking Confirmed!'), findsOneWidget);

      final booking = _db.bookingInSlot(
        's1',
        '2024-10-23',
        StudioShift.afternoon.key,
      )!;
      expect(booking.artistId, _artist);
      expect(booking.advanceAmount, 750);
      await tapText(tester, 'View Ticket & QR');
      expect(find.text(booking.verificationCode), findsOneWidget);
      await tap(tester, find.byTooltip('Back'));
      await tapText(tester, 'Back to Home');
      expect(find.text('Upcoming Booking'), findsOneWidget);
    });

    testWidgets('a taken shift cannot be paid for', (tester) async {
      await startApp(
        tester,
        // Held by "Kabeer & Band".
        AppPaths.payment('s1', testNow, StudioShift.evening),
        email: _artist,
      );
      final before = _db.bookingsForArtist(_artist).length;
      await tapText(tester, 'Pay Now (৳750)');
      expect(find.textContaining('just taken'), findsOneWidget);
      expect(_db.bookingsForArtist(_artist).length, before);
    });

    testWidgets('searches and filters studios', (tester) async {
      await startApp(tester, AppPaths.studios, email: _artist);
      await tapText(tester, 'Price');
      await tapText(tester, 'Up to ৳800/hr');
      expect(find.text('Audio Temple'), findsOneWidget);
      expect(find.text('Beat Route Arena'), findsNothing);
      await tester.enterText(find.byType(TextField), 'nothing here');
      await settle(tester);
      await tapText(tester, 'Clear Filters');
      expect(find.text('Beat Route Arena'), findsOneWidget);
    });

    testWidgets('edits, adds and clears notes', (tester) async {
      await startApp(tester, AppPaths.jamNotes, email: _artist);
      await tapText(tester, 'Own track 1');
      await tester.enterText(find.byType(TextField), 'Opening song');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await settle(tester);
      expect(_db.notes[3], 'Opening song');
      await tester.tapAt(const Offset(100, 500));
      await settle(tester);
      await tester.enterText(find.byType(TextField), 'Encore');
      await tapText(tester, 'Clear');
      expect(_db.notes, isEmpty);
      await tapText(tester, 'Undo');
      expect(_db.notes, hasLength(7));
      expect(find.text('Encore'), findsOneWidget);
    });

    testWidgets('cancels a booking', (tester) async {
      await startApp(tester, AppPaths.bookings, email: _artist);
      await tapText(tester, 'Audio Temple');
      await tapText(tester, 'Cancel Booking');
      await tapText(tester, 'Cancel Booking');
      expect(find.text('CANCELLED'), findsOneWidget);
      expect(find.text('ACCESS CODE'), findsNothing);
    });

    testWidgets('profile history, editing and log out', (tester) async {
      await startApp(tester, AppPaths.profile, email: _artist);
      await tapText(tester, 'Edit Profile');
      await tester.enterText(find.byType(TextField).at(0), 'Alex Jones');
      await tapText(tester, 'Save Changes');
      expect(find.text('Alex Jones'), findsOneWidget);
      AuthService.instance.updateProfile(name: 'Alex Johnson');
      await tapText(tester, 'Booking History');
      expect(find.text('Vocal Booth Pro'), findsOneWidget);
      await tapText(tester, 'Profile');
      // Wait for the message over the button to go away.
      await tester.pump(const Duration(seconds: 3));
      await settle(tester);
      await tapText(tester, 'Log Out');
      await tapText(tester, 'Log Out');
      expect(find.text('Welcome Back'), findsOneWidget);
    });

    testWidgets('deletes the account after asking', (tester) async {
      await startApp(tester, AppPaths.profile, email: _artist);
      await tapText(tester, 'Edit Profile');
      await tapText(tester, 'Delete Account');
      expect(find.text('Delete Account?'), findsOneWidget);
      await tapText(tester, 'Delete Account');
      expect(find.text('Welcome Back'), findsOneWidget);
    });
  });

  group('refunds', () {
    test('end 24 hours before the session', () {
      final booking = _db.bookingsForArtist(_artist).first;
      final start = booking.start;
      expect(
        booking.refundableAt(start.subtract(const Duration(hours: 24))),
        isTrue,
      );
      expect(
        booking.refundableAt(start.subtract(const Duration(hours: 23))),
        isFalse,
      );
    });
  });

  group('manager', () {
    testWidgets('is told about a booking as soon as it is paid', (
      tester,
    ) async {
      await startApp(
        tester,
        AppPaths.payment('s1', testNow, StudioShift.afternoon),
        email: _artist,
      );
      await tapText(tester, 'Pay Now (৳750)');
      expect(find.text('Booking Confirmed!'), findsOneWidget);
      final paid = _db.bookingInSlot(
        's1',
        '2024-10-23',
        StudioShift.afternoon.key,
      )!;
      expect(paid.status, BookingStatus.confirmed);

      // The same phone, now with the manager signed in.
      await tester.runAsync(
        () => AuthService.instance.signIn(email: _manager, password: 'x'),
      );
      await settle(tester);
      expect(find.textContaining(' booked Room A'), findsOneWidget);
      await tap(tester, find.byTooltip('Notifications, 1 new'));
      expect(find.text('New Bookings'), findsOneWidget);
      if (Platform.environment['SCREENSHOT_DIR'] case final folder?) {
        await capture(tester, '$folder/notifications.png');
      }
      await tap(tester, find.text('Alex Johnson · Room A'));
      expect(find.text('Studio Bookings'), findsOneWidget);
      expect(find.text(paid.reference), findsOneWidget);
      await tapText(tester, 'Dashboard');
      expect(find.byTooltip('Notifications'), findsOneWidget);

      // Other studios hear nothing about it.
      expect(_db.noticesFor('s2'), isEmpty);
    });

    testWidgets('is told about a cancellation', (tester) async {
      await startApp(tester, AppPaths.bookings, email: _artist);
      await tapText(tester, 'Audio Temple');
      await tapText(tester, 'Cancel Booking');
      await tapText(tester, 'Cancel Booking');
      await tester.runAsync(
        () => AuthService.instance.signIn(email: _manager, password: 'x'),
      );
      await settle(tester);
      await tap(tester, find.byTooltip('Notifications, 1 new'));
      expect(find.text('Cancellations'), findsOneWidget);
      await tap(tester, find.text('Alex Johnson · Room A'));
      expect(find.text('CANCELLED'), findsWidgets);
    });

    testWidgets('takes the rest of the price at the desk', (tester) async {
      await startApp(tester, AppPaths.verify('JC-1903'), email: _manager);
      await tapText(tester, 'Verify Code');
      await tapText(tester, 'Mark ৳1,750 as Paid');
      expect(find.text('Payment Status: Paid in full'), findsOneWidget);
      expect(find.text('Mark ৳1,750 as Paid'), findsNothing);
    });

    testWidgets('verifies a code and starts the session', (tester) async {
      await startApp(tester, AppPaths.activeJams, email: _manager);
      await tapText(tester, 'Meera Sen');
      await tester.enterText(find.byType(TextField), 'JC-0000');
      await tapText(tester, 'Verify Code');
      expect(find.text('No confirmed booking has this code.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'jc 1903');
      await tapText(tester, 'Verify Code');
      await tapText(tester, 'Start Session (Check-In)');
      expect(find.text('IN PROGRESS'), findsNWidgets(2));
      final booking = _db
          .bookingsForStudio('s1')
          .firstWhere((b) => b.reference == 'JC-1903');
      expect(booking.status, BookingStatus.inProgress);
    });

    testWidgets('a blocked shift is closed for artists', (tester) async {
      await startApp(tester, AppPaths.shifts, email: _manager);
      final studio = _db.studioById('s1')!;
      expect(_db.isShiftOpen(studio, testNow, StudioShift.morning), isTrue);
      await tapText(tester, 'Morning session');
      await tapText(tester, 'Morning session');
      await tapText(tester, 'Save Changes');
      expect(_db.isShiftOpen(studio, testNow, StudioShift.morning), isFalse);
      final nextWeek = testNow.add(const Duration(days: 7));
      expect(_db.isShiftOpen(studio, nextWeek, StudioShift.morning), isFalse);
    });

    testWidgets('unsaved shifts ask before leaving', (tester) async {
      await startApp(tester, AppPaths.shifts, email: _manager);
      await tapText(tester, 'Morning session');
      await tap(tester, find.byTooltip('Back'));
      expect(find.text('Discard Changes?'), findsOneWidget);
      await tapText(tester, 'Discard');
      expect(find.text('Log Out Habib Rehman'), findsOneWidget);
    });

    testWidgets('changes the price and a facility', (tester) async {
      await startApp(tester, AppPaths.manageStudio, email: _manager);
      await tapText(tester, 'Change Price');
      await tester.enterText(find.byType(TextField), '900');
      await tapText(tester, 'Save Changes');
      expect(_db.studioById('s1')!.ratePerShift, 2700);
      await tap(tester, find.byType(AppToggle).first);
      expect(_db.studioById('s1')!.facilities['AC'], isFalse);
    });

    testWidgets('switches the revenue period', (tester) async {
      await startApp(tester, AppPaths.dashboard, email: _manager);
      await tapText(tester, 'Revenue Summary');
      expect(find.text('৳98,500'), findsOneWidget);
      await tapText(tester, 'Week');
      expect(find.text('৳24,800'), findsOneWidget);
      await tapText(tester, 'Request Payout');
      await tapText(tester, 'Request');
      expect(find.text('Payout requested'), findsOneWidget);
    });
  });
}
