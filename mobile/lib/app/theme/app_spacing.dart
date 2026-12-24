abstract final class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;
  static const double xxxl = 40.0;
  static const double xxxxl = 48.0;
}

/// Figma only has 390 px phone frames. Wider windows keep the same components
/// and limit how far they stretch.
abstract final class AppBreakpoints {
  static const double tablet = 600.0;
  static const double desktop = 1024.0;

  /// Forms, details and lists.
  static const double contentWidth = 640.0;

  /// Grids and dashboards.
  static const double wideContentWidth = 1120.0;
}
