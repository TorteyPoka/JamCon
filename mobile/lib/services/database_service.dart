import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show RealtimeChannel;

import '../core/constants/app_constants.dart';
import '../core/utils/app_clock.dart';
import '../core/utils/formatters.dart';
import '../core/utils/helpers.dart';
import '../models/app_user.dart';
import '../models/booking.dart';
import '../models/complaint.dart';
import '../models/revenue.dart';
import '../models/studio.dart';
import '../models/studio_shift.dart';
import 'auth_service.dart';
import 'backend/backend.dart';
import 'backend/remote_store.dart';
import 'demo_data.dart';
import 'preferences_service.dart';

/// What the signed-in person sees. The screens read from this copy; changes go
/// to Supabase as well. Without a backend it holds the sample data.
class DatabaseService extends ChangeNotifier {
  DatabaseService._() {
    if (remote == null) _seed();
  }
  static final DatabaseService instance = DatabaseService._();

  final RemoteStore? remote = Backend.client == null
      ? null
      : RemoteStore(Backend.client!);

  /// Shows a message about a change that could not be saved.
  void Function(String message)? onProblem;

  final List<Studio> _studios = [];
  final List<Booking> _bookings = [];
  final Set<String> _bookmarks = {};
  final List<String> _recentlyViewed = [];
  final List<String> _notes = [];
  final Map<String, String> _sessionNotes = {};
  Map<String, String> _noteDrafts = {};
  final List<Complaint> _complaints = [];
  final Map<String, ShiftAvailability> _availability = {};
  final Map<String, List<ActivityEntry>> _activity = {};
  final List<BookingNotice> _notices = [];
  int _payoutBalance = 0;
  DateTime? _loadedAt;
  RealtimeChannel? _channel;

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
    _sessionNotes.clear();
    _complaints
      ..clear()
      ..addAll(DemoData.complaints());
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

  // ---- Loading from Supabase ----

  /// Fetches everything again. With [cachedFirst] the copy on the phone is
  /// used if there is one, so that the app also opens without a connection.
  Future<AppUser> load({bool cachedFirst = false}) async {
    final remote = this.remote!;
    _noteDrafts = await remote.noteDrafts();
    if (!cachedFirst) await _sendNoteDrafts();
    var snapshot = cachedFirst ? await remote.cached() : null;
    if (snapshot == null) {
      snapshot = await remote.load();
      _loadedAt = DateTime.now();
      unawaited(remote.cache(snapshot));
    }
    _apply(snapshot);
    _channel ??= remote.listen(AuthService.instance.refresh);
    return remote.userOf(snapshot);
  }

  bool get isStale =>
      _loadedAt == null ||
      DateTime.now().difference(_loadedAt!) > const Duration(minutes: 1);

  void _apply(Snapshot data) {
    List<Map<dynamic, dynamic>> rows(String key) =>
        (data[key] as List).cast<Map<dynamic, dynamic>>();
    final remote = this.remote!;
    _studios
      ..clear()
      ..addAll(rows('studios').map(remote.studioOf));
    // The screens expect the oldest first.
    _bookings
      ..clear()
      ..addAll(rows('bookings').reversed.map(remote.bookingOf));
    _bookmarks
      ..clear()
      ..addAll(rows('bookmarks').map((r) => '${r['studio_id']}'));
    _recentlyViewed
      ..clear()
      ..addAll(rows('views').map((r) => '${r['studio_id']}'));
    _notes
      ..clear()
      ..addAll((data['notes'] as List).cast<String>());
    _sessionNotes
      ..clear()
      ..addAll({
        for (final row in data['session_notes'] as List? ?? const [])
          '${row['booking_id']}': '${row['body']}',
      });
    _noteDrafts.forEach(_putNote);
    _complaints
      ..clear()
      ..addAll([
        for (final row in data['complaints'] as List? ?? const [])
          remote.complaintOf(row as Map),
      ]);
    _availability.clear();
    for (final row in rows('shift_settings')) {
      final studio = '${row['studio_id']}';
      final slot = StudioShift.values.byName('${row['slot']}');
      final key = row['day'] == null
          ? _weekdayKey(studio, row['weekday'] as int, slot)
          : _dayKey(studio, '${row['day']}', slot);
      _availability[key] = ShiftAvailability.values.byName('${row['status']}');
    }
    final byUid = {for (final b in _bookings) b.uid: b};
    _notices
      ..clear()
      ..addAll([
        for (final row in rows('notifications'))
          if (byUid[row['booking_id']] case final booking?)
            BookingNotice(
              booking,
              cancelled: row['kind'] == 'booking_cancelled',
              read: row['read_at'] != null,
            ),
      ]);
    _payoutBalance = data['payout_balance'] as int? ?? 0;
    PreferencesService.instance.load(
      topics: Map<String, dynamic>.from(
        (data['profile'] as Map)['notifications'] as Map,
      ),
      payout: data['payout_account'] as Map?,
    );
    notifyListeners();
  }

  /// Forgets everything about the person who signed out.
  Future<void> clear() async {
    final channel = _channel;
    _channel = null;
    _loadedAt = null;
    for (final list in [_studios, _bookings, _recentlyViewed, _notes]) {
      list.clear();
    }
    _bookmarks.clear();
    _notices.clear();
    _availability.clear();
    _openShifts.clear();
    _sessionNotes.clear();
    _complaints.clear();
    if (_noteDrafts.isNotEmpty) await _sendNoteDrafts();
    _noteDrafts = {};
    if (channel != null) await remote!.stopListening(channel);
    await remote!.clearCache();
  }

  /// Saves a change that already shows on the screen. If that fails, says so
  /// and goes back to what is saved.
  Future<void> save(Future<void> Function(RemoteStore remote) change) async {
    final remote = this.remote;
    if (remote == null) return;
    try {
      await change(remote);
    } catch (e) {
      debugPrint('Saving failed: $e');
      onProblem?.call(describeError(e, fallback: 'Could not save. Try again.'));
      await AuthService.instance.refresh();
    }
  }

  // ---- Studios ----

  List<Studio> getStudios() => List.unmodifiable(_studios);

  /// The studios artists can book, the most popular first.
  List<Studio> get popularStudios {
    final studios = _studios.where((s) => s.visible).toList();
    // Keeps the order of equally popular studios.
    return [
      for (final (_, studio)
          in studios.indexed.toList()..sort((a, b) {
            final order = b.$2.popularity.compareTo(a.$2.popularity);
            return order != 0 ? order : a.$1 - b.$1;
          }))
        studio,
    ];
  }

  List<Studio> get bookmarkedStudios => [
    for (final studio in _studios)
      if (studio.visible && isBookmarked(studio.id)) studio,
  ];

  Studio? studioById(String id) =>
      _studios.where((s) => s.id == id).firstOrNull;

  /// Finds the studio owned by this user, or creates one (first login).
  Studio studioForOwner(AppUser user) {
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
    notifyListeners();
    save((remote) => remote.saveStudio(studio));
  }

  Future<void> addStudioPhoto(Studio studio, Uint8List photo) async {
    if (remote == null) {
      studio.addedPhotos.add(photo);
      return notifyListeners();
    }
    await save((remote) => remote.addStudioPhoto(studio, photo));
    await AuthService.instance.refresh();
  }

  Future<void> removeStudioPhoto(Studio studio, String url) async {
    studio.photos.remove(url);
    notifyListeners();
    await save((remote) => remote.removeStudioPhoto(studio, url));
  }

  bool isBookmarked(String studioId) => _bookmarks.contains(studioId);

  void toggleBookmark(String studioId) {
    if (!_bookmarks.remove(studioId)) _bookmarks.add(studioId);
    notifyListeners();
    final saved = _bookmarks.contains(studioId);
    save((remote) => remote.setBookmark(studioId, saved));
  }

  /// The studio the artist opened last.
  Studio? get lastViewed =>
      _recentlyViewed.reversed.map(studioById).nonNulls.firstOrNull;

  void markViewed(String studioId) {
    _recentlyViewed
      ..remove(studioId)
      ..add(studioId);
    notifyListeners();
    save((remote) => remote.markViewed(studioId));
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
    save((remote) => remote.saveShifts(studioId, day, shifts, weekly: weekly));
  }

  /// The open shifts of a studio by `studio|date`, as far as they are loaded.
  final Map<String, Set<StudioShift>> _openShifts = {};

  /// Loads which shifts artists can book in the two weeks from [day].
  Future<void> loadShifts(String studioId, DateTime day) async {
    final remote = this.remote;
    if (remote == null) return;
    final open = await remote.openShifts(
      studioId,
      day,
      AppConstants.bookingWindowDays,
    );
    for (final MapEntry(:key, :value) in open.entries) {
      _openShifts['$studioId|$key'] = value;
    }
    notifyListeners();
  }

  /// Loads the open shifts of every studio on [day].
  Future<void> loadOpenStudios(DateTime day) async {
    final remote = this.remote;
    if (remote == null) return;
    final open = await remote.openStudios(day);
    for (final studio in _studios) {
      _openShifts['${studio.id}|${formatDate(day)}'] = open[studio.id] ?? {};
    }
    notifyListeners();
  }

  bool shiftsLoaded(String studioId, DateTime day) =>
      remote == null || _openShifts.containsKey('$studioId|${formatDate(day)}');

  /// Whether an artist can still book [slot] on [day].
  bool isShiftOpen(Studio studio, DateTime day, StudioShift slot) {
    final start = DateTime(day.year, day.month, day.day, slot.startHour);
    if (remote != null) {
      final open = _openShifts['${studio.id}|${formatDate(day)}'];
      return (open?.contains(slot) ?? false) && start.isAfter(AppClock.now());
    }
    return studio.shifts.contains(slot.key) &&
        availability(studio.id, day, slot) != ShiftAvailability.unavailable &&
        !isSlotBooked(studio.id, formatDate(day), slot.key) &&
        start.isAfter(AppClock.now());
  }

  bool isSlotBooked(String studioId, String date, String shift) =>
      bookingInSlot(studioId, date, shift) != null;

  /// The booking that holds a shift. A request only holds it once accepted.
  Booking? bookingInSlot(String studioId, String date, String shift) {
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

  /// What a manager was told about, newest first. The first notice about a
  /// booking that was cancelled since then is left out.
  List<BookingNotice> noticesFor(String studioId) => [
    for (final notice in _notices)
      if (notice.booking.studioId == studioId &&
          notice.cancelled == notice.booking.status.isReleased)
        notice,
  ];

  void markNoticesRead(String studioId) {
    for (final notice in noticesFor(studioId)) {
      notice.read = true;
    }
    notifyListeners();
    save((remote) => remote.markNotificationsRead());
  }

  /// Six characters without the ones that read alike, such as `AUTH-7X9K2M`.
  static String _newCode() {
    const alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
    final random = Random.secure();
    return 'AUTH-${[for (var i = 0; i < 6; i++) alphabet[random.nextInt(alphabet.length)]].join()}';
  }

  Booking? bookingById(String id) =>
      _bookings.where((b) => b.id == id).firstOrNull;

  Booking? bookingByUid(String uid) =>
      _bookings.where((b) => b.uid == uid).firstOrNull;

  List<Booking> bookingsForArtist(String artistId) {
    return _bookings
        .where((b) => b.artistId == artistId)
        .toList()
        .reversed
        .toList();
  }

  List<Booking> bookingsForStudio(String studioId) {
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

  int _expired = 0;

  /// Updates the screens when the shift of a confirmed booking has ended.
  void checkExpired() {
    final expired = _bookings
        .where((b) => b.status == BookingStatus.expired)
        .length;
    if (expired == _expired) return;
    _expired = expired;
    notifyListeners();
  }

  /// Changes the sample data only.
  void updateBookingStatus(Booking booking, BookingStatus status) {
    booking.status = status;
    notifyListeners();
  }

  /// Runs [change] on the server and loads the result. Without a backend it
  /// changes the sample data with [demo].
  Future<void> _change(
    Future<void> Function(RemoteStore remote) change,
    void Function() demo,
  ) async {
    if (remote case final remote?) {
      await change(remote);
      await AuthService.instance.refresh();
    } else {
      demo();
      notifyListeners();
    }
  }

  /// Artists get the advance back until 24 hours before the session.
  Future<void> cancelBooking(Booking booking) =>
      _change((remote) => remote.cancelBooking(booking.uid), () {
        booking
          ..status = BookingStatus.cancelled
          ..refunded = booking.refundableAt(AppClock.now());
        _notices.insert(0, BookingNotice(booking, cancelled: true));
        _log(
          booking.studioId,
          ActivityEntry(
            accepted: false,
            before: 'Cancelled slot for ',
            name: booking.artistName,
            after: booking.refunded ? ' · Refunded' : '',
          ),
        );
      });

  /// Finds the studio's booking by its `AUTH-…` code or `JC-…` reference.
  Future<Booking?> findByCode(String studioId, String input) async {
    if (remote case final remote?) {
      final uid = await remote.verifyCode(input);
      if (uid == null) return null;
      Booking? find() => _bookings.where((b) => b.uid == uid).firstOrNull;
      if (find() == null) await AuthService.instance.refresh();
      return find();
    }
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

  Future<void> startSession(Booking booking, String code) => _change(
    (remote) => remote.startSession(booking.uid, code),
    () => booking.status = BookingStatus.inProgress,
  );

  Future<void> completeSession(Booking booking) => _change(
    (remote) => remote.completeSession(booking.uid),
    () => booking.status = BookingStatus.completed,
  );

  /// The studio received the rest of the price at the desk.
  Future<void> markDeskPaid(Booking booking) => _change(
    (remote) => remote.markDeskPaid(booking.uid),
    () => booking.deskPaid = true,
  );

  // ---- Ratings ----

  StudioReview? reviewOf(Booking booking) =>
      studioById(booking.studioId)?.reviews
          .where((r) => r.bookingUid == booking.noteKey)
          .firstOrNull;

  /// The last session the artist has not rated, for a month afterwards.
  Booking? sessionToRate(String artistId) {
    final sessions = [
      for (final b in _bookings)
        if (b.artistId == artistId &&
            b.status == BookingStatus.completed &&
            AppClock.now().difference(b.start).inDays < 30 &&
            studioById(b.studioId) != null &&
            reviewOf(b) == null)
          b,
    ]..sort(byStart);
    return sessions.lastOrNull;
  }

  Future<void> rateSession(Booking booking, int stars, String comment) =>
      _change((remote) => remote.rateStudio(booking.uid, stars, comment), () {
        final studio = studioById(booking.studioId)!;
        final old = reviewOf(booking);
        final before = studio.rating * studio.reviewCount - (old?.rating ?? 0);
        studio.reviews
          ..remove(old)
          ..insert(
            0,
            StudioReview(
              bookingUid: booking.noteKey,
              rating: stars,
              author: booking.artistName,
              when: 'just now',
              text: comment,
            ),
          );
        if (old == null) studio.reviewCount++;
        studio.rating =
            ((before + stars) / studio.reviewCount * 10).round() / 10;
      });

  // ---- Complaints ----

  /// An artist's own complaints, or all of them for an admin.
  List<Complaint> get complaints => [
    for (final complaint in _complaints)
      if (AuthService.instance.currentUser case final user?)
        if (user.role == UserRole.admin || complaint.authorId == user.id)
          complaint,
  ];

  Future<void> fileComplaint(
    ComplaintTopic topic,
    String body, {
    Studio? studio,
    Booking? booking,
  }) => _change(
    (remote) => remote.fileComplaint(
      topic,
      body,
      studioId: studio?.id,
      bookingUid: booking?.uid,
    ),
    () => _complaints.insert(
      0,
      Complaint(
        id: 'c${_complaints.length + 1}',
        authorId: AuthService.instance.currentUser!.id,
        author: AuthService.instance.currentUser!.name,
        topic: topic,
        body: body,
        studioName: studio?.name ?? booking?.studioName ?? '',
        createdAt: AppClock.now(),
      ),
    ),
  );

  Future<void> answerComplaint(Complaint complaint, String answer) => _change(
    (remote) => remote.answerComplaint(complaint.id, answer),
    () => complaint
      ..reply = answer
      ..resolved = true,
  );

  // ---- The admin panel ----

  Future<void> reviewStudio(
    Studio studio, {
    required bool approve,
    String note = '',
  }) => _change(
    (remote) => remote.reviewStudio(studio.id, approve: approve, note: note),
    () => studio
      ..approval = approve ? StudioApproval.approved : StudioApproval.rejected
      ..reviewNote = note,
  );

  Future<void> resubmitStudio(Studio studio) => _change(
    (remote) => remote.resubmitStudio(studio.id),
    () => studio.approval = StudioApproval.pending,
  );

  // ---- JamNotes ----

  /// The notes that belong to no session, next to [Booking.noteKey].
  static const generalNote = 'general';

  /// The artist's sessions that notes can be about, the latest first.
  List<Booking> sessionsWithNotes(String artistId) => [
    for (final b in _bookings)
      if (b.artistId == artistId &&
          (b.status.isActive ||
              b.status == BookingStatus.completed ||
              // Notes for a missed session are not lost.
              (b.status == BookingStatus.expired &&
                  noteText(b.noteKey).isNotEmpty)))
        b,
  ]..sort((a, b) => byStart(b, a));

  String noteText(String key) =>
      key == generalNote ? _notes.join('\n') : _sessionNotes[key] ?? '';

  void _putNote(String key, String text) {
    if (key != generalNote) {
      _sessionNotes[key] = text;
      return;
    }
    _notes
      ..clear()
      ..addAll(text.isEmpty ? const [] : text.split('\n'));
  }

  /// Keeps a note on the phone first, since studios often have no reception,
  /// and sends it to the server when it can.
  Future<void> saveNote(String key, String text) async {
    if (noteText(key) == text) return;
    _putNote(key, text);
    notifyListeners();
    final remote = this.remote;
    if (remote == null) return;
    _noteDrafts[key] = text;
    await remote.keepNoteDrafts(_noteDrafts);
    await _sendNoteDrafts();
  }

  Future<void> _sendNoteDrafts() async {
    for (final MapEntry(:key, value: text) in {..._noteDrafts}.entries) {
      try {
        await (key == generalNote
            ? remote!.saveNotes(text.isEmpty ? [] : text.split('\n'))
            : remote!.saveSessionNote(key, text));
        // It may have been edited again in the meantime.
        if (_noteDrafts[key] == text) _noteDrafts.remove(key);
      } catch (e) {
        debugPrint('Note not sent yet: $e');
      }
    }
    await remote!.keepNoteDrafts(_noteDrafts);
  }

  /// Whether the latest text of a note is still only on this phone.
  bool isNoteWaiting(String key) => _noteDrafts.containsKey(key);

  List<String> get notes => List.unmodifiable(_notes);

  // ---- Studio dashboard and revenue ----

  /// Only the demo studio has sample figures. The others are worked out from
  /// their bookings.
  static bool _hasSamples(String studioId) => studioId == 's1';

  List<ActivityEntry> activityFor(String studioId) {
    if (remote == null) {
      return List.unmodifiable(_activity[studioId] ?? const []);
    }
    return [
      for (final b in bookingsForStudio(studioId))
        if (b.status.isReleased)
          ActivityEntry(
            accepted: false,
            before: 'Cancelled slot for ',
            name: b.artistName,
            after: b.refunded ? ' · Refunded' : '',
          )
        else
          ActivityEntry(
            accepted: true,
            before: '',
            name: b.artistName,
            after: ' booked ${b.room}',
          ),
    ];
  }

  void _log(String studioId, ActivityEntry entry) =>
      (_activity[studioId] ??= []).insert(0, entry);

  /// The studio's share of a booking, without JamCon's fee. Of one that was
  /// cancelled too late or missed it keeps the advance.
  static int _share(Booking b) =>
      !b.status.isReleased && (b.status != BookingStatus.expired || b.deskPaid)
      ? b.sessionFee
      : b.refunded
      ? 0
      : max(0, b.advanceAmount - AppConstants.platformFee);

  /// Whether the studio has earned its share.
  static bool _isEarned(Booking b) =>
      !b.status.isActive || !AppClock.now().isBefore(b.end);

  RevenueSummary revenue(String studioId, RevenuePeriod period) {
    if (_hasSamples(studioId)) return _sampleRevenue(period);
    final today = AppClock.today;
    DateTime day(int offset) =>
        DateTime(today.year, today.month, today.day + offset);
    final monday = 1 - today.weekday;
    final (from, to, before) = switch (period) {
      RevenuePeriod.today => (day(0), day(1), day(-1)),
      RevenuePeriod.week => (day(monday), day(monday + 7), day(monday - 7)),
      RevenuePeriod.month => (
        DateTime(today.year, today.month),
        DateTime(today.year, today.month + 1),
        DateTime(today.year, today.month - 1),
      ),
      RevenuePeriod.allTime => (DateTime(2000), DateTime(3000), DateTime(2000)),
    };
    List<Booking> between(DateTime from, DateTime to) => [
      for (final b in bookingsForStudio(studioId))
        if (!b.day.isBefore(from) && b.day.isBefore(to)) b,
    ];
    int sum(Iterable<Booking> bookings, int Function(Booking) amount) =>
        bookings.fold(0, (total, b) => total + amount(b));

    final now = between(from, to);
    final completed = sum(now.where(_isEarned), _share);
    final pending = sum(now.where((b) => !_isEarned(b)), _share);
    final last = sum(between(before, from), _share);
    return RevenueSummary(
      completed: completed,
      pending: pending,
      refunds: sum(now.where((b) => b.refunded), (b) => b.advanceAmount),
      total: completed + pending,
      change: last == 0 ? null : (completed + pending - last) * 100 / last,
    );
  }

  /// What the studio can ask JamCon to pay out.
  int payoutAvailable(String studioId) => remote == null
      ? revenue(studioId, RevenuePeriod.month).completed
      : _payoutBalance;

  Future<void> requestPayout(String studioId) =>
      _change((remote) => remote.requestPayout(studioId), () {});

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
  List<double> weeklyTrend(String studioId) {
    if (_hasSamples(studioId)) return const [.4, .55, .85, .6, .9, 1, .75];
    final today = AppClock.today;
    final days = List.filled(7, 0);
    for (final b in bookingsForStudio(studioId)) {
      final i = b.day
          .difference(
            DateTime(today.year, today.month, today.day - today.weekday + 1),
          )
          .inDays;
      if (i >= 0 && i < 7) days[i] += _share(b);
    }
    final best = days.reduce(max);
    return [for (final day in days) best == 0 ? 0 : day / best];
  }

  /// Bookings from before the sample data starts.
  int totalBookings(String studioId) =>
      bookingsForStudio(studioId).where((b) => !b.status.isReleased).length +
      (_hasSamples(studioId) ? 148 : 0);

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
    if (!_hasSamples(studioId)) {
      return [
        for (final b in bookingsForStudio(studioId).take(20))
          RevenueTransaction(
            b.artistName,
            '${Format.shortDate(b.day)} · ${b.status.label}',
            b.refunded ? -b.advanceAmount : _share(b),
            b.refunded
                ? TransactionStatus.refunded
                : _isEarned(b)
                ? TransactionStatus.received
                : TransactionStatus.pending,
          ),
      ];
    }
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
