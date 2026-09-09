import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/studio_list_screen.dart';
import '../../features/auth/presentation/screens/studio_details_screen.dart';
import '../../features/auth/presentation/screens/home_screen.dart';

abstract final class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: '/login',
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
      GoRoute(
        path: '/studios',
        builder: (context, state) => const StudioListScreen(),
      ),
      GoRoute(
        path: '/studios/:id',
        builder: (context, state) {
          final studioID = state.pathParameters['id']!;
          return StudioDetailsScreen(studioID: studioID);
        },
      ),
    ],
  );
}
