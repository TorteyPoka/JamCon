import '../core/utils/formatters.dart';

/// A bookable slot of the day. [key] is the label that `Studio.shifts` and
/// `Booking.shift` store.
enum StudioShift {
  morning('10am - 1pm', 'Morning session', 10),
  afternoon('1pm - 4pm', 'Afternoon session', 13),
  evening('4pm - 7pm', 'Evening jam', 16),
  night('7pm - 10pm', 'Night rehearsal', 19);

  const StudioShift(this.key, this.title, this.startHour);

  final String key;
  final String title;
  final int startHour;

  static const hours = 3;

  int get endHour => startHour + hours;

  /// `10:00 AM – 1:00 PM`
  String get range => '${Format.hour(startHour)} – ${Format.hour(endHour)}';

  /// `4 PM – 7 PM`
  String get shortRange =>
      '${Format.hour(startHour, short: true)} – '
      '${Format.hour(endHour, short: true)}';

  static StudioShift fromKey(String key) =>
      values.firstWhere((s) => s.key == key, orElse: () => morning);
}

/// What a manager has set for one shift on one day.
enum ShiftAvailability { available, active, unavailable }
