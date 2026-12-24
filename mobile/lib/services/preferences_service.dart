import 'package:flutter/foundation.dart';

/// Settings of the signed-in user, kept in memory.
/// TODO(MongoDB): store these with the user document.
class PreferencesService extends ChangeNotifier {
  PreferencesService._();
  static final PreferencesService instance = PreferencesService._();

  /// The topic of a manager's notices about paid bookings.
  static const newBookings = 'New bookings';

  final Map<String, bool> _notifications = {};
  String _paymentMethod = 'bKash';
  String _payoutName = '';
  String _payoutNumber = '';

  /// The method that is preselected at checkout.
  String get paymentMethod => _paymentMethod;
  set paymentMethod(String value) {
    _paymentMethod = value;
    notifyListeners();
  }

  /// Where a studio receives its payouts.
  String get payoutName => _payoutName;
  String get payoutNumber => _payoutNumber;

  void savePayoutAccount({required String name, required String number}) {
    _payoutName = name;
    _payoutNumber = number;
    notifyListeners();
  }

  bool notifies(String topic) => _notifications[topic] ?? true;

  void setNotifies(String topic, bool value) {
    _notifications[topic] = value;
    notifyListeners();
  }
}
