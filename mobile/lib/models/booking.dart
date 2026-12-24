import '../core/constants/app_constants.dart';
import 'studio_shift.dart';

enum BookingStatus {
  pending,
  confirmed,
  inProgress,
  completed,
  rejected,
  cancelled,
}

extension BookingStatusX on BookingStatus {
  String get label => switch (this) {
    BookingStatus.inProgress => 'In progress',
    _ => name[0].toUpperCase() + name.substring(1),
  };

  /// Still ahead of, or in, the studio.
  bool get isActive =>
      this == BookingStatus.confirmed || this == BookingStatus.inProgress;

  /// The shift is free again.
  bool get isReleased =>
      this == BookingStatus.rejected || this == BookingStatus.cancelled;
}

class Booking {
  final String id;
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
  BookingStatus status;

  /// The number the studio sees, such as `JC-8821`.
  final String reference;
  final String room;
  final String session;
  final String? artistPhoto;
  final DateTime createdAt;

  Booking({
    required this.id,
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
    this.status = BookingStatus.pending,
    String? reference,
    this.room = 'Room A',
    this.session = 'Premium Setup',
    this.artistPhoto,
    DateTime? createdAt,
  }) : reference = reference ?? id,
       createdAt = createdAt ?? DateTime.now();

  int get advanceAmount => (total * AppConstants.advancePercent).round();
  int get dueAmount => total - advanceAmount;

  /// The studio's share, without JamCon's platform fee.
  int get sessionFee => total - AppConstants.platformFee;

  /// `Room A · Premium Setup`
  String get roomAndSession => session.isEmpty ? room : '$room · $session';

  DateTime get day => DateTime.parse(date);
  StudioShift get slot => StudioShift.fromKey(shift);
}

/// Tells a studio manager that a booking was paid and confirmed.
class BookingNotice {
  final Booking booking;
  bool read = false;

  BookingNotice(this.booking);
}
