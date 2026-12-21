import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

class AppAuthProvider extends ChangeNotifier {
  AppAuthProvider({
    AuthService? authService,
    FirestoreService? firestoreService,
  })  : _auth = authService ?? AuthService(),
        _fs = firestoreService ?? FirestoreService() {
    _init();
  }

  final AuthService _auth;
  final FirestoreService _fs;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<UserModel?>? _profileSub;

  User? _user;
  UserModel? _profile;
  bool _initializing = true;
  ThemeMode _themeMode = ThemeMode.light;

  User? get user => _user;
  UserModel? get profile => _profile;
  bool get initializing => _initializing;
  bool get isAuthenticated => _user != null;
  bool get isEmailVerified => _user?.emailVerified ?? false;
  ThemeMode get themeMode => _themeMode;

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedTheme = prefs.getString('themePreference');
    if (savedTheme != null) {
      _themeMode = _parseThemeMode(savedTheme);
      notifyListeners();
    }

    _authSub = _auth.userChanges.listen((user) {
      _user = user;
      _initializing = false;
      _profileSub?.cancel();
      if (user != null) {
        _profileSub = _fs.watchProfile().listen((profile) {
          _profile = profile;
          if (profile != null) {
            _applyThemePreference(profile.themePreference, saveLocal: true);
          }
          notifyListeners();
        });
      } else {
        _profile = null;
      }
      notifyListeners();
    });
  }

  ThemeMode _parseThemeMode(String pref) {
    return switch (pref) {
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => ThemeMode.light,
    };
  }

  Future<void> _applyThemePreference(String pref, {bool saveLocal = false}) async {
    final mode = _parseThemeMode(pref);
    if (_themeMode != mode) {
      _themeMode = mode;
      notifyListeners();
    }
    if (saveLocal) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('themePreference', pref);
    }
  }

  Future<void> setThemePreference(String pref) async {
    await _applyThemePreference(pref, saveLocal: true);
    if (_user != null) {
      await _fs.updateProfile({'themePreference': pref});
    }
  }

  Future<void> signIn(String email, String password) =>
      _auth.signIn(email, password);

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
    String businessName = '',
    String phone = '',
    String address = '',
    String country = '',
    String defaultCurrency = 'USD',
  }) =>
      _auth.register(
        fullName: fullName,
        email: email,
        password: password,
        businessName: businessName,
        phone: phone,
        address: address,
        country: country,
        defaultCurrency: defaultCurrency,
      );

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordReset(email);

  Future<void> sendEmailVerification() => _auth.sendEmailVerification();

  Future<bool> checkEmailVerified() async {
    final verified = await _auth.reloadAndCheckEmailVerified();
    _user = _auth.currentUser;
    notifyListeners();
    return verified;
  }

  Future<void> updateProfile(Map<String, dynamic> values) =>
      _fs.updateProfile(values);

  Future<void> signOut() => _auth.signOut();

  @override
  void dispose() {
    _authSub?.cancel();
    _profileSub?.cancel();
    super.dispose();
  }
}

