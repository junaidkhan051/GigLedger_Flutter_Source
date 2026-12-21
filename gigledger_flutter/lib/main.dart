import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'core/config/app_config.dart';
import 'firebase_options.dart';
import 'gigledger_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var firebaseReady = false;

  if (kFirebaseConfigured) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      firebaseReady = true;
    } catch (error) {
      debugPrint('Firebase initialization failed: $error');
    }
  }

  runApp(GigLedgerApp(firebaseReady: firebaseReady));
}
