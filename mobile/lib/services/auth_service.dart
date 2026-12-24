import 'package:flutter/foundation.dart';

import '../models/app_user.dart';

/// Authentication placeholder. Any email and password signs in.
/// TODO(Supabase): replace the bodies below with Supabase Auth calls.
class AuthService extends ChangeNotifier {
  AuthService._();
  static final AuthService instance = AuthService._();

  static const demoArtistId = 'alex.music@gmail.com';
  static const demoManagerId = 'habib@audiotemple.com';

  // TODO(MongoDB): collection "users"
  final Map<String, AppUser> _accounts = {
    demoArtistId: const AppUser(
      id: demoArtistId,
      name: 'Alex Johnson',
      email: demoArtistId,
      phone: '+91 98765 43210',
      role: UserRole.artist,
      photo: 'assets/images/avatar_artist.png',
    ),
    demoManagerId: const AppUser(
      id: demoManagerId,
      name: 'Habib Rehman',
      email: demoManagerId,
      role: UserRole.studio,
      photo: 'assets/images/avatar_manager.png',
    ),
  };

  AppUser? currentUser;

  /// A known email keeps the role it registered with. [role] only applies to
  /// an email that has no account yet.
  Future<AppUser> signIn({
    required String email,
    required String password,
    UserRole role = UserRole.artist,
  }) async {
    // TODO(Supabase): await supabase.auth.signInWithPassword(email: email, password: password);
    await Future.delayed(const Duration(milliseconds: 600)); // fake network
    final id = email.toLowerCase();
    return _enter(
      _accounts[id] ??
          AppUser(
            id: id,
            name: email.split('@').first,
            email: email,
            role: role,
          ),
    );
  }

  /// TODO(Supabase): supabase.auth.signInWithOAuth for Google and Apple.
  Future<AppUser> signInWithProvider(String provider) =>
      signIn(email: demoArtistId, password: '');

  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    // TODO(Supabase): await supabase.auth.signUp(email: email, password: password);
    // TODO(MongoDB): save the user profile (name, role) in the users collection
    await Future.delayed(const Duration(milliseconds: 600));
    return _enter(
      AppUser(id: email.toLowerCase(), name: name, email: email, role: role),
    );
  }

  /// TODO(Supabase): await supabase.auth.resetPasswordForEmail(email);
  Future<void> sendPasswordReset(String email) =>
      Future.delayed(const Duration(milliseconds: 400));

  void updateProfile({
    String? name,
    String? email,
    String? phone,
    Uint8List? photo,
  }) {
    // TODO(MongoDB): update the user document
    final user = currentUser;
    if (user == null) return;
    _enter(
      user.copyWith(name: name, email: email, phone: phone, pickedPhoto: photo),
    );
  }

  Future<void> signOut() async {
    // TODO(Supabase): await supabase.auth.signOut();
    currentUser = null;
    notifyListeners();
  }

  AppUser _enter(AppUser user) {
    _accounts[user.id] = user;
    currentUser = user;
    notifyListeners();
    return user;
  }
}
