import '../core/constants/app_constants.dart';

enum BookingStatus { pending, confirmed, completed, rejected }

extension BookingStatusX on BookingStatus {
  String get label => name[0].toUpperCase() + name.substring(1);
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
  });

  int get advanceAmount => (total * AppConstants.advancePercent).round();
  int get dueAmount => total - advanceAmount;
}
