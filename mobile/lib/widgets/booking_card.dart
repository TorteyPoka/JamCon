import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/helpers.dart';
import '../models/booking.dart';
import '../services/database_service.dart';
import 'glass_card.dart';

/// Used by both artist (studioView = false) and studio (studioView = true).
class BookingCard extends StatelessWidget {
  final Booking booking;
  final bool studioView;
  const BookingCard({
    super.key,
    required this.booking,
    required this.studioView,
  });

  Color get _statusColor {
    switch (booking.status) {
      case BookingStatus.pending:
        return Colors.orange;
      case BookingStatus.confirmed:
      case BookingStatus.inProgress:
        return AppColors.cyan;
      case BookingStatus.completed:
        return Colors.greenAccent;
      case BookingStatus.rejected:
      case BookingStatus.cancelled:
      case BookingStatus.expired:
        return Colors.redAccent;
    }
  }

  void _verifySession(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Verify session'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Ask the artist for their booking code.\nCollect ৳${booking.dueAmount} (70%) now.',
            ),
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(hintText: '6-digit code'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              if (controller.text.trim() == booking.verificationCode) {
                DatabaseService.instance.updateBookingStatus(
                  booking,
                  BookingStatus.completed,
                );
                Navigator.pop(dialogContext);
                showSnack(context, 'Session verified ✅');
              } else {
                showSnack(context, 'Wrong code ❌');
              }
            },
            child: const Text('Verify'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final db = DatabaseService.instance;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  studioView ? '🎤 ${booking.artistName}' : booking.studioName,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _statusColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  booking.status.label,
                  style: TextStyle(color: _statusColor, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${booking.date}  •  ${booking.shift}',
            style: const TextStyle(color: Colors.white70),
          ),
          Text(
            'Paid ৳${booking.advanceAmount} via ${booking.paymentMethod} '
            '(TrxID: ${booking.trxId})  •  Due ৳${booking.dueAmount}',
            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),
          if (!studioView && booking.status == BookingStatus.confirmed)
            Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: AppColors.gradient,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'Show this code at the studio:  ${booking.verificationCode}',
                style: const TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          if (studioView && booking.status == BookingStatus.pending)
            Row(
              children: [
                TextButton(
                  onPressed: () =>
                      db.updateBookingStatus(booking, BookingStatus.confirmed),
                  child: const Text('✅ Payment received'),
                ),
                TextButton(
                  onPressed: () =>
                      db.updateBookingStatus(booking, BookingStatus.rejected),
                  child: const Text(
                    'Reject',
                    style: TextStyle(color: Colors.redAccent),
                  ),
                ),
              ],
            ),
          if (studioView && booking.status == BookingStatus.confirmed)
            TextButton(
              onPressed: () => _verifySession(context),
              child: const Text('🔑 Verify session'),
            ),
        ],
      ),
    );
  }
}
