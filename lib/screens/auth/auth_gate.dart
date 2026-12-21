import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/client_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/payment_provider.dart';
import '../../providers/project_provider.dart';
import '../../providers/time_provider.dart';
import '../main_shell.dart';
import 'auth_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();

    if (auth.initializing) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final uid = auth.user?.uid;
    // Sync all domain providers with current authenticated user.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      context.read<ClientProvider>().syncUser(uid);
      context.read<ProjectProvider>().syncUser(uid);
      context.read<TimeProvider>().syncUser(uid);
      context.read<InvoiceProvider>().syncUser(uid);
      context.read<PaymentProvider>().syncUser(uid);
    });

    if (uid == null) {
      return const AuthScreen();
    }

    return const MainShell();
  }
}

