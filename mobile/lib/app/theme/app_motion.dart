import 'package:flutter/material.dart';

/// How things move in the app.
abstract final class AppMotion {
  static const fast = Duration(milliseconds: 140);
  static const medium = Duration(milliseconds: 320);
  static const slow = Duration(milliseconds: 500);

  /// For moments that deserve attention, such as a confirmed booking.
  static const celebrate = Duration(milliseconds: 700);

  /// Backgrounds, which should hardly be noticed.
  static const ambient = Duration(seconds: 16);

  /// Between one list item and the next. Long enough for the later ones to
  /// arrive after the page itself has faded in.
  static const stagger = Duration(milliseconds: 70);

  static const curve = Curves.easeOutCubic;
  static const bounce = Curves.easeOutBack;

  /// How far things slide in, and how far a button follows the mouse.
  static const slide = 24.0;
  static const magnet = 4.0;

  /// How far a card rises under the mouse.
  static const lift = 4.0;

  /// Phones can be set to show less motion.
  static bool reduced(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);

  /// [duration], or nothing on such a phone.
  static Duration of(BuildContext context, Duration duration) =>
      reduced(context) ? Duration.zero : duration;
}

/// The new page fades in over the old one.
class JamPageTransitionsBuilder extends PageTransitionsBuilder {
  const JamPageTransitionsBuilder();

  @override
  Duration get transitionDuration => AppMotion.medium;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => AppMotion.reduced(context)
      ? child
      : FadeTransition(
          opacity: animation.drive(CurveTween(curve: Curves.easeInOut)),
          child: child,
        );
}
