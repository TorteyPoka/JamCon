import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/presentation/screens/admin_complaints_screen.dart';
import '../../features/admin/presentation/screens/admin_profile_screen.dart';
import '../../features/admin/presentation/screens/admin_studio_screen.dart';
import '../../features/admin/presentation/screens/admin_studios_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/booking/presentation/screens/booking_confirmation_screen.dart';
import '../../features/booking/presentation/screens/booking_details_screen.dart';
import '../../features/booking/presentation/screens/booking_summary_screen.dart';
import '../../features/booking/presentation/screens/date_shift_screen.dart';
import '../../features/booking/presentation/screens/my_bookings_screen.dart';
import '../../features/booking/presentation/screens/payment_screen.dart';
import '../../features/booking/presentation/screens/ticket_screen.dart';
import '../../features/community/presentation/screens/complaints_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/home/presentation/screens/jam_notes_screen.dart';
import '../../features/home/presentation/screens/note_screen.dart';
import '../../features/manager/presentation/screens/manage_shifts_screen.dart';
import '../../features/manager/presentation/screens/manager_bookings_screen.dart';
import '../../features/manager/presentation/screens/manager_dashboard_screen.dart';
import '../../features/manager/presentation/screens/manager_profile_screen.dart';
import '../../features/manager/presentation/screens/pin_location_screen.dart';
import '../../features/manager/presentation/screens/revenue_screen.dart';
import '../../features/manager/presentation/screens/studio_management_screen.dart';
import '../../features/manager/presentation/screens/verify_code_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/onboarding/presentation/screens/splash_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/studios/presentation/screens/studio_details_screen.dart';
import '../../features/studios/presentation/screens/studio_list_screen.dart';
import '../../models/app_user.dart';
import '../../models/booking.dart';
import '../../models/booking_quote.dart';
import '../../models/studio.dart';
import '../../models/studio_shift.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/app_page.dart';
import '../../widgets/motion.dart';
import '../../widgets/responsive.dart';
import 'app_paths.dart';
import 'navigation.dart';

abstract final class AppRouter {
  static final GoRouter router = create();

  /// Tests make their own router so that each starts fresh.
  static GoRouter create({String initialLocation = AppPaths.splash}) {
    final root = GlobalKey<NavigatorState>();
    return GoRouter(
      navigatorKey: root,
      initialLocation: initialLocation,
      refreshListenable: AuthService.instance,
      redirect: _guard,
      errorBuilder: (_, _) => const _NotFound(),
      routes: [
        _route(AppPaths.splash, (_) => const SplashScreen()),
        _route(AppPaths.onboarding, (_) => const OnboardingScreen()),
        _route(AppPaths.login, (_) => const LoginScreen()),
        _tabs(
          items: const [
            ('house', 'Home'),
            ('search', 'Discover'),
            ('calendar_check', 'Bookings'),
            ('user', 'Profile'),
          ],
          branches: [
            _route(
              AppPaths.home,
              (_) => const HomeScreen(),
              routes: [
                _route(
                  'notes',
                  (_) => const JamNotesScreen(),
                  routes: [_route(':key', _note)],
                ),
              ],
            ),
            _route(AppPaths.studios, (_) => const StudioListScreen()),
            _route(
              AppPaths.bookings,
              (state) => MyBookingsScreen(
                showPast: state.uri.queryParameters['tab'] == 'past',
              ),
            ),
            _route(
              AppPaths.profile,
              (_) => const ProfileScreen(),
              routes: [_route('complaints', (_) => const ComplaintsScreen())],
            ),
          ],
        ),
        _route(
          '/studios/:id',
          (state) => StudioDetailsScreen(studioID: state.pathParameters['id']!),
          routes: [
            _route('book', _dateShift),
            _route(
              'summary',
              (state) => _withQuote(
                state,
                (quote) => BookingSummaryScreen(quote: quote),
              ),
            ),
            _route(
              'payment',
              (state) =>
                  _withQuote(state, (quote) => PaymentScreen(quote: quote)),
            ),
          ],
        ),
        _route(
          '/bookings/:id',
          (state) =>
              _withBooking(state, (b) => BookingDetailsScreen(booking: b)),
          routes: [
            _route(
              'ticket',
              (state) => _withBooking(state, (b) => TicketScreen(booking: b)),
            ),
          ],
        ),
        _route(
          '/bookings/:id/confirmed',
          (state) =>
              _withBooking(state, (b) => BookingConfirmationScreen(booking: b)),
        ),
        _tabs(
          items: const [
            ('grid', 'Dashboard'),
            ('calendar', 'Bookings'),
            ('music', 'Studio'),
            ('user', 'Profile'),
          ],
          branches: [
            _route(
              AppPaths.dashboard,
              (_) => const ManagerDashboardScreen(),
              routes: [_route('revenue', (_) => const RevenueScreen())],
            ),
            _route(
              AppPaths.managerBookings,
              (state) => ManagerBookingsScreen(
                tab: ManagerBookingsTab.values.firstWhere(
                  (tab) => tab.name == state.uri.queryParameters['tab'],
                  orElse: () => ManagerBookingsTab.active,
                ),
              ),
              routes: [
                _route(
                  'verify',
                  (state) => VerifyCodeScreen(
                    initialCode: state.uri.queryParameters['code'],
                  ),
                ),
              ],
            ),
            _route(
              AppPaths.manageStudio,
              (_) => const StudioManagementScreen(),
            ),
            _route(
              AppPaths.managerProfile,
              (_) => const ManagerProfileScreen(),
            ),
          ],
        ),
        _route(
          AppPaths.shifts,
          (_) => _withOwnStudio((studio) => ManageShiftsScreen(studio: studio)),
        ),
        _route(
          AppPaths.pinLocation,
          (_) => _withOwnStudio((studio) => PinLocationScreen(studio: studio)),
        ),
        _tabs(
          items: const [
            ('music', 'Studios'),
            ('info', 'Complaints'),
            ('user', 'Profile'),
          ],
          branches: [
            _route(AppPaths.adminStudios, (_) => const AdminStudiosScreen()),
            _route(
              AppPaths.adminComplaints,
              (_) => const AdminComplaintsScreen(),
            ),
            _route(AppPaths.adminProfile, (_) => const AdminProfileScreen()),
          ],
        ),
        _route(
          '/admin/studios/:id',
          (state) => _live(() {
            final studio = DatabaseService.instance.studioById(
              state.pathParameters['id']!,
            );
            return studio == null
                ? const _NotFound()
                : AdminStudioScreen(studio: studio);
          }),
        ),
      ],
    );
  }

  /// Keeps signed-out visitors on the public screens and each role in its own
  /// part of the app.
  static String? _guard(BuildContext context, GoRouterState state) {
    final path = state.uri.path;
    final user = AuthService.instance.currentUser;
    if (user == null) {
      return AppPaths.public.contains(path) ? null : AppPaths.login;
    }
    final (area, home) = switch (user.role) {
      UserRole.artist => ('', AppPaths.home),
      UserRole.studio => (AppPaths.manager, AppPaths.dashboard),
      UserRole.admin => (AppPaths.admin, AppPaths.adminStudios),
    };
    // The splash screen moves on by itself.
    if (path == AppPaths.splash) return null;
    if (AppPaths.public.contains(path)) return home;
    final here = [
      AppPaths.manager,
      AppPaths.admin,
    ].firstWhere((a) => path == a || path.startsWith('$a/'), orElse: () => '');
    return here != area || path == area ? home : null;
  }

  /// Pages are explicit because go_router only recognises the MaterialApp of
  /// the separate `material_ui` package.
  static GoRoute _route(
    String path,
    Widget Function(GoRouterState state) build, {
    List<RouteBase> routes = const [],
  }) => GoRoute(
    path: path,
    routes: routes,
    pageBuilder: (_, state) =>
        MaterialPage<void>(key: state.pageKey, child: build(state)),
  );

  static StatefulShellRoute _tabs({
    required List<(String, String)> items,
    required List<GoRoute> branches,
  }) => StatefulShellRoute.indexedStack(
    pageBuilder: (_, state, shell) => MaterialPage<void>(
      key: state.pageKey,
      child: Scaffold(
        body: TabTransition(index: shell.currentIndex, child: shell),
        bottomNavigationBar: AppBottomNav(
          items: items,
          selected: shell.currentIndex,
          // Tapping the open tab returns to its first screen.
          onSelected: (i) {
            shell.goBranch(i, initialLocation: i == shell.currentIndex);
            AuthService.instance.refreshIfStale();
          },
        ),
      ),
    ),
    branches: [
      for (final route in branches) StatefulShellBranch(routes: [route]),
    ],
  );

  /// Rebuilds when the data was loaded again, which replaces the models.
  static Widget _live(Widget Function() build) => ListenableBuilder(
    listenable: DatabaseService.instance,
    builder: (_, _) => build(),
  );

  static Widget _withOwnStudio(Widget Function(Studio studio) build) {
    final user = AuthService.instance.currentUser;
    return user == null
        ? const SizedBox.shrink()
        : build(DatabaseService.instance.studioForOwner(user));
  }

  /// A page of the notebook: a session's, or the general one.
  static Widget _note(GoRouterState state) {
    final key = state.pathParameters['key']!;
    if (key == DatabaseService.generalNote) {
      return NoteScreen(noteKey: key, title: 'My songs and ideas');
    }
    final user = AuthService.instance.currentUser;
    final booking = user == null
        ? null
        : DatabaseService.instance
              .sessionsWithNotes(user.id)
              .where((b) => b.noteKey == key)
              .firstOrNull;
    return booking == null
        ? const _NotFound()
        : NoteScreen(noteKey: key, title: booking.studioName);
  }

  static Widget _dateShift(GoRouterState state) => _live(() {
    final studio = DatabaseService.instance.studioById(
      state.pathParameters['id']!,
    );
    if (studio == null) return const _NotFound();
    return DateShiftScreen(
      studio: studio,
      initialShift: StudioShift.values
          .asNameMap()[state.uri.queryParameters['shift']],
    );
  });

  static Widget _withQuote(
    GoRouterState state,
    Widget Function(BookingQuote quote) build,
  ) => _live(() {
    final studio = DatabaseService.instance.studioById(
      state.pathParameters['id']!,
    );
    final day = DateTime.tryParse(state.uri.queryParameters['date'] ?? '');
    final shift = StudioShift.values
        .asNameMap()[state.uri.queryParameters['shift']];
    if (studio == null || day == null || shift == null) {
      return const _NotFound();
    }
    return build(BookingQuote(studio: studio, day: day, shift: shift));
  });

  /// Artists only see their own bookings.
  static Widget _withBooking(
    GoRouterState state,
    Widget Function(Booking booking) build,
  ) => _live(() {
    final booking = DatabaseService.instance.bookingById(
      state.pathParameters['id']!,
    );
    return booking == null ||
            booking.artistId != AuthService.instance.currentUser?.id
        ? const _NotFound()
        : build(booking);
  });
}

class _NotFound extends StatelessWidget {
  const _NotFound();

  @override
  Widget build(BuildContext context) => AppPage(
    header: ScreenHeader(
      'Page not found',
      onBack: () => context.popOr(AppPaths.splash),
    ),
    child: const SizedBox.shrink(),
  );
}
