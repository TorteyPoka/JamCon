import 'package:flutter/material.dart';

/// How things move in the app.
abstract final class AppMotion {
  static const fast = Duration(milliseconds: 140);
  static const medium = Duration(milliseconds: 280);
  static const slow = Duration(milliseconds: 420);

  /// Between one list item and the next.
  static const stagger = Duration(milliseconds: 45);

  static const curve = Curves.easeOutCubic;
  static const bounce = Curves.easeOutBack;

  /// Phones can be set to show less motion.
  static bool reduced(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);
}

/// The new page slides in and fades over the old one, which moves back a bit.
class JamPageTransitionsBuilder extends PageTransitionsBuilder {
  const JamPageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 340);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (AppMotion.reduced(context)) return child;
    final enter = CurvedAnimation(
      parent: animation,
      curve: AppMotion.curve,
      reverseCurve: Curves.easeInCubic,
    );
    final leave = CurvedAnimation(
      parent: secondaryAnimation,
      curve: AppMotion.curve,
      reverseCurve: Curves.easeInCubic,
    );
    return ScaleTransition(
      scale: Tween(begin: 1.0, end: .95).animate(leave),
      child: FadeTransition(
        opacity: enter,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(.12, 0),
            end: Offset.zero,
          ).animate(enter),
          child: child,
        ),
      ),
    );
  }
}
