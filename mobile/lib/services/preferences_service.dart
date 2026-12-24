import 'package:flutter/foundation.dart';

import 'database_service.dart';

/// Settings of the signed-in user.
class PreferencesService extends ChangeNotifier {
  PreferencesService._();
  static final PreferencesService instance = PreferencesService._();

  // The topics people can switch off.
  static const newBookings = 'New bookings';
  static const cancellations = 'Cancellations';
  static const bookingUpdates = 'Booking updates';
  static const sessionReminders = 'Session reminders';

  /// The kind of notification behind each topic, as the database names it.
  static const _kinds = {
    newBookings: 'booking_confirmed',
    cancellations: 'booking_cancelled',
    bookingUpdates: 'booking_cancelled',
    sessionReminders: 'session_reminder',
  };

  final Map<String, bool> _notifications = {};
  String _payoutName = '';
  String _payoutNumber = '';

  void load({
    required Map<String, dynamic> topics,
    required Map<dynamic, dynamic>? payout,
  }) {
    _notifications
      ..clear()
      ..addAll(topics.cast<String, bool>());
    _payoutName = '${payout?['holder'] ?? ''}';
    _payoutNumber = '${payout?['number'] ?? ''}';
    notifyListeners();
  }

  /// Where a studio receives its payouts.
  String get payoutName => _payoutName;
  String get payoutNumber => _payoutNumber;

  void savePayoutAccount({required String name, required String number}) {
    _payoutName = name;
    _payoutNumber = number;
    notifyListeners();
    DatabaseService.instance.save(
      (remote) => remote.savePayoutAccount(name, number),
    );
  }

  bool notifies(String topic) => _notifications[_kinds[topic]] ?? true;

  void setNotifies(String topic, bool value) {
    _notifications[_kinds[topic]!] = value;
    notifyListeners();
    final topics = Map.of(_notifications);
    DatabaseService.instance.save(
      (remote) => remote.saveProfile({'notifications': topics}),
    );
  }
}
