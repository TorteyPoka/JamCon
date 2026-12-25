import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_user.dart';
import 'backend/backend.dart';
import 'database_service.dart';
import 'push_service.dart';

/// Signing in and out with Supabase. Without a backend any email and password
/// signs in to the sample data.
class AuthService extends ChangeNotifier {
  AuthService._();
  static final AuthService instance = AuthService._();

  static const demoArtistId = 'alex.music@gmail.com';
  static const demoManagerId = 'habib@audiotemple.com';
  static const demoAdminId = 'admin@jamcon.test';

  /// Accounts for testing sign in with an ID instead of an email address.
  static const _idDomain = 'jamcon.test';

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
    demoAdminId: const AppUser(
      id: demoAdminId,
      name: 'Admin',
      email: demoAdminId,
      role: UserRole.admin,
    ),
  };

  final SupabaseClient? _client = Backend.client;

  AppUser? currentUser;

  /// Turns true when the user came back through a password reset link.
  final ValueNotifier<bool> recovering = ValueNotifier(false);

  Future<void>? _entering;

  // ---- The session ----

  /// Signs in again after a restart and follows links from emails.
  Future<void> restore() async {
    final auth = _client?.auth;
    if (auth == null) return;
    auth.onAuthStateChange.listen((change) {
      switch (change.event) {
        case AuthChangeEvent.passwordRecovery:
          recovering.value = true;
          _enter().catchError(_onEnterFailed);
        case AuthChangeEvent.signedIn:
          _enter().catchError(_onEnterFailed);
        case AuthChangeEvent.signedOut:
          if (currentUser != null) _leave();
        default:
      }
      // A link that is out of date ends up here.
    }, onError: (Object e) => _report(e, 'This link no longer works.'));
    if (auth.currentSession == null) return;
    try {
      await _enter(cachedFirst: true);
      await refresh();
    } catch (e) {
      _onEnterFailed(e);
    }
  }

  void _onEnterFailed(Object e) => _report(e, 'Could not load your account.');

  /// Loads the account once, however many events ask for it.
  Future<void> _enter({bool cachedFirst = false}) {
    if (_entering case final running?) return running;
    if (currentUser?.id == _client!.auth.currentUser?.id) return Future.value();
    return _entering = _load(cachedFirst);
  }

  Future<void> _load(bool cachedFirst) async {
    try {
      currentUser = await DatabaseService.instance.load(
        cachedFirst: cachedFirst,
      );
      notifyListeners();
      unawaited(PushService.start());
    } finally {
      _entering = null;
    }
  }

  Future<void> _leave() async {
    currentUser = null;
    notifyListeners();
    await DatabaseService.instance.clear();
  }

  /// Loads everything again. Keeps what is there without a connection.
  Future<void> refresh() async {
    if (_client == null || currentUser == null) return;
    try {
      final user = await DatabaseService.instance.load();
      if (currentUser == null) return; // Signed out in the meantime.
      currentUser = user;
      notifyListeners();
    } catch (e) {
      debugPrint('Refresh failed: $e');
    }
  }

  void refreshIfStale() {
    if (_client != null && DatabaseService.instance.isStale) refresh();
  }

  void _report(Object error, String fallback) {
    debugPrint('Session problem: $error');
    DatabaseService.instance.onProblem?.call(
      describeError(error, fallback: fallback),
    );
  }

  // ---- Signing in ----

  /// A known email keeps the role it registered with. [email] may also be the
  /// ID of a test account.
  Future<void> signIn({required String email, required String password}) async {
    if (!email.contains('@')) email = '$email@$_idDomain';
    if (_client case final client?) {
      await client.auth.signInWithPassword(email: email, password: password);
      return _enter();
    }
    await Future.delayed(const Duration(milliseconds: 600)); // fake network
    final id = email.toLowerCase();
    _enterDemo(
      _accounts[id] ??
          AppUser(
            id: id,
            name: email.split('@').first,
            email: email,
            role: UserRole.artist,
          ),
    );
  }

  /// Returns false when the email address has to be confirmed first.
  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    if (_client case final client?) {
      final reply = await client.auth.signUp(
        email: email,
        password: password,
        emailRedirectTo: Backend.authLink,
        data: {
          'full_name': name,
          'role': role == UserRole.studio ? 'manager' : 'artist',
        },
      );
      if (reply.session == null) return false;
      await _enter();
      return true;
    }
    await Future.delayed(const Duration(milliseconds: 600));
    _enterDemo(
      AppUser(id: email.toLowerCase(), name: name, email: email, role: role),
    );
    return true;
  }

  /// Signs in or registers with Google. Returns false when the user stopped.
  /// [role] is null when an existing account is meant.
  Future<bool> signInWithGoogle({UserRole? role}) async {
    final client = _client;
    if (client == null) {
      await signIn(email: demoArtistId, password: '');
      return true;
    }
    if (Backend.googleClientId.isEmpty) {
      throw const UserProblem('Google sign-in is not available yet.');
    }
    if (kIsWeb) {
      return client.auth.signInWithOAuth(OAuthProvider.google);
    }
    final google = GoogleSignIn.instance;
    await google.initialize(serverClientId: Backend.googleClientId);
    final GoogleSignInAccount account;
    try {
      account = await google.authenticate();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return false;
      rethrow;
    }
    // Hold back the automatic loading until the role is set.
    final ready = Completer<void>();
    _entering = ready.future;
    try {
      await client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: account.authentication.idToken!,
      );
      if (role == UserRole.studio) await client.rpc<void>('become_manager');
    } finally {
      _entering = null;
      ready.complete();
    }
    await _enter();
    return true;
  }

  Future<void> sendPasswordReset(String email) => _client == null
      ? Future.delayed(const Duration(milliseconds: 400))
      : _client.auth.resetPasswordForEmail(email, redirectTo: Backend.authLink);

  Future<void> setPassword(String password) async =>
      _client?.auth.updateUser(UserAttributes(password: password));

  // ---- The account ----

  /// A new email address counts once its owner has confirmed it. Returns
  /// whether that is still to come.
  Future<bool> updateProfile({
    String? name,
    String? email,
    String? phone,
    Uint8List? photo,
  }) async {
    final user = currentUser;
    if (user == null) return false;
    final client = _client;
    final newEmail = client != null && email != null && email != user.email;
    currentUser = user.copyWith(
      name: name,
      email: newEmail ? null : email,
      phone: phone,
      pickedPhoto: photo,
    );
    if (client == null) _accounts[user.id] = currentUser!;
    notifyListeners();
    await DatabaseService.instance.save((remote) async {
      if (photo != null) await remote.savePhoto(photo, replaces: user.photo);
      if (name != null || phone != null) {
        await remote.saveProfile({'full_name': ?name, 'phone': ?phone});
      }
      if (newEmail) {
        await client.auth.updateUser(
          UserAttributes(email: email),
          emailRedirectTo: Backend.authLink,
        );
      }
    });
    return newEmail;
  }

  Future<void> signOut() async {
    await PushService.stop();
    if (_client != null) {
      await _leave();
      // Works without a connection too: the session is gone from the phone.
      await _client.auth
          .signOut(scope: SignOutScope.local)
          .catchError((Object e) => debugPrint('Sign-out: $e'));
      return;
    }
    currentUser = null;
    notifyListeners();
  }

  /// Removes the account for good. Payment records stay, without the name.
  Future<void> deleteAccount() async {
    await DatabaseService.instance.remote?.deleteAccount();
    await signOut();
  }

  void _enterDemo(AppUser user) {
    _accounts[user.id] = user;
    currentUser = user;
    notifyListeners();
  }
}
