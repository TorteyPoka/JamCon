import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/app_user.dart';
import '../models/booking.dart';
import '../models/studio.dart';

/// Database placeholder (in-memory demo data).
/// TODO(MongoDB): replace each method with an API / MongoDB call.
/// Methods are synchronous now; make them `Future` when the real DB is added.
class DatabaseService extends ChangeNotifier {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  // TODO(MongoDB): collection "studios"
  final List<Studio> _studios = [
    Studio(id: 's1', ownerId: 'demo', name: 'Echo Chamber Studio', location: 'Dhanmondi, Dhaka', ratePerShift: 1500, rating: 4.8),
    Studio(id: 's2', ownerId: 'demo2', name: 'Soundwave Jam Room', location: 'Uttara, Dhaka', ratePerShift: 1200, rating: 4.5),
    Studio(id: 's3', ownerId: 'demo3', name: 'Beat Box Arena', location: 'Gulshan, Dhaka', ratePerShift: 2000, rating: 4.9),
  ];

  // TODO(MongoDB): collection "bookings"
  final List<Booking> _bookings = [];

  List<Studio> getStudios() => List.unmodifiable(_studios);

  /// Finds the studio owned by this user, or creates one (first login).
  Studio studioForOwner(AppUser user) {
    // TODO(MongoDB): find studio by ownerId, insert if missing
    return _studios.firstWhere((s) => s.ownerId == user.id, orElse: () {
      final s = Studio(
        id: 's${_studios.length + 1}',
        ownerId: user.id,
        name: '${user.name} Studio',
        location: 'Dhaka',
        ratePerShift: 1500,
      );
      _studios.add(s);
      return s;
    });
  }

  void updateStudio(Studio studio) {
    // TODO(MongoDB): update studio document (rate, shifts)
    notifyListeners();
  }

  bool isSlotBooked(String studioId, String date, String shift) {
    // TODO(MongoDB): query bookings by studioId + date + shift
    return _bookings.any((b) =>
        b.studioId == studioId &&
        b.date == date &&
        b.shift == shift &&
        b.status != BookingStatus.rejected);
  }

  Booking createBooking({
    required AppUser artist,
    required Studio studio,
    required String date,
    required String shift,
    required String method,
    required String trxId,
  }) {
    // TODO(MongoDB): insert booking document
    final booking = Booking(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      studioId: studio.id,
      studioName: studio.name,
      artistId: artist.id,
      artistName: artist.name,
      date: date,
      shift: shift,
      total: studio.ratePerShift,
      paymentMethod: method,
      trxId: trxId,
      verificationCode: (100000 + Random().nextInt(900000)).toString(),
    );
    _bookings.add(booking);
    notifyListeners();
    return booking;
  }

  List<Booking> bookingsForArtist(String artistId) {
    // TODO(MongoDB): find bookings by artistId
    return _bookings.where((b) => b.artistId == artistId).toList().reversed.toList();
  }

  List<Booking> bookingsForStudio(String studioId) {
    // TODO(MongoDB): find bookings by studioId
    return _bookings.where((b) => b.studioId == studioId).toList().reversed.toList();
  }

  void updateBookingStatus(Booking booking, BookingStatus status) {
    // TODO(MongoDB): update booking status
    booking.status = status;
    notifyListeners();
  }
}
