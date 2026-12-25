import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../core/constants/app_constants.dart';
import '../features/auth/presentation/widgets/new_password_sheet.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../services/push_service.dart';
import '../widgets/toast.dart';
import 'router/app_paths.dart';
import 'router/app_router.dart';
import 'theme/app_colors.dart';
import 'theme/theme_scope.dart';

class JamConApp extends StatefulWidget {
  const JamConApp({super.key, this.router});

  /// Replaces the app's router in tests.
  final GoRouter? router;

  @override
  State<JamConApp> createState() => _JamConAppState();
}

class _JamConAppState extends State<JamConApp> {
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  late final GoRouter _router = widget.router ?? AppRouter.router;
  late final AppLifecycleListener _lifecycle;
  late final Timer _minute;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: AuthService.instance.refreshIfStale,
    );
    _minute = Timer.periodic(
      const Duration(minutes: 1),
      (_) => DatabaseService.instance.checkExpired(),
    );
    DatabaseService.instance.onProblem = _showProblem;
    AuthService.instance.recovering.addListener(_askNewPassword);
    PushService.onOpen = _openNotification;
  }

  @override
  void dispose() {
    _minute.cancel();
    _lifecycle.dispose();
    AuthService.instance.recovering.removeListener(_askNewPassword);
    super.dispose();
  }

  void _showProblem(String text) {
    final messenger = _messenger.currentState;
    if (messenger != null) showToast(messenger, text, kind: ToastKind.error);
  }

  /// The user came back through a password reset link.
  Future<void> _askNewPassword() async {
    final context = _router.routerDelegate.navigatorKey.currentContext;
    if (!AuthService.instance.recovering.value || context == null) return;
    await showNewPasswordSheet(context);
    AuthService.instance.recovering.value = false;
  }

  void _openNotification(Map<String, dynamic> data) {
    final booking = DatabaseService.instance.bookingByUid(
      '${data['booking_id']}',
    );
    final role = AuthService.instance.currentUser?.role;
    _router.go(
      role == UserRole.admin
          ? data['kind'] == 'complaint_filed'
                ? AppPaths.adminComplaints
                : AppPaths.adminStudios
          : role == UserRole.studio
          ? switch (data['kind']) {
              'booking_confirmed' => AppPaths.activeJams,
              'booking_cancelled' => AppPaths.pastJams,
              _ => AppPaths.manageStudio,
            }
          : data['kind'] == 'complaint_answered'
          ? AppPaths.complaints
          : booking == null
          ? AppPaths.bookings
          : AppPaths.booking(booking.id),
    );
    AuthService.instance.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return ThemeScope(
      builder: (context, theme) => MaterialApp.router(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        scaffoldMessengerKey: _messenger,
        theme: theme,
        routerConfig: _router,
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value:
              (AppColors.isDark
                      ? SystemUiOverlayStyle.light
                      : SystemUiOverlayStyle.dark)
                  .copyWith(
                    statusBarColor: Colors.transparent,
                    systemNavigationBarColor: AppColors.background,
                  ),
          child: child!,
        ),
      ),
    );
  }
}
