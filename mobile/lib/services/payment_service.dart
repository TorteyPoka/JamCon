import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/utils/helpers.dart';
import '../models/booking.dart';
import '../models/booking_quote.dart';
import 'auth_service.dart';
import 'backend/backend.dart';
import 'database_service.dart';

/// Pays the advance with bKash. The server holds the shift, talks to bKash and
/// confirms the booking; the app only opens the page and asks for the result.
class PaymentService {
  PaymentService._();
  static final PaymentService instance = PaymentService._();

  /// Only checks the format. Used by the old prototype.
  Future<bool> verifyTransaction(String trxId, int amount) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return trxId.trim().length >= 6;
  }

  /// Books and pays for [quote]. Throws a [UserProblem] when it was not paid.
  Future<Booking> book(BookingQuote quote) async {
    final db = DatabaseService.instance;
    final remote = db.remote;
    if (remote == null) return _bookDemo(quote);

    final (:uid, :advance) = await remote.holdShift(
      quote.studio.id,
      quote.day,
      quote.shift,
    );
    if (advance != quote.advance) {
      await remote.releaseHold(uid);
      await AuthService.instance.refresh();
      throw const UserProblem('The price has changed. Check the new amount.');
    }
    final page = await remote.startPayment(uid);
    if (page == null) {
      await AuthService.instance.refresh();
      if (db.bookingByUid(uid) case final booking?) return booking;
      throw const UserProblem('The shift is booked. Look under Bookings.');
    }
    final back = _nextResume();
    if (!await launchUrl(page, mode: LaunchMode.externalApplication)) {
      throw const UserProblem('Could not open bKash. Try again.');
    }
    await back;
    // bKash and the server may need a moment longer than the way back.
    for (var attempt = 0; attempt < 3; attempt++) {
      if (attempt > 0) await Future<void>.delayed(const Duration(seconds: 2));
      if (!await remote.isPaid(uid)) continue;
      await AuthService.instance.refresh();
      final booking = db.bookingByUid(uid);
      if (booking != null) return booking;
    }
    throw const UserProblem(
      'The payment is not complete. Your shift is held for 10 minutes.',
    );
  }

  /// Completes when the user is back in the app.
  static Future<void> _nextResume() {
    final done = Completer<void>();
    late final AppLifecycleListener listener;
    listener = AppLifecycleListener(
      onResume: () {
        listener.dispose();
        done.complete();
      },
    );
    return done.future;
  }

  /// No money moves.
  Future<Booking> _bookDemo(BookingQuote quote) async {
    final db = DatabaseService.instance;
    if (!db.isShiftOpen(quote.studio, quote.day, quote.shift)) {
      throw const UserProblem('This shift was just taken. Pick another.');
    }
    await Future.delayed(const Duration(milliseconds: 700));
    return db.createBooking(
      artist: AuthService.instance.currentUser!,
      studio: quote.studio,
      date: formatDate(quote.day),
      shift: quote.shift.key,
      method: 'bKash',
      trxId: 'DEMO${100000 + Random().nextInt(900000)}',
      total: quote.total,
      status: BookingStatus.confirmed,
    );
  }
}
