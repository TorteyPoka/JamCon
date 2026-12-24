import 'app_clock.dart';
import 'helpers.dart';

const _monthsLong = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July', //
  'August', 'September', 'October', 'November', 'December',
];

/// Display formats used in the design.
abstract final class Format {
  /// `৳2,400`, or `-৳2,000` for a refund.
  static String taka(int amount, {bool decimals = false}) {
    final digits = amount.abs().toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'),
      (m) => '${m[1]},',
    );
    return '${amount < 0 ? '-' : ''}৳$digits${decimals ? '.00' : ''}';
  }

  /// `৳2.4L` from one lakh upwards.
  static String takaShort(int amount) => amount < 100000
      ? taka(amount)
      : '৳${(amount / 100000).toStringAsFixed(1)}L';

  /// `Oct`
  static String month(DateTime d) => _monthsLong[d.month - 1].substring(0, 3);

  /// `October 2026`
  static String monthYear(DateTime d) =>
      '${_monthsLong[d.month - 1]} ${d.year}';

  static String weekday(DateTime d) => weekdayShort[d.weekday - 1];

  /// `Sat, 15 Mar`
  static String shortDate(DateTime d) => '${weekday(d)}, ${d.day} ${month(d)}';

  /// `Sat, 15 Mar 2025`
  static String fullDate(DateTime d) => '${shortDate(d)} ${d.year}';

  /// `Today, 24 Oct`, or `Sat, 26 Oct` for any other day.
  static String relativeDate(DateTime d) => switch (dayOffset(d)) {
    0 => 'Today, ${d.day} ${month(d)}',
    1 => 'Tomorrow, ${d.day} ${month(d)}',
    -1 => 'Yesterday, ${d.day} ${month(d)}',
    _ => shortDate(d),
  };

  /// Whole days between today and [d].
  static int dayOffset(DateTime d) => DateTime.utc(d.year, d.month, d.day)
      .difference(
        DateTime.utc(
          AppClock.today.year,
          AppClock.today.month,
          AppClock.today.day,
        ),
      )
      .inDays;

  /// `2h ago`
  static String ago(DateTime d) {
    final diff = AppClock.now().difference(d);
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'just now';
  }

  /// `4:00 PM`, or `4 PM` when [short].
  static String hour(int hour24, {bool short = false}) {
    final h = hour24 % 12 == 0 ? 12 : hour24 % 12;
    return '$h${short ? '' : ':00'} ${hour24 % 24 < 12 ? 'AM' : 'PM'}';
  }
}
