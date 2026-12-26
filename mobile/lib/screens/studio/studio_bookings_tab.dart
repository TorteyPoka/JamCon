import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/booking.dart';
import '../../models/studio.dart';
import '../../services/database_service.dart';
import '../../widgets/booking_card.dart';

class StudioBookingsTab extends StatelessWidget {
  final Studio studio;
  const StudioBookingsTab({super.key, required this.studio});

  @override
  Widget build(BuildContext context) {
    final db = DatabaseService.instance;
    return AnimatedBuilder(
      animation: db,
      builder: (_, __) {
        // TODO(MongoDB): load this studio's bookings
        final list = db.bookingsForStudio(studio.id);
        final earned = list.fold<int>(0, (sum, b) {
          if (b.status == BookingStatus.completed) return sum + b.total;
          if (b.status == BookingStatus.confirmed) return sum + b.advanceAmount;
          return sum;
        });
        return Column(
          children: [
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: AppColors.gradient,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total earnings',
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '৳$earned',
                    style: const TextStyle(
                      color: Colors.black,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? const Center(child: Text('No bookings yet'))
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: list.length,
                      itemBuilder: (_, i) =>
                          BookingCard(booking: list[i], studioView: true),
                    ),
            ),
          ],
        );
      },
    );
  }
}
