import '../core/constants/app_constants.dart';
import 'studio.dart';
import 'studio_shift.dart';

/// What the artist is about to book, and what it costs.
class BookingQuote {
  final Studio studio;
  final DateTime day;
  final StudioShift shift;

  const BookingQuote({
    required this.studio,
    required this.day,
    required this.shift,
  });

  int get sessionFee => studio.ratePerShift;
  int get total => sessionFee + AppConstants.platformFee;
  int get advance => (total * AppConstants.advancePercent).round();
  int get dueAtStudio => total - advance;
}
