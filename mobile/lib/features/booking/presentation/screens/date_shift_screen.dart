import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/router/navigation.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/app_clock.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../models/studio.dart';
import '../../../../models/studio_shift.dart';
import '../../../../services/backend/backend.dart';
import '../../../../services/database_service.dart';
import '../../../../widgets/progress_motion.dart';
import '../../../../widgets/app_messages.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_page.dart';
import '../../../../widgets/app_sheet.dart';
import '../../../../widgets/menu_rows.dart';
import '../../../../widgets/responsive.dart';
import '../../../../widgets/shift_card.dart';
import '../../../../widgets/surface_card.dart';
import '../../../../widgets/week_calendar.dart';
import '../../../../models/booking_quote.dart';
import '../widgets/price_breakdown.dart';

class DateShiftScreen extends StatefulWidget {
  const DateShiftScreen({super.key, required this.studio, this.initialShift});

  final Studio studio;
  final StudioShift? initialShift;

  @override
  State<DateShiftScreen> createState() => _DateShiftScreenState();
}

class _DateShiftScreenState extends State<DateShiftScreen> {
  final _db = DatabaseService.instance;
  late DateTime _day;
  StudioShift? _shift;

  @override
  void initState() {
    super.initState();
    _pickFirst();
    _load(AppClock.today, then: _pickFirst);
  }

  /// Asks again each time, because other artists book too.
  Future<void> _load(DateTime from, {VoidCallback? then}) async {
    try {
      await _db.loadShifts(widget.studio.id, from);
      if (mounted) setState(() => then?.call());
    } catch (e) {
      debugPrint('Loading shifts failed: $e');
      if (mounted) showMessage(context, describeError(e));
    }
  }

  void _pickFirst() {
    // Start on the first day that still has a shift to offer.
    final today = AppClock.today;
    _day = [
      for (var i = 0; i < 7; i++)
        DateTime(today.year, today.month, today.day + i),
    ].firstWhere((day) => _firstOpen(day) != null, orElse: () => today);
    final wanted = widget.initialShift;
    _shift = wanted != null && _isOpen(_day, wanted)
        ? wanted
        : _firstOpen(_day);
  }

  bool _isOpen(DateTime day, StudioShift shift) =>
      _db.isShiftOpen(widget.studio, day, shift);

  StudioShift? _firstOpen(DateTime day) =>
      StudioShift.values.where((s) => _isOpen(day, s)).firstOrNull;

  void _selectDay(DateTime day) {
    void pick() {
      if (_shift == null || !_isOpen(_day, _shift!)) _shift = _firstOpen(_day);
    }

    setState(() {
      _day = day;
      pick();
    });
    if (!_db.shiftsLoaded(widget.studio.id, day)) _load(day, then: pick);
  }

  void _showBreakdown() {
    final quote = BookingQuote(
      studio: widget.studio,
      day: _day,
      shift: _shift!,
    );
    showAppSheet<void>(
      context,
      title: 'Pricing Breakdown',
      subtitle: widget.studio.name,
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          PriceBreakdown(studio: widget.studio),
          const CardLine(),
          ValueLine(
            'Total Amount',
            Format.taka(quote.total),
            labelStyle: AppTypography.sora(14),
            valueStyle: AppTypography.sora(16),
          ),
          const SizedBox(height: 4),
          AppButton('Close', onPressed: () => Navigator.pop(sheet)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _db,
    builder: (context, _) => AppPage(
      padding: const EdgeInsets.symmetric(vertical: 16),
      header: ScreenHeader(
        'Select Date & Shift',
        onBack: () => context.popOr(AppPaths.studio(widget.studio.id)),
      ),
      bottomBar: BottomActionBar(
        raised: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: _PriceLine(
                price: widget.studio.ratePerShift,
                onBreakdown: _shift == null ? null : _showBreakdown,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: AppButton(
                'Continue',
                onPressed: _shift == null || !_isOpen(_day, _shift!)
                    ? null
                    : () => context.push(
                        AppPaths.summary(widget.studio.id, _day, _shift!),
                      ),
              ),
            ),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 24,
        children: [
          WeekCalendar(selected: _day, onSelected: _selectDay),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Select Shift Slot', style: AppTypography.sora(14)),
                const SizedBox(height: 12),
                if (!_db.shiftsLoaded(widget.studio.id, _day))
                  for (var i = 0; i < StudioShift.values.length; i++)
                    Padding(
                      padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
                      child: const Skeleton(height: 60),
                    )
                else
                  for (final (i, shift) in StudioShift.values.indexed)
                    Padding(
                      padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
                      child: ShiftCard(
                        shift: shift,
                        state: !_isOpen(_day, shift)
                            ? ShiftCardState.unavailable
                            : shift == _shift
                            ? ShiftCardState.selected
                            : ShiftCardState.available,
                        onTap: _isOpen(_day, shift)
                            ? () => setState(() => _shift = shift)
                            : null,
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _PriceLine extends StatelessWidget {
  const _PriceLine({required this.price, required this.onBreakdown});

  final int price;
  final VoidCallback? onBreakdown;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Text(
              'Selected Shift Price',
              style: AppTypography.geist(12, color: AppColors.textMuted),
            ),
            Text.rich(
              TextSpan(
                text: '${Format.taka(price)} ',
                children: [
                  TextSpan(
                    text: 'for ${StudioShift.hours} hrs',
                    style: AppTypography.sora(
                      11,
                      weight: FontWeight.w400,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              style: AppTypography.sora(18),
            ),
          ],
        ),
      ),
      if (onBreakdown != null)
        TextLink(
          'View Breakdown',
          onPressed: onBreakdown!,
          style: AppTypography.geist(
            12,
            weight: FontWeight.w600,
            color: AppColors.secondary,
          ),
        ),
    ],
  );
}
