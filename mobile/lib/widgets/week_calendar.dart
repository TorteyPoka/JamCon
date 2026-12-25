import 'package:flutter/material.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_radius.dart';
import '../app/theme/app_typography.dart';
import '../core/utils/app_clock.dart';
import '../core/utils/formatters.dart';
import 'app_icon.dart';

/// One week of days with arrows to page through the weeks. Past days are
/// disabled.
class WeekCalendar extends StatefulWidget {
  const WeekCalendar({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final DateTime selected;
  final ValueChanged<DateTime> onSelected;

  @override
  State<WeekCalendar> createState() => _WeekCalendarState();
}

class _WeekCalendarState extends State<WeekCalendar> {
  late DateTime _monday = _mondayOf(widget.selected);

  static DateTime _mondayOf(DateTime d) =>
      DateTime(d.year, d.month, d.day - (d.weekday - 1));

  static DateTime _addDays(DateTime d, int days) =>
      DateTime(d.year, d.month, d.day + days);

  bool get _canGoBack => _monday.isAfter(AppClock.today);

  @override
  Widget build(BuildContext context) {
    // The month most of the week falls in.
    final month = _addDays(_monday, 3);
    return Column(
      children: [
        Padding(
          // The arrows' touch areas reach into the 16 px side margin.
          padding: const EdgeInsets.only(left: 16, right: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  Format.monthYear(month),
                  style: AppTypography.sora(14),
                ),
              ),
              _arrow('arrow_left', 'Previous week', _canGoBack, -7),
              _arrow('arrow_right', 'Next week', true, 7),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [for (var i = 0; i < 7; i++) _day(_addDays(_monday, i))],
          ),
        ),
      ],
    );
  }

  Widget _arrow(String icon, String label, bool enabled, int days) => Semantics(
    button: true,
    enabled: enabled,
    label: label,
    child: InkWell(
      borderRadius: BorderRadius.circular(AppRadius.badge),
      onTap: enabled
          ? () => setState(() => _monday = _addDays(_monday, days))
          : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: AppIcon(
          icon,
          size: 12,
          color: enabled ? AppColors.text : AppColors.textMuted,
        ),
      ),
    ),
  );

  Widget _day(DateTime day) {
    final selected = day == widget.selected;
    final past = day.isBefore(AppClock.today);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      side: selected ? BorderSide.none : BorderSide(color: AppColors.border),
    );
    return Semantics(
      button: true,
      selected: selected,
      enabled: !past,
      label: Format.fullDate(day),
      excludeSemantics: true,
      child: Opacity(
        opacity: past ? .35 : 1,
        child: Material(
          color: selected ? AppColors.primary : AppColors.surface,
          shape: shape,
          child: InkWell(
            customBorder: shape,
            onTap: past ? null : () => widget.onSelected(day),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Column(
                spacing: 4,
                children: [
                  Text(
                    Format.weekday(day),
                    style: AppTypography.geist(
                      10,
                      color: selected ? Colors.white : AppColors.textMuted,
                    ),
                  ),
                  Text(
                    '${day.day}',
                    style: AppTypography.sora(
                      14,
                      color: selected ? Colors.white : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
