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
    final verifiedUid = auth.isEmailVerified ? uid : null;

    // Domain data is only loaded for a verified account. Passing null also
    // clears any data left in memory after sign-out or an account switch.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      context.read<ClientProvider>().syncUser(verifiedUid);
      context.read<ProjectProvider>().syncUser(verifiedUid);
      context.read<TimeProvider>().syncUser(verifiedUid);
      context.read<InvoiceProvider>().syncUser(verifiedUid);
      context.read<PaymentProvider>().syncUser(verifiedUid);
    });

    if (uid == null) {
      return const AuthScreen();
    }

    if (!auth.isEmailVerified) {
      return const EmailVerificationScreen();
    }

    return const MainShell();
  }
}

class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({super.key});

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  bool _busy = false;
  String? _message;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) {
        setState(() => _message = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    final email = auth.user?.email ?? 'your email address';

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  Icons.mark_email_unread_outlined,
                  size: 56,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 20),
                Text(
                  'Verify your email',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Text(
                  'We sent a verification link to $email. '
                  'Open the link, then return here and check again.',
                  textAlign: TextAlign.center,
                ),
                if (_message != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _message!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _busy
                      ? null
                      : () => _run(() async {
                            final verified =
                                await auth.checkEmailVerified();
                            if (!verified && mounted) {
                              setState(
                                () => _message =
                                    'Email is not verified yet. Open the link in your inbox first.',
                              );
                            }
                          }),
                  child: Text(_busy ? 'Checking...' : 'I have verified my email'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () => _run(() async {
                            await auth.sendEmailVerification();
                            if (mounted) {
                              setState(
                                () => _message =
                                    'A new verification email has been sent.',
                              );
                            }
                          }),
                  child: const Text('Resend verification email'),
                ),
                TextButton(
                  onPressed: _busy ? null : () => _run(auth.signOut),
                  child: const Text('Sign out'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
