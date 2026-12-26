import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_motion.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../models/booking.dart';
import '../../../../models/studio_shift.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/backend/backend.dart';
import '../../../../services/database_service.dart';
import '../../../../widgets/motion.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_icon.dart';
import '../../../../widgets/app_messages.dart';
import '../../../../widgets/app_page.dart';
import '../../../../widgets/app_text_field.dart';
import '../../../../widgets/responsive.dart';
import '../../../../widgets/status_badge.dart';
import '../../../../widgets/surface_card.dart';
import '../../../../widgets/user_avatar.dart';

class VerifyCodeScreen extends StatefulWidget {
  const VerifyCodeScreen({super.key, this.initialCode});

  final String? initialCode;

  @override
  State<VerifyCodeScreen> createState() => _VerifyCodeScreenState();
}

class _VerifyCodeScreenState extends State<VerifyCodeScreen> {
  late final _code = TextEditingController(text: widget.initialCode);
  final _focus = FocusNode();
  Booking? _match;
  String? _problem;
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final user = AuthService.instance.currentUser;
    if (user == null || _busy) return;
    _focus.unfocus();
    final db = DatabaseService.instance;
    Booking? match;
    String? problem;
    setState(() => _busy = true);
    try {
      match = await db.findByCode(db.studioForOwner(user).id, _code.text);
      if (match == null) problem = 'No confirmed booking has this code.';
    } catch (e) {
      debugPrint('Verifying failed: $e');
      problem = describeError(e);
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _match = match;
      _problem = problem;
    });
  }

  Future<void> _startSession(Booking booking) async {
    setState(() => _busy = true);
    final started = await runAction(
      context,
      () => DatabaseService.instance.startSession(booking, _code.text),
      done: "${booking.artistName}'s session has started",
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (started) context.go(AppPaths.activeJams);
  }

  Future<void> _markPaid(Booking booking) async {
    setState(() => _busy = true);
    await runAction(
      context,
      () => DatabaseService.instance.markDeskPaid(booking),
      done: '${Format.taka(booking.dueAmount)} marked as paid',
    );
    if (!mounted) return;
    // The refreshed list holds a new copy of the booking.
    final fresh = DatabaseService.instance.bookingById(booking.id);
    setState(() {
      _busy = false;
      _match = fresh ?? booking;
    });
  }

  @override
  Widget build(BuildContext context) {
    final match = _match;
    return AppPage(
      header: const ScreenHeader('Verify Artist Code', fontSize: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20,
        children: [
          _Scanner(onTap: _focus.requestFocus),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Text('ENTER AUTHORIZATION CODE', style: AppTypography.sora(13)),
              AppTextField(
                controller: _code,
                focusNode: _focus,
                horizontalPadding: 12,
                keyboardType: TextInputType.visiblePassword,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _verify(),
                onChanged: (_) {
                  if (_match != null || _problem != null) {
                    setState(() {
                      _match = null;
                      _problem = null;
                    });
                  }
                },
                textStyle: AppTypography.geist(
                  16,
                  weight: FontWeight.w600,
                ).copyWith(letterSpacing: 3),
              ),
              if (_problem != null)
                Text(
                  _problem!,
                  style: AppTypography.geist(12, color: AppColors.danger),
                ),
            ],
          ),
          AppButton(
            'Verify Code',
            height: 42,
            loading: _busy && match == null,
            onPressed: _verify,
          ),
          if (match != null) ...[
            PopIn(
              duration: AppMotion.medium,
              child: _MatchCard(booking: match),
            ),
            if (!match.deskPaid)
              AppButton(
                'Mark ${Format.taka(match.dueAmount)} as Paid',
                height: 42,
                style: AppButtonStyle.surface,
                onPressed: _busy ? null : () => _markPaid(match),
              ),
            if (match.status == BookingStatus.confirmed)
              AppButton(
                'Start Session (Check-In)',
                height: 42,
                style: AppButtonStyle.accent,
                onPressed: _busy ? null : () => _startSession(match),
              )
            else
              Text(
                'This session is already in progress.',
                textAlign: TextAlign.center,
                style: AppTypography.geist(12, color: AppColors.textMuted),
              ),
          ],
        ],
      ),
    );
  }
}

/// The scan area. There is no camera scanner yet, so it leads to the field.
/// TODO: read the ticket's QR code with the camera here.
class _Scanner extends StatelessWidget {
  const _Scanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => DashedBorder(
    radius: AppRadius.md,
    color: AppColors.primary,
    child: SurfaceCard(
      outlined: false,
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: SizedBox(
        height: 200,
        width: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 16,
          children: [
            const AppIcon('qr_code', size: 48, color: AppColors.primary),
            Text(
              'Align artist QR code or enter manually below',
              style: AppTypography.geist(13, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    ),
  );
}

class _MatchCard extends StatelessWidget {
  const _MatchCard({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final muted = AppTypography.geist(12, color: AppColors.textMuted);
    return SurfaceCard(
      color: AppColors.success.withAlpha(0x0F),
      border: AppColors.success,
      child: Column(
        spacing: 12,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              StatusBadge(
                'CODE VERIFIED',
                color: AppColors.success,
                weight: FontWeight.w700,
                icon: AppIcon('check', size: 12, color: AppColors.success),
              ),
              Text('Matched', style: muted),
            ],
          ),
          Row(
            spacing: 12,
            children: [
              UserAvatar(
                size: 40,
                photo: UserAvatar.asset(booking.artistPhoto),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(booking.artistName, style: AppTypography.sora(15)),
                    Text(
                      '${booking.room} · ${StudioShift.hours} Hrs Rehearsal',
                      style: muted,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const CardLine(),
          Row(
            children: [
              Expanded(
                child: Text(
                  booking.deskPaid
                      ? 'Payment Status: Paid in full'
                      : 'Payment Status: Advance paid',
                  style: muted,
                ),
              ),
              Text(
                Format.taka(
                  booking.deskPaid ? booking.total : booking.advanceAmount,
                ),
                style: AppTypography.sora(13, color: AppColors.success),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
