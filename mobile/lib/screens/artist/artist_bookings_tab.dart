import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../widgets/booking_card.dart';

class ArtistBookingsTab extends StatelessWidget {
  const ArtistBookingsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final db = DatabaseService.instance;
    final userId = AuthService.instance.currentUser!.id;
    return AnimatedBuilder(
      animation: db,
      builder: (_, __) {
        // TODO(MongoDB): load this artist's bookings
        final list = db.bookingsForArtist(userId);
        if (list.isEmpty)
          return const Center(child: Text('No bookings yet 🎶'));
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          itemBuilder: (_, i) =>
              BookingCard(booking: list[i], studioView: false),
        );
      },
    );
  }
}
