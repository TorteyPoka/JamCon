import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../models/studio.dart';
import '../../../../models/studio_shift.dart';
import '../../../../widgets/menu_rows.dart';

/// The two charges that make up a booking's total.
class PriceBreakdown extends StatelessWidget {
  const PriceBreakdown({super.key, required this.studio});

  final Studio studio;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 12,
    children: [
      ValueLine(
        'Session Fee (${Format.taka(studio.ratePerHour)} × '
        '${StudioShift.hours} hrs)',
        Format.taka(studio.ratePerShift),
      ),
      ValueLine('Platform & Tech Fee', Format.taka(AppConstants.platformFee)),
    ],
  );
}
