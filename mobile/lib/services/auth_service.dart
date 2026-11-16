import '../models/app_user.dart';

/// Authentication placeholder.
/// TODO(Supabase): replace the bodies below with Supabase Auth calls.
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  AppUser? currentUser;

  Future<AppUser> signIn({
    required String email,
    required String password,
    required UserRole role,
  }) async {
    // TODO(Supabase): await supabase.auth.signInWithPassword(email: email, password: password);
    await Future.delayed(const Duration(milliseconds: 600)); // fake network
    currentUser = AppUser(
      id: email.toLowerCase(),
      name: email.split('@').first,
      email: email,
      role: role,
    );
    return currentUser!;
  }

  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    // TODO(Supabase): await supabase.auth.signUp(email: email, password: password);
    // TODO(MongoDB): save the user profile (name, role) in the users collection
    await Future.delayed(const Duration(milliseconds: 600));
    currentUser = AppUser(id: email.toLowerCase(), name: name, email: email, role: role);
    return currentUser!;
  }

  Future<void> signOut() async {
    // TODO(Supabase): await supabase.auth.signOut();
    currentUser = null;
  }
}
