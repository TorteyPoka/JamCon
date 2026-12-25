import 'package:flutter/material.dart';

import '../../models/studio.dart';
import '../../screens/auth/login_screen.dart';
import '../../screens/artist/artist_home_screen.dart';
import '../../screens/artist/studio_detail_screen.dart';
import '../../screens/artist/payment_screen.dart';
import '../../screens/studio/studio_home_screen.dart';

class AppRoutes {
  static const login = '/';
  static const artistHome = '/artist';
  static const studioHome = '/studio';
  static const studioDetail = '/studio-detail'; // arg: Studio
  static const payment = '/payment'; // arg: PaymentArgs

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    Widget page;
    switch (settings.name) {
      case artistHome:
        page = const ArtistHomeScreen();
        break;
      case studioHome:
        page = const StudioHomeScreen();
        break;
      case studioDetail:
        page = StudioDetailScreen(studio: settings.arguments as Studio);
        break;
      case payment:
        page = PaymentScreen(args: settings.arguments as PaymentArgs);
        break;
      default:
        page = const LoginScreen();
    }
    return MaterialPageRoute(builder: (_) => page, settings: settings);
  }
}
