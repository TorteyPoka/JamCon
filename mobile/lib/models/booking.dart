import '../core/constants/app_constants.dart';
import '../core/utils/app_clock.dart';
import 'studio_shift.dart';

enum BookingStatus {
  pending,
  confirmed,
  inProgress,
  completed,
  rejected,
  cancelled,

  /// The shift ended without a check-in.
  expired,
}

extension BookingStatusX on BookingStatus {
  String get label => switch (this) {
    BookingStatus.inProgress => 'In progress',
    _ => name[0].toUpperCase() + name.substring(1),
  };

  /// Still ahead of, or in, the studio.
  bool get isActive =>
      this == BookingStatus.confirmed || this == BookingStatus.inProgress;

  /// The time has passed, whether the artist came or not.
  bool get isOver =>
      this == BookingStatus.completed || this == BookingStatus.expired;

  /// The shift is free again.
  bool get isReleased =>
      this == BookingStatus.rejected || this == BookingStatus.cancelled;
}

class Booking {
  final String id;

  /// The row in the database. The sample data has none.
  final String uid;
  final String studioId;
  final String studioName;
  final String artistId;
  final String artistName;
  final String date; // yyyy-MM-dd
  final String shift;
  final int total;
  final String paymentMethod;
  final String trxId;
  final String verificationCode;
  BookingStatus _status;

  /// What was paid online, and whether it goes back to the artist.
  final int advanceAmount;
  bool refunded;

  /// Whether the studio received the rest at the desk.
  bool deskPaid;

  /// The number the studio sees, such as `JC-8821`.
  final String reference;
  final String room;
  final String session;
  final String? artistPhoto;
  final DateTime createdAt;

  Booking({
    required this.id,
    this.uid = '',
    required this.studioId,
    required this.studioName,
    required this.artistId,
    required this.artistName,
    required this.date,
    required this.shift,
    required this.total,
    required this.paymentMethod,
    required this.trxId,
    required this.verificationCode,
    this._status = BookingStatus.pending,
    String? reference,
    this.room = 'Room A',
    this.session = 'Premium Setup',
    this.artistPhoto,
    int? advance,
    this.refunded = false,
    this.deskPaid = false,
    DateTime? createdAt,
  }) : reference = reference ?? id,
       advanceAmount = advance ?? AppConstants.advanceOf(total),
       createdAt = createdAt ?? DateTime.now();

  /// A confirmed booking expires when its shift ends. The server does the same,
  /// up to a minute later.
  BookingStatus get status =>
      _status == BookingStatus.confirmed && !AppClock.now().isBefore(end)
      ? BookingStatus.expired
      : _status;
  set status(BookingStatus value) => _status = value;

  /// Names the notes of this session.
  String get noteKey => uid.isEmpty ? id : uid;

  int get dueAmount => total - advanceAmount;

  /// The studio's share, without JamCon's platform fee.
  int get sessionFee => total - AppConstants.platformFee;

  /// `Room A · Premium Setup`
  String get roomAndSession => session.isEmpty ? room : '$room · $session';

  DateTime get day => DateTime.parse(date);
  StudioShift get slot => StudioShift.fromKey(shift);
  DateTime get start => DateTime(day.year, day.month, day.day, slot.startHour);

  DateTime get end => DateTime(day.year, day.month, day.day, slot.endHour);

  /// Whether the artist gets the advance back when cancelling at [now].
  bool refundableAt(DateTime now) =>
      start.difference(now) >= AppConstants.refundNotice;
}

/// Tells a studio manager that a booking was paid, or cancelled by the artist.
class BookingNotice {
  final Booking booking;
  final bool cancelled;
  bool read;

  BookingNotice(this.booking, {this.cancelled = false, this.read = false});
}
