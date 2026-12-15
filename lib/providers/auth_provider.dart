import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/storage_service.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

/// Owns the signed-in user and profile. Action methods return `null` on
/// success or a user-friendly error message on failure.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._auth, this._firestore, this._storage) {
    _authSub = _auth.authChanges.listen(_onUserChanged);
  }

  final AuthService _auth;
  final FirestoreService _firestore;
  final StorageService _storage;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<UserProfile?>? _profileSub;

  AuthStatus status = AuthStatus.unknown;
  User? user;
  UserProfile? profile;
  bool busy = false;

  String? get uid => user?.uid;
  String get displayName =>
      profile?.displayName ?? user?.displayName ?? 'Movie fan';
  String get email => profile?.email ?? user?.email ?? '';
  String? get photoUrl => profile?.photoUrl ?? user?.photoURL;

  void _onUserChanged(User? u) {
    user = u;
    _profileSub?.cancel();
    profile = null;
    if (u == null) {
      status = AuthStatus.unauthenticated;
    } else {
      status = AuthStatus.authenticated;
      _profileSub = _firestore.profileStream(u.uid).listen(
        (p) {
          profile = p;
          notifyListeners();
        },
        onError: (_) {},
      );
    }
    notifyListeners();
  }

  void _setBusy(bool value) {
    busy = value;
    notifyListeners();
  }

  Future<String?> signIn(String email, String password) async {
    _setBusy(true);
    try {
      await _auth.signIn(email, password);
      return null;
    } on FirebaseAuthException catch (e) {
      return AuthService.messageFor(e);
    } catch (_) {
      return 'Something went wrong. Please try again.';
    } finally {
      _setBusy(false);
    }
  }

  Future<String?> register(String name, String email, String password) async {
    _setBusy(true);
    try {
      final created = await _auth.register(name, email, password);
      await _firestore.saveProfile(
        UserProfile(
          uid: created.uid,
          displayName: name.trim(),
          email: email.trim(),
        ),
      );
      return null;
    } on FirebaseAuthException catch (e) {
      return AuthService.messageFor(e);
    } catch (_) {
      return 'Your account was created, but saving your profile failed. '
          'It will be retried next time.';
    } finally {
      _setBusy(false);
    }
  }

  Future<String?> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordReset(email);
      return null;
    } on FirebaseAuthException catch (e) {
      return AuthService.messageFor(e);
    } catch (_) {
      return 'Could not send the reset email. Please try again.';
    }
  }

  Future<String?> uploadAvatar(File file) async {
    final id = uid;
    if (id == null) return 'You are signed out.';
    _setBusy(true);
    try {
      final url = await _storage.uploadAvatar(id, file);
      await _firestore.updatePhotoUrl(id, url);
      await _auth.updatePhotoUrl(url);
      return null;
    } on FirebaseException catch (e) {
      if (e.code == 'unauthorized') {
        return 'Upload was not allowed. Make sure the image is under 5 MB.';
      }
      if (e.code == 'network-request-failed' || e.code == 'retry-limit-exceeded') {
        return "You're offline. Check your connection and try again.";
      }
      return 'Could not upload your photo. Please try again.';
    } catch (_) {
      return 'Could not upload your photo. Please try again.';
    } finally {
      _setBusy(false);
    }
  }

  Future<void> signOut() => _auth.signOut();

  @override
  void dispose() {
    _authSub?.cancel();
    _profileSub?.cancel();
    super.dispose();
  }
}
