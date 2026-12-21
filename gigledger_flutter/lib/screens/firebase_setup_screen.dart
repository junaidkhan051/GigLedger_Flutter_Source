import 'package:flutter/material.dart';
import '../core/config/app_config.dart';
import '../core/theme/app_theme.dart';

class FirebaseSetupScreen extends StatelessWidget {
  const FirebaseSetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppTheme.navy,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(Icons.receipt_long_rounded, color: Colors.white, size: 32),
                ),
                const SizedBox(height: 24),
                const Text('Connect Firebase', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                const Text(
                  'GigLedger source code is ready. Connect your own Firebase project to enable accounts and cloud data.',
                  style: TextStyle(fontSize: 15, height: 1.5, color: Colors.black54),
                ),
                const SizedBox(height: 22),
                const _Step(text: 'Create a Firebase project in Firebase Console.'),
                const _Step(text: 'Run: dart pub global activate flutterfire_cli'),
                const _Step(text: 'Run: flutterfire configure from this project folder.'),
                const _Step(text: 'Set kFirebaseConfigured = true in app_config.dart.'),
                const SizedBox(height: 18),
                const Text('Then run `flutter pub get` and `flutter run`.', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text('App: $kAppName', style: const TextStyle(color: Colors.black45)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.check_circle, color: AppTheme.teal, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: const TextStyle(height: 1.4))),
          ],
        ),
      );
}
