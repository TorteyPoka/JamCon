import 'package:supabase_flutter/supabase_flutter.dart';

/// The Supabase project behind the app. Without its address the app runs on
/// the sample data, which is also what the tests use.
abstract final class Backend {
  // Both are public values. Pass them with --dart-define.
  static const _url = String.fromEnvironment('SUPABASE_URL');
  static const _key = String.fromEnvironment('SUPABASE_KEY');

  /// The "Web application" client from Google Cloud.
  static const googleClientId = String.fromEnvironment('GOOGLE_CLIENT_ID');

  /// Where links in emails and the bKash page lead back to.
  static const authLink = 'jamcon://auth';

  static SupabaseClient? client;

  static Future<void> connect() async {
    if (_url.isEmpty || _key.isEmpty) return;
    await Supabase.initialize(url: _url, publishableKey: _key, debug: false);
    client = Supabase.instance.client;
  }
}

/// A sentence for the user about [error].
String describeError(Object error, {String fallback = 'Try again.'}) {
  if (error is UserProblem) return error.message;
  final code = switch (error) {
    AuthException(:final code?) => code,
    PostgrestException(:final message) => message,
    FunctionException(:final details) when details is Map =>
      '${details['error']}',
    _ => null,
  };
  return switch (code) {
    'invalid_credentials' => 'The email or password is wrong.',
    'email_not_confirmed' => 'Confirm your email first. Check your inbox.',
    'user_already_exists' ||
    'email_exists' => 'This email already has an account.',
    'weak_password' => 'Choose a stronger password.',
    'same_password' => 'Choose a password you have not used before.',
    'over_email_send_rate_limit' ||
    'over_request_rate_limit' => 'Too many attempts. Wait a few minutes.',
    'shift_taken' => 'This shift was just taken. Pick another.',
    'studio_not_found' => 'This studio takes no bookings right now.',
    'too_many_holds' => 'Finish or wait out your other unpaid bookings first.',
    'too_far_ahead' => 'This day cannot be booked yet.',
    'hold_expired' => 'Your hold on this shift ended. Try again.',
    'payments_not_set_up' => 'Payments are not available yet.',
    'payment_unavailable' => 'bKash does not answer. Try again.',
    'cannot_cancel' => 'This booking can no longer be cancelled.',
    'not_completed' => 'You can rate a session once it is over.',
    'too_many_complaints' =>
      'You have sent many complaints today. Try again tomorrow.',
    'wrong_code' => 'No confirmed booking has this code.',
    'not_today' => 'This session is on another day.',
    'has_upcoming_bookings' => 'Finish or cancel your upcoming bookings first.',
    'no_payout_account' =>
      'Add your payment details in your profile before you request a payout.',
    'nothing_to_pay' => 'There is nothing to pay out right now.',
    'payout_already_requested' => 'Your last payout is still on its way.',
    _ when _isOffline(error) => 'No connection. Check your internet.',
    _ => fallback,
  };
}

bool _isOffline(Object error) =>
    error is AuthRetryableFetchException ||
    '$error'.contains('SocketException') ||
    '$error'.contains('ClientException');

/// A problem whose message is meant for the user.
class UserProblem implements Exception {
  const UserProblem(this.message);

  final String message;

  @override
  String toString() => message;
}
