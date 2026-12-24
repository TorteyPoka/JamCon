class AppConstants {
  static const appName = 'JamCon';
  static const tagline = 'Jamming Connection';

  // TODO(bKash Merchant): remove personal number once merchant API is integrated
  static const paymentNumber = '01793418776';

  static const double advancePercent = 0.3; // 30% online, 70% at studio
  static const platformFee = 100; // BDT, per booking
  static const bookingWindowDays = 14;
  static const paymentMethods = ['bKash', 'Nagad', 'Rocket'];

  static const defaultShifts = [
    '10am - 1pm',
    '1pm - 4pm',
    '4pm - 7pm',
    '7pm - 10pm',
  ];
}
