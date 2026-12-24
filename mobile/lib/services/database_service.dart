import 'dart:math';

import 'package:flutter/foundation.dart';

import '../core/utils/app_clock.dart';
import '../core/utils/formatters.dart';
import '../core/utils/helpers.dart';
import '../models/app_user.dart';
import '../models/booking.dart';
import '../models/revenue.dart';
import '../models/studio.dart';
import '../models/studio_shift.dart';
import 'auth_service.dart';
import 'demo_data.dart';

/// Database placeholder (in-memory demo data).
/// TODO(MongoDB): replace each method with an API / MongoDB call.
/// Methods are synchronous now; make them `Future` when the real DB is added.
class DatabaseService extends ChangeNotifier {
  DatabaseService._() {
    _seed();
  }
  static final DatabaseService instance = DatabaseService._();

  // TODO(MongoDB): collection "studios"
  final List<Studio> _studios = [];

  // TODO(MongoDB): collection "bookings"
  final List<Booking> _bookings = [];

  // TODO(MongoDB): collections "bookmarks", "views", "notes", "availability"
  final Set<String> _bookmarks = {};
  final List<String> _recentlyViewed = [];
  final List<String> _notes = [];
  final Map<String, ShiftAvailability> _availability = {};
  final Map<String, List<ActivityEntry>> _activity = {};

  // TODO(MongoDB): collection "notifications", with a push to the manager's
  // phone. For now they only show inside the app.
  final List<BookingNotice> _notices = [];

  static final _random = Random();

  /// Puts the demo data back.
  @visibleForTesting
  void reset() {
    _seed();
    notifyListeners();
  }

  void _seed() {
    _studios
      ..clear()
      ..addAll(DemoData.studios());
    _bookings
      ..clear()
      ..addAll(DemoData.bookings());
    _bookmarks.clear();
    _recentlyViewed
      ..clear()
      ..add('s4');
    _notes
      ..clear()
      ..addAll(DemoData.jamNotes());
    _availability
      ..clear()
      ..addAll({
        _weekdayKey('s1', DateTime.wednesday, StudioShift.evening):
            ShiftAvailability.unavailable,
        _weekdayKey('s1', DateTime.wednesday, StudioShift.night):
            ShiftAvailability.active,
      });
    _notices.clear();
    _activity
      ..clear()
      ..['s1'] = [
        const ActivityEntry(
          accepted: true,
          before: 'Accepted ',
          name: 'Raghu Dixit',
          after: "'s request for Room A",
        ),
        const ActivityEntry(
          accepted: false,
          before: 'Cancelled slot for ',
          name: 'The F16s',
          after: ' · Refunded',
        ),
      ];
  }

  // ---- Studios ----

  List<Studio> getStudios() => List.unmodifiable(_studios);

  Studio? studioById(String id) =>
      _studios.where((s) => s.id == id).firstOrNull;

  /// Finds the studio owned by this user, or creates one (first login).
  Studio studioForOwner(AppUser user) {
    // TODO(MongoDB): find studio by ownerId, insert if missing
    return _studios.firstWhere(
      (s) => s.ownerId == user.id,
      orElse: () {
        final s = Studio(
          id: 's${_studios.length + 1}',
          ownerId: user.id,
          name: '${user.name} Studio',
          location: 'Dhaka',
          ratePerShift: 1500,
        );
        _studios.add(s);
        return s;
      },
    );
  }

  void updateStudio(Studio studio) {
    // TODO(MongoDB): update studio document (rate, shifts)
    notifyListeners();
  }

  bool isBookmarked(String studioId) => _bookmarks.contains(studioId);

  void toggleBookmark(String studioId) {
    if (!_bookmarks.remove(studioId)) _bookmarks.add(studioId);
    notifyListeners();
  }

  /// The studio the artist opened last.
  Studio? get lastViewed => studioById(_recentlyViewed.last);

  void markViewed(String studioId) {
    _recentlyViewed
      ..remove(studioId)
      ..add(studioId);
    notifyListeners();
  }

  // ---- Shift availability ----

  static String _dayKey(String studioId, String date, StudioShift slot) =>
      '$studioId|$date|${slot.key}';

  static String _weekdayKey(String studioId, int weekday, StudioShift slot) =>
      '$studioId|weekday $weekday|${slot.key}';

  /// A setting for the day itself wins over the weekly pattern.
  ShiftAvailability availability(
    String studioId,
    DateTime day,
    StudioShift slot,
  ) =>
      _availability[_dayKey(studioId, formatDate(day), slot)] ??
      _availability[_weekdayKey(studioId, day.weekday, slot)] ??
      ShiftAvailability.available;

  void saveAvailability(
    String studioId,
    DateTime day,
    Map<StudioShift, ShiftAvailability> shifts, {
    required bool weekly,
  }) {
    // TODO(MongoDB): save the studio's availability
    shifts.forEach((slot, value) {
      final dayKey = _dayKey(studioId, formatDate(day), slot);
      if (weekly) {
        _availability.remove(dayKey);
        _availability[_weekdayKey(studioId, day.weekday, slot)] = value;
      } else {
        _availability[dayKey] = value;
      }
    });
    notifyListeners();
  }

  /// Whether an artist can still book [slot] on [day].
  bool isShiftOpen(Studio studio, DateTime day, StudioShift slot) {
    final start = DateTime(day.year, day.month, day.day, slot.startHour);
    return studio.shifts.contains(slot.key) &&
        availability(studio.id, day, slot) != ShiftAvailability.unavailable &&
        !isSlotBooked(studio.id, formatDate(day), slot.key) &&
        start.isAfter(AppClock.now());
  }

  bool isSlotBooked(String studioId, String date, String shift) =>
      bookingInSlot(studioId, date, shift) != null;

  /// The booking that holds a shift. A request only holds it once accepted.
  Booking? bookingInSlot(String studioId, String date, String shift) {
    // TODO(MongoDB): query bookings by studioId + date + shift
    return _bookings
        .where(
          (b) =>
              b.studioId == studioId &&
              b.date == date &&
              b.shift == shift &&
              b.status != BookingStatus.pending &&
              !b.status.isReleased,
        )
        .firstOrNull;
  }

  // ---- Bookings ----

  Booking createBooking({
    required AppUser artist,
    required Studio studio,
    required String date,
    required String shift,
    required String method,
    required String trxId,
    int? total,
    BookingStatus status = BookingStatus.pending,
  }) {
    // TODO(MongoDB): insert booking document
    final number = 1000 + _random.nextInt(9000);
    final booking = Booking(
      id: 'JC-${date.replaceAll('-', '')}-${number.toString().substring(1)}',
      reference: 'JC-$number',
      studioId: studio.id,
      studioName: studio.name,
      artistId: artist.id,
      artistName: artist.name,
      artistPhoto: artist.photo,
      room: studio.room,
      date: date,
      shift: shift,
      total: total ?? studio.ratePerShift,
      paymentMethod: method,
      trxId: trxId,
      verificationCode: _newCode(),
      status: status,
      createdAt: AppClock.now(),
    );
    _bookings.add(booking);
    if (status == BookingStatus.confirmed) _notifyManager(booking);
    notifyListeners();
    return booking;
  }

  /// Tells the studio's manager about a booking that was paid and confirmed.
  void _notifyManager(Booking booking) {
    _notices.insert(0, BookingNotice(booking));
    _log(
      booking.studioId,
      ActivityEntry(
        accepted: true,
        before: '',
        name: booking.artistName,
        after: ' booked ${booking.room}',
      ),
    );
  }

  /// The paid bookings a manager was told about, newest first. A booking that
  /// was cancelled since then is left out.
  List<BookingNotice> noticesFor(String studioId) => [
    for (final notice in _notices)
      if (notice.booking.studioId == studioId &&
          !notice.booking.status.isReleased)
        notice,
  ];

  void markNoticesRead(String studioId) {
    for (final notice in noticesFor(studioId)) {
      notice.read = true;
    }
    notifyListeners();
  }

  /// Six characters without the ones that read alike, such as `AUTH-7X9K2M`.
  static String _newCode() {
    const alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
    final random = Random.secure();
    return 'AUTH-${[for (var i = 0; i < 6; i++) alphabet[random.nextInt(alphabet.length)]].join()}';
  }

  Booking? bookingById(String id) =>
      _bookings.where((b) => b.id == id).firstOrNull;

  List<Booking> bookingsForArtist(String artistId) {
    // TODO(MongoDB): find bookings by artistId
    return _bookings
        .where((b) => b.artistId == artistId)
        .toList()
        .reversed
        .toList();
  }

  List<Booking> bookingsForStudio(String studioId) {
    // TODO(MongoDB): find bookings by studioId
    return _bookings
        .where((b) => b.studioId == studioId)
        .toList()
        .reversed
        .toList();
  }

  /// The artist's next confirmed session.
  Booking? nextBooking(String artistId) {
    final upcoming =
        _bookings
            .where(
              (b) =>
                  b.artistId == artistId &&
                  b.status.isActive &&
                  !b.day.isBefore(AppClock.today),
            )
            .toList()
          ..sort(byStart);
    return upcoming.firstOrNull;
  }

  static int byStart(Booking a, Booking b) {
    final day = a.date.compareTo(b.date);
    return day != 0 ? day : a.slot.startHour - b.slot.startHour;
  }

  void updateBookingStatus(Booking booking, BookingStatus status) {
    // TODO(MongoDB): update booking status
    booking.status = status;
    notifyListeners();
  }

  /// The manager's answer to a request.
  void answerRequest(Booking booking, {required bool accept}) {
    _log(
      booking.studioId,
      ActivityEntry(
        accepted: accept,
        before: accept ? 'Accepted ' : 'Rejected ',
        name: booking.artistName,
        after: "'s request for ${booking.room}",
      ),
    );
    updateBookingStatus(
      booking,
      accept ? BookingStatus.confirmed : BookingStatus.rejected,
    );
  }

  /// Finds a confirmed booking by its `AUTH-…` code or its `JC-…` reference.
  Booking? findByCode(String studioId, String input) {
    // TODO(MongoDB): verify the code on the server
    String clean(String s) =>
        s.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
    final code = clean(input);
    if (code.isEmpty) return null;
    return _bookings
        .where(
          (b) =>
              b.studioId == studioId &&
              b.status.isActive &&
              (clean(b.verificationCode) == code || clean(b.reference) == code),
        )
        .firstOrNull;
  }

  // ---- JamNotes ----

  List<String> get notes => List.unmodifiable(_notes);

  void saveNotes(List<String> notes) {
    _notes
      ..clear()
      ..addAll(notes);
    notifyListeners();
  }

  // ---- Studio dashboard and revenue ----

  /// Only the demo studio has sample figures. A new studio starts at zero.
  static bool _hasSamples(String studioId) => studioId == 's1';

  List<ActivityEntry> activityFor(String studioId) =>
      List.unmodifiable(_activity[studioId] ?? const []);

  void _log(String studioId, ActivityEntry entry) =>
      (_activity[studioId] ??= []).insert(0, entry);

  /// TODO(MongoDB): sum the studio's payments instead of these sample figures.
  RevenueSummary revenue(String studioId, RevenuePeriod period) =>
      _hasSamples(studioId)
      ? _sampleRevenue(period)
      : const RevenueSummary(completed: 0, pending: 0, refunds: 0);

  static RevenueSummary _sampleRevenue(RevenuePeriod period) =>
      switch (period) {
        RevenuePeriod.today => const RevenueSummary(
          completed: 4800,
          pending: 2400,
          refunds: 0,
          change: 4.1,
        ),
        RevenuePeriod.week => const RevenueSummary(
          completed: 18400,
          pending: 4400,
          refunds: 2000,
          change: 8.6,
        ),
        RevenuePeriod.month => const RevenueSummary(
          completed: 72400,
          pending: 18100,
          refunds: 8000,
          change: 12.4,
        ),
        RevenuePeriod.allTime => const RevenueSummary(
          completed: 212000,
          pending: 18100,
          refunds: 9900,
        ),
      };

  /// Monday to Sunday, as a share of the best day.
  List<double> weeklyTrend(String studioId) => _hasSamples(studioId)
      ? const [.4, .55, .85, .6, .9, 1, .75]
      : List.filled(7, 0);

  /// Bookings from before the sample data starts.
  int totalBookings(String studioId) =>
      bookingsForStudio(studioId).length + (_hasSamples(studioId) ? 148 : 0);

  /// The figures on the artist's profile. The demo artist has a history that
  /// is older than the sample bookings.
  ({int bookings, int studios, int hours}) artistStats(String artistId) {
    final kept = bookingsForArtist(artistId).where((b) => !b.status.isReleased);
    final played = kept.where((b) => b.status == BookingStatus.completed);
    final demo = artistId == AuthService.demoArtistId;
    return (
      bookings: kept.length + (demo ? 9 : 0),
      studios: {for (final b in kept) b.studioId}.length + (demo ? 2 : 0),
      hours: played.length * StudioShift.hours + (demo ? 33 : 0),
    );
  }

  List<RevenueTransaction> transactions(String studioId) {
    if (!_hasSamples(studioId)) return const [];
    final today = AppClock.today;
    String day(int back) {
      final d = DateTime(today.year, today.month, today.day - back);
      return '${d.day} ${Format.month(d)}';
    }

    return [
      RevenueTransaction(
        'Kabeer & Band',
        'Today, ${day(0)}',
        2400,
        TransactionStatus.received,
      ),
      RevenueTransaction(
        'Siddharth Verma',
        'Today, ${day(0)}',
        1800,
        TransactionStatus.received,
      ),
      RevenueTransaction(
        'Aria G',
        '${day(1)} · Pending Book',
        1200,
        TransactionStatus.pending,
      ),
      RevenueTransaction(
        'The F16s',
        '${day(2)} · Cancelled',
        -2000,
        TransactionStatus.refunded,
      ),
    ];
  }
}
