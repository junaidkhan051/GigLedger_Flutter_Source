import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/design_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/app_widgets.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _businessName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String _currency = AppConstants.defaultCurrency;

  bool _isRegister = false;
  bool _busy = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _fullName.dispose();
    _businessName.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String _friendlyError(Object error) {
    if (error is FirebaseAuthException) {
      return switch (error.code) {
        'user-not-found' => 'No account found for that email address.',
        'wrong-password' || 'invalid-credential' => 'Incorrect email or password.',
        'email-already-in-use' => 'An account with this email already exists.',
        'weak-password' => 'Please choose a stronger password (at least 6 characters).',
        'invalid-email' => 'Please enter a valid email address.',
        'too-many-requests' => 'Too many attempts. Please try again in a few minutes.',
        'network-request-failed' => 'Network error. Check your internet connection.',
        _ => error.message ?? 'Authentication failed. Please try again.',
      };
    }
    return error.toString().replaceFirst('Exception: ', '');
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final auth = context.read<AppAuthProvider>();
      if (_isRegister) {
        await auth.register(
          fullName: _fullName.text,
          email: _email.text,
          password: _password.text,
          businessName: _businessName.text,
          defaultCurrency: _currency,
        );
        if (mounted) {
          showFeedback(context, 'Account created! Verification email sent.');
        }
      } else {
        await auth.signIn(_email.text, _password.text);
      }
    } catch (e) {
      if (mounted) showFeedback(context, _friendlyError(e), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgotPassword() async {
    final emailCtrl = TextEditingController(text: _email.text.trim());
    final sent = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Enter your account email to receive a password reset link.'),
            const SizedBox(height: 12),
            CustomTextField(
              controller: emailCtrl,
              label: 'Email address',
              prefixIcon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (!isValidEmail(emailCtrl.text)) {
                showFeedback(dialogContext, 'Enter a valid email address.', isError: true);
                return;
              }
              try {
                await context.read<AppAuthProvider>().sendPasswordReset(emailCtrl.text);
                if (dialogContext.mounted) Navigator.pop(dialogContext, true);
              } catch (e) {
                if (dialogContext.mounted) {
                  showFeedback(dialogContext, _friendlyError(e), isError: true);
                }
              }
            },
            child: const Text('Send link'),
          ),
        ],
      ),
    );
    emailCtrl.dispose();
    if (sent == true && mounted) {
      showFeedback(context, 'Password reset email sent.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: AppColors.primaryNavy,
                                borderRadius: BorderRadius.circular(AppRadii.md),
                              ),
                              child: const Icon(
                                Icons.receipt_long_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text('GigLedger', style: theme.textTheme.titleLarge),
                          ],
                        ),
                        const SizedBox(height: 22),
                        Text(
                          _isRegister ? 'Create your workspace' : 'Sign in to your account',
                          style: theme.textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _isRegister
                              ? 'Manage clients, projects, time & invoices.'
                              : 'Welcome back. Enter your credentials to continue.',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 22),
                        if (_isRegister) ...[
                          CustomTextField(
                            controller: _fullName,
                            label: 'Full Name *',
                            hint: 'Jane Doe',
                            prefixIcon: Icons.person_outline,
                            textInputAction: TextInputAction.next,
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Enter your full name.'
                                : null,
                          ),
                          const SizedBox(height: 14),
                          CustomTextField(
                            controller: _businessName,
                            label: 'Business Name (optional)',
                            hint: 'Doe Creative Studio',
                            prefixIcon: Icons.storefront_outlined,
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: 14),
                          CustomDropdown<String>(
                            label: 'Default Currency',
                            value: _currency,
                            prefixIcon: Icons.payments_outlined,
                            items: AppConstants.supportedCurrencies
                                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setState(() => _currency = v);
                            },
                          ),
                          const SizedBox(height: 14),
                        ],
                        CustomTextField(
                          controller: _email,
                          label: 'Email Address *',
                          hint: 'you@company.com',
                          prefixIcon: Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          validator: (v) => (v == null || !isValidEmail(v))
                              ? 'Enter a valid email.'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        CustomTextField(
                          controller: _password,
                          label: 'Password *',
                          hint: 'Minimum 6 characters',
                          prefixIcon: Icons.lock_outline,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _busy ? null : _submit(),
                          suffixIcon: IconButton(
                            tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                            onPressed: () =>
                                setState(() => _obscurePassword = !_obscurePassword),
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 19,
                            ),
                          ),
                          validator: (v) => (v == null || v.length < 6)
                              ? 'Use at least 6 characters.'
                              : null,
                        ),
                        if (!_isRegister)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _busy ? null : _forgotPassword,
                              child: const Text('Forgot password?'),
                            ),
                          )
                        else
                          const SizedBox(height: 18),
                        PrimaryButton(
                          label: _isRegister ? 'Create account' : 'Sign in',
                          loading: _busy,
                          expand: true,
                          onPressed: _submit,
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => setState(() => _isRegister = !_isRegister),
                          child: Text(
                            _isRegister
                                ? 'Already have an account? Sign in'
                                : 'New to GigLedger? Create account',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
