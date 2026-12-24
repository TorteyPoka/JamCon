import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/router/navigation.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../models/studio.dart';
import '../../../../models/studio_shift.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_icon.dart';
import '../../../../widgets/app_page.dart';
import '../../../../widgets/menu_rows.dart';
import '../../../../widgets/responsive.dart';
import '../../../../widgets/surface_card.dart';
import '../../../../models/booking_quote.dart';
import '../widgets/price_breakdown.dart';

class BookingSummaryScreen extends StatefulWidget {
  const BookingSummaryScreen({super.key, required this.quote});

  final BookingQuote quote;

  @override
  State<BookingSummaryScreen> createState() => _BookingSummaryScreenState();
}

class _BookingSummaryScreenState extends State<BookingSummaryScreen> {
  bool _agreed = true;

  @override
  Widget build(BuildContext context) {
    final BookingQuote(:studio, :day, :shift, :advance) = widget.quote;
    return AppPage(
      header: ScreenHeader(
        'Booking Summary',
        onBack: () => context.popOr(AppPaths.book(studio.id)),
      ),
      bottomBar: BottomActionBar(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: AppButton(
            'Pay ${Format.taka(advance)} Advance',
            onPressed: _agreed
                ? () => context.push(AppPaths.payment(studio.id, day, shift))
                : null,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20,
        children: [
          _StudioCard(studio: studio),
          SurfaceCard(
            child: Column(
              spacing: 12,
              children: [
                _when('calendar', Format.fullDate(day)),
                const CardLine(),
                _when(
                  'alarm_clock',
                  '${shift.range} (${StudioShift.hours} Hours)',
                ),
              ],
            ),
          ),
          _Pricing(quote: widget.quote),
          _Agreement(
            agreed: _agreed,
            onChanged: (value) => setState(() => _agreed = value),
          ),
        ],
      ),
    );
  }

  Widget _when(String icon, String text) => IconLine(
    icon: icon,
    iconSize: 18,
    text: text,
    style: AppTypography.geist(14, weight: FontWeight.w500),
  );
}

class _StudioCard extends StatelessWidget {
  const _StudioCard({required this.studio});

  final Studio studio;

  @override
  Widget build(BuildContext context) => SurfaceCard(
    padding: const EdgeInsets.all(12),
    child: Row(
      spacing: 12,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: Image.asset(
            studio.image,
            width: 64,
            height: 64,
            fit: BoxFit.cover,
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(studio.name, style: AppTypography.sora(16)),
              Text(
                '${studio.room} · Premium Setup',
                style: AppTypography.geist(
                  12,
                  color: AppColors.textSecondaryDark,
                ),
              ),
              Text(
                studio.location,
                style: AppTypography.geist(
                  12,
                  color: AppColors.textSecondaryDark,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Pricing extends StatelessWidget {
  const _Pricing({required this.quote});

  final BookingQuote quote;

  @override
  Widget build(BuildContext context) {
    final percent = (AppConstants.advancePercent * 100).round();
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text('Pricing Breakdown', style: AppTypography.sora(14)),
          PriceBreakdown(studio: quote.studio),
          const CardLine(),
          ValueLine(
            'Total Amount',
            Format.taka(quote.total),
            labelStyle: AppTypography.sora(14),
            valueStyle: AppTypography.sora(16),
          ),
          const CardLine(dashed: true),
          _Part(
            label: '$percent% Advance Online',
            labelStyle: AppTypography.geist(
              13,
              weight: FontWeight.w600,
              color: AppColors.secondary,
            ),
            note: 'Secures your booking immediately',
            amount: Format.taka(quote.advance),
            amountStyle: AppTypography.sora(16, color: AppColors.secondary),
          ),
          _Part(
            label: 'Pay at Studio',
            labelStyle: AppTypography.geist(13),
            note: 'Via Cash, UPI, or Card on arrival',
            amount: Format.taka(quote.dueAtStudio),
            amountStyle: AppTypography.sora(14),
          ),
        ],
      ),
    );
  }
}

class _Part extends StatelessWidget {
  const _Part({
    required this.label,
    required this.labelStyle,
    required this.note,
    required this.amount,
    required this.amountStyle,
  });

  final String label;
  final TextStyle labelStyle;
  final String note;
  final String amount;
  final TextStyle amountStyle;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Text(label, style: labelStyle),
            Text(
              note,
              style: AppTypography.geist(
                11,
                color: AppColors.textSecondaryDark,
              ),
            ),
          ],
        ),
      ),
      Text(amount, style: amountStyle),
    ],
  );
}

class _Agreement extends StatelessWidget {
  const _Agreement({required this.agreed, required this.onChanged});

  final bool agreed;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    checked: agreed,
    child: InkWell(
      onTap: () => onChanged(!agreed),
      child: Row(
        spacing: 10,
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: agreed ? AppColors.primary : AppColors.surfaceDark,
              borderRadius: BorderRadius.circular(AppRadius.badge),
              border: agreed ? null : Border.all(color: AppColors.border),
            ),
            child: agreed
                ? const Center(child: AppIcon('check', size: 12))
                : null,
          ),
          Expanded(
            child: Text(
              'I agree to the cancellation policy and studio rules.',
              style: AppTypography.geist(
                12,
                color: AppColors.textSecondaryDark,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
