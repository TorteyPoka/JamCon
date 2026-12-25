import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/helpers.dart';
import '../../models/studio.dart';
import '../../services/database_service.dart';
import '../../widgets/gradient_button.dart';
import 'payment_screen.dart';

class StudioDetailScreen extends StatefulWidget {
  final Studio studio;
  const StudioDetailScreen({super.key, required this.studio});

  @override
  State<StudioDetailScreen> createState() => _StudioDetailScreenState();
}

class _StudioDetailScreenState extends State<StudioDetailScreen> {
  final _dates = List.generate(
    AppConstants.bookingWindowDays,
    (i) => DateTime.now().add(Duration(days: i)),
  );
  int _dateIndex = 0;
  String? _shift;

  @override
  Widget build(BuildContext context) {
    final studio = widget.studio;
    final date = formatDate(_dates[_dateIndex]);
    final tileWidth = (MediaQuery.of(context).size.width - 52) / 2;

    return Scaffold(
      appBar: AppBar(title: Text(studio.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '📍 ${studio.location}   •   ৳${studio.ratePerShift} per shift',
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 20),
          const Text(
            'Pick a date',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 80,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _dates.length,
              itemBuilder: (_, i) {
                final selected = _dateIndex == i;
                return GestureDetector(
                  onTap: () => setState(() {
                    _dateIndex = i;
                    _shift = null;
                  }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: 62,
                    margin: const EdgeInsets.only(right: 10),
                    decoration: BoxDecoration(
                      gradient: selected ? AppColors.gradient : null,
                      color: selected ? null : Colors.white10,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          weekdayShort[_dates[i].weekday - 1],
                          style: TextStyle(
                            color: selected ? Colors.black : Colors.white54,
                          ),
                        ),
                        Text(
                          '${_dates[i].day}',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: selected ? Colors.black : Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Pick a shift',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final shift in studio.shifts)
                _shiftTile(studio, date, shift, tileWidth),
            ],
          ),
          const SizedBox(height: 30),
          GradientButton(
            text: 'Continue to Payment',
            onTap: _shift == null
                ? null
                : () => Navigator.pushNamed(
                    context,
                    AppRoutes.payment,
                    arguments: PaymentArgs(studio, date, _shift!),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _shiftTile(Studio studio, String date, String shift, double width) {
    // TODO(MongoDB): check availability from the database
    final booked = DatabaseService.instance.isSlotBooked(
      studio.id,
      date,
      shift,
    );
    final selected = _shift == shift;
    return GestureDetector(
      onTap: booked ? null : () => setState(() => _shift = shift),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: width,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          gradient: selected ? AppColors.gradient : null,
          color: selected ? null : (booked ? Colors.white10 : Colors.white12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: booked ? Colors.transparent : AppColors.purple,
          ),
        ),
        child: Column(
          children: [
            Text(
              shift,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: selected
                    ? Colors.black
                    : (booked ? Colors.white30 : Colors.white),
              ),
            ),
            Text(
              booked ? 'Booked' : 'Available',
              style: TextStyle(
                fontSize: 12,
                color: selected
                    ? Colors.black
                    : (booked ? Colors.redAccent : AppColors.cyan),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
