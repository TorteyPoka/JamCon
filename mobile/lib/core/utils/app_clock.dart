/// The app's source of "now", so that tests can pin the date.
abstract final class AppClock {
  static DateTime Function() now = DateTime.now;

  static DateTime get today {
    final n = now();
    return DateTime(n.year, n.month, n.day);
  }
}
