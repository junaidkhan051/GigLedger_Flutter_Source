import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../core/constants/app_constants.dart';
import '../models/user_model.dart';

class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  Stream<User?> get userChanges => _auth.userChanges();
  User? get currentUser => _auth.currentUser;

  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<UserCredential> register({
    required String fullName,
    required String email,
    required String password,
    String businessName = '',
    String phone = '',
    String address = '',
    String country = '',
    String defaultCurrency = AppConstants.defaultCurrency,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw StateError('Account could not be created.');
    }

    final trimmedName = fullName.trim();
    final profile = UserModel(
      uid: user.uid,
      fullName: trimmedName,
      email: email.trim(),
      businessName: businessName.trim(),
      phone: phone.trim(),
      address: address.trim(),
      country: country.trim(),
      defaultCurrency: defaultCurrency,
    );

    try {
      await user.updateDisplayName(trimmedName);
      await _firestore.collection('users').doc(user.uid).set(profile.toMap());
    } catch (error) {
      // Registration spans Auth and Firestore, so roll the Auth account back
      // if the profile cannot be created. Otherwise the email is left in a
      // half-registered state and cannot be used to register again.
      try {
        await user.delete();
      } catch (_) {
        await _auth.signOut();
        throw StateError(
          'Account setup could not be completed. Sign in to finish creating '
          'your profile, or contact support if the problem continues. '
          'Original error: $error',
        );
      }
      rethrow;
    }

    try {
      await user.sendEmailVerification();
    } catch (_) {
      // Verification email delivery may fail in restricted environments;
      // user can resend from the verification screen.
    }
    return credential;
  }

  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user != null && !user.emailVerified) {
      await user.sendEmailVerification();
    }
  }

  Future<bool> reloadAndCheckEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> signOut() => _auth.signOut();
}

