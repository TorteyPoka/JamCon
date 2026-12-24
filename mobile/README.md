# JamCon

The Flutter app for musicians and studio managers, built from the
[JamCon Figma file](https://www.figma.com/design/Vz6nkUhsIc8Tg3CODHGasl/JamCon).

    flutter pub get
    flutter run

Accounts, bookings and payments are sample data in memory until the backend is
connected (search for `TODO(`). Any password works:

- Artist: `alex.music@gmail.com`
- Manager: `habib@audiotemple.com`

## Structure

- `lib/app`: theme tokens, router and paths
- `lib/features`: one folder per area, with its screens and widgets
- `lib/widgets`: components shared by several features
- `lib/models`, `lib/services`: data and its placeholders

`lib/screens`, `lib/core/theme` and `lib/core/routes` are the earlier prototype.
The app no longer opens them.

## Tests

    flutter test

`SCREENSHOT_DIR=/tmp/shots flutter test test/screens_test.dart` also saves every
screen at four window sizes.
