import 'package:flutter/material.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/router/navigation.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/app_clock.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/helpers.dart';
import '../../../../models/studio.dart';
import '../../../../models/studio_shift.dart';
import '../../../../services/database_service.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_messages.dart';
import '../../../../widgets/app_page.dart';
import '../../../../widgets/app_sheet.dart';
import '../../../../widgets/app_toggle.dart';
import '../../../../widgets/responsive.dart';
import '../../../../widgets/shift_card.dart';
import '../../../../widgets/week_calendar.dart';

/// Sets which shifts artists can book. A tap moves a shift from available to
/// active (highlighted) to unavailable.
class ManageShiftsScreen extends StatefulWidget {
  const ManageShiftsScreen({super.key, required this.studio});

  final Studio studio;

  @override
  State<ManageShiftsScreen> createState() => _ManageShiftsScreenState();
}

class _ManageShiftsScreenState extends State<ManageShiftsScreen> {
  static const _weekdays = [
    'Mondays', 'Tuesdays', 'Wednesdays', 'Thursdays', 'Fridays', //
    'Saturdays', 'Sundays',
  ];

  final _db = DatabaseService.instance;
  late DateTime _day = AppClock.today;
  late Map<StudioShift, ShiftAvailability> _shifts = _load();
  bool _weekly = true;
  bool _changed = false;

  Map<StudioShift, ShiftAvailability> _load() => {
    for (final shift in StudioShift.values)
      shift: _db.availability(widget.studio.id, _day, shift),
  };

  Future<bool> _mayDiscard() async =>
      !_changed ||
      await confirmSheet(
        context,
        title: 'Discard Changes?',
        message: 'The changes for ${Format.shortDate(_day)} are not saved.',
        cancelLabel: 'Keep Editing',
        confirmLabel: 'Discard',
        danger: true,
      );

  Future<void> _selectDay(DateTime day) async {
    if (day == _day || !await _mayDiscard() || !mounted) return;
    setState(() {
      _day = day;
      _shifts = _load();
      _changed = false;
    });
  }

  Future<void> _back() async {
    if (await _mayDiscard() && mounted) context.popOr(AppPaths.managerProfile);
  }

  void _toggle(StudioShift shift) => setState(() {
    final next = (_shifts[shift]!.index + 1) % ShiftAvailability.values.length;
    _shifts[shift] = ShiftAvailability.values[next];
    _changed = true;
  });

  void _save() {
    _db.saveAvailability(widget.studio.id, _day, _shifts, weekly: _weekly);
    setState(() => _changed = false);
    showMessage(
      context,
      _weekly
          ? 'Saved for all ${_weekdays[_day.weekday - 1]}'
          : 'Saved for ${Format.shortDate(_day)}',
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_changed,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _back();
    },
    child: AppPage(
      padding: const EdgeInsets.symmetric(vertical: 16),
      header: ScreenHeader('Manage Shifts', outlinedBack: false, onBack: _back),
      bottomBar: BottomActionBar(
        raised: true,
        raisedInset: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: AppButton('Save Changes', onPressed: _save),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WeekCalendar(selected: _day, onSelected: _selectDay),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 32, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Text(
                  'Select Active Shift Slots',
                  style: AppTypography.sora(14),
                ),
                for (final shift in StudioShift.values) _card(shift),
                _Recurring(
                  weekday: _weekdays[_day.weekday - 1],
                  value: _weekly,
                  onChanged: (value) => setState(() => _weekly = value),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _card(StudioShift shift) {
    final booking = _db.bookingInSlot(
      widget.studio.id,
      formatDate(_day),
      shift.key,
    );
    return ShiftCard(
      shift: shift,
      selectedLabel: 'AVAILABLE',
      unavailableColor: AppColors.backgroundDark,
      bookedBy: booking?.artistName,
      state: booking != null
          ? ShiftCardState.booked
          : switch (_shifts[shift]!) {
              ShiftAvailability.available => ShiftCardState.available,
              ShiftAvailability.active => ShiftCardState.selected,
              ShiftAvailability.unavailable => ShiftCardState.unavailable,
            },
      onTap: booking == null ? () => _toggle(shift) : null,
    );
  }
}

class _Recurring extends StatelessWidget {
  const _Recurring({
    required this.weekday,
    required this.value,
    required this.onChanged,
  });

  final String weekday;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Text('Set Recurring Weekly', style: AppTypography.sora(13)),
            Text(
              'Apply this shift pattern to all $weekday',
              style: AppTypography.geist(
                11,
                color: AppColors.textSecondaryDark,
              ),
            ),
          ],
        ),
      ),
      AppToggle(
        label: 'Set Recurring Weekly',
        value: value,
        onChanged: onChanged,
      ),
    ],
  );
}
