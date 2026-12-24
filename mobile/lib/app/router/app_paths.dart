import '../../core/utils/helpers.dart';
import '../../models/studio_shift.dart';

abstract final class AppPaths {
  static const splash = '/';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const public = {splash, onboarding, login};

  // Artist
  static const home = '/home';
  static const jamNotes = '/home/notes';
  static const studios = '/studios';
  static const bookings = '/bookings';
  static const pastBookings = '/bookings?tab=past';
  static const profile = '/profile';

  static String studio(String id) => '/studios/$id';

  static String book(String id, {StudioShift? shift}) =>
      '/studios/$id/book${shift == null ? '' : '?shift=${shift.name}'}';

  static String summary(String id, DateTime day, StudioShift shift) =>
      '/studios/$id/summary?date=${formatDate(day)}&shift=${shift.name}';

  static String payment(String id, DateTime day, StudioShift shift) =>
      '/studios/$id/payment?date=${formatDate(day)}&shift=${shift.name}';

  static String booking(String id) => '/bookings/$id';
  static String confirmed(String id) => '/bookings/$id/confirmed';
  static String ticket(String id) => '/bookings/$id/ticket';

  // Manager
  static const manager = '/manager';
  static const dashboard = '/manager/dashboard';
  static const revenue = '/manager/dashboard/revenue';
  static const requests = '/manager/bookings?tab=requests';
  static const activeJams = '/manager/bookings?tab=active';
  static const managerBookings = '/manager/bookings';
  static const manageStudio = '/manager/studio';
  static const managerProfile = '/manager/profile';
  static const shifts = '/manager/shifts';

  static String verify([String? code]) =>
      '/manager/bookings/verify${code == null ? '' : '?code=$code'}';
}
