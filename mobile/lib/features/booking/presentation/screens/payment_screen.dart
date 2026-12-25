import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/router/navigation.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../services/backend/backend.dart';
import '../../../../services/payment_service.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_icon.dart';
import '../../../../widgets/app_messages.dart';
import '../../../../widgets/app_page.dart';
import '../../../../widgets/app_toggle.dart';
import '../../../../widgets/menu_rows.dart';
import '../../../../widgets/responsive.dart';
import '../../../../widgets/surface_card.dart';

import '../../../../models/booking_quote.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key, required this.quote});

  final BookingQuote quote;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  bool _paying = false;

  Future<void> _pay() async {
    setState(() => _paying = true);
    try {
      final booking = await PaymentService.instance.book(widget.quote);
      if (mounted) context.go(AppPaths.confirmed(booking.id));
    } catch (e) {
      debugPrint('Payment failed: $e');
      if (mounted) {
        showMessage(
          context,
          describeError(e, fallback: 'The payment failed. Try again.'),
        );
      }
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final BookingQuote(:studio, :day, :shift, :advance) = widget.quote;
    return PopScope(
      canPop: !_paying,
      child: AppPage(
        header: ScreenHeader(
          'Select Payment Method',
          onBack: () {
            if (_paying) return;
            context.popOr(AppPaths.summary(studio.id, day, shift));
          },
        ),
        bottomBar: BottomActionBar(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: AppButton(
              'Pay Now (${Format.taka(advance)})',
              loading: _paying,
              onPressed: _pay,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 20,
          children: [
            _AmountCard(amount: advance),
            if (studio.dummy)
              const IconLine(
                icon: 'info',
                text:
                    'This is a dummy studio for testing. No money is taken and '
                    'bKash does not open.',
              ),
            // The design's other methods need a payment gateway contract.
            const _Group(
              title: 'Online Payment Options',
              children: [
                _MethodRow(label: 'bKash', logo: 'assets/images/bkash.png'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AmountCard extends StatelessWidget {
  const _AmountCard({required this.amount});

  final int amount;

  @override
  Widget build(BuildContext context) => SurfaceCard(
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                'ADVANCE PAYABLE NOW',
                style: AppTypography.geist(
                  12,
                  color: AppColors.textSecondaryDark,
                ),
              ),
              Text(
                Format.taka(amount, decimals: true),
                style: AppTypography.sora(
                  22,
                  weight: FontWeight.w800,
                  color: AppColors.secondary,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.primaryTint,
            borderRadius: BorderRadius.circular(AppRadius.xs),
          ),
          child: Row(
            spacing: 6,
            children: [
              const AppIcon('user_lock', size: 14, color: AppColors.primary),
              Text(
                '100% SECURE',
                style: AppTypography.geist(
                  11,
                  weight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      Text(title, style: AppTypography.sora(14)),
      ...children,
    ],
  );
}

/// The selected payment method.
class _MethodRow extends StatelessWidget {
  const _MethodRow({required this.label, required this.logo});

  final String label;
  final String logo;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: true,
    child: SurfaceCard(
      radius: AppRadius.sm,
      padding: const EdgeInsets.all(14),
      border: AppColors.primary,
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.xs),
            child: Image.asset(logo, width: 32, height: 32, fit: BoxFit.cover),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: AppTypography.geist(14, weight: FontWeight.w600),
            ),
          ),
          const SelectionDot(selected: true, size: 18),
        ],
      ),
    ),
  );
}
