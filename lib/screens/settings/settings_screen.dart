import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/design_tokens.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/app_widgets.dart';
import '../profile/profile_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late String _currency;
  late String _dateFormat;
  late String _themePref;
  late int _paymentTerms;
  late final TextEditingController _invoicePrefix;
  late final TextEditingController _paymentInstructions;
  bool _saving = false;
  int _sectionIndex = 0;

  @override
  void initState() {
    super.initState();
    final profile = context.read<AppAuthProvider>().profile;
    _currency = profile?.defaultCurrency ?? AppConstants.defaultCurrency;
    _dateFormat = profile?.dateFormat ?? AppConstants.defaultDateFormat;
    _themePref = profile?.themePreference ?? 'light';
    _paymentTerms =
        profile?.defaultPaymentTermsDays ?? AppConstants.defaultPaymentTermsDays;
    _invoicePrefix = TextEditingController(
      text: profile?.invoicePrefix ?? AppConstants.defaultInvoicePrefix,
    );
    _paymentInstructions = TextEditingController(
      text: profile?.defaultPaymentInstructions ?? '',
    );
  }

  @override
  void dispose() {
    _invoicePrefix.dispose();
    _paymentInstructions.dispose();
    super.dispose();
  }

  Future<void> _savePreferences() async {
    setState(() => _saving = true);
    try {
      final auth = context.read<AppAuthProvider>();
      await auth.setThemePreference(_themePref);
      await auth.updateProfile({
        'defaultCurrency': _currency,
        'dateFormat': _dateFormat,
        'invoicePrefix': _invoicePrefix.text.trim().isEmpty
            ? 'INV'
            : _invoicePrefix.text.trim().toUpperCase(),
        'defaultPaymentTermsDays': _paymentTerms,
        'defaultPaymentInstructions': _paymentInstructions.text.trim(),
      });
      if (mounted) showFeedback(context, 'Settings saved.');
    } catch (e) {
      if (mounted) showFeedback(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _logout(AppAuthProvider auth) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Sign out?',
      message: 'You can sign back in at any time.',
      confirmLabel: 'Sign out',
      destructive: true,
    );
    if (ok && mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      await auth.signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AppAuthProvider>();
    final profile = auth.profile;

    final accountCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Personal & Business Profile', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Used on your invoices, PDF exports, and workspace header.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: AppColors.accentTeal.withValues(alpha: 0.12),
                foregroundColor: AppColors.accentTeal,
                child: const Icon(Icons.person_outline),
              ),
              title: Text(
                profile?.displayBusinessOrName.isNotEmpty == true
                    ? profile!.displayBusinessOrName
                    : (auth.user?.email ?? 'Account'),
                style: theme.textTheme.titleSmall,
              ),
              subtitle: Text(auth.user?.email ?? '', style: theme.textTheme.bodySmall),
              trailing: SecondaryButton(
                label: 'Edit Profile',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    final currencyCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Currency & Appearance', style: theme.textTheme.titleMedium),
            const SizedBox(height: 16),
            CustomDropdown<String>(
              label: 'Default Currency',
              value: AppConstants.supportedCurrencies.contains(_currency)
                  ? _currency
                  : AppConstants.defaultCurrency,
              prefixIcon: Icons.payments_outlined,
              items: AppConstants.supportedCurrencies
                  .map(
                    (c) => DropdownMenuItem(
                      value: c,
                      child: Text('$c — ${AppConstants.currencyNames[c] ?? c}'),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _currency = v);
              },
            ),
            const SizedBox(height: 14),
            CustomDropdown<String>(
              label: 'Date Format',
              value: AppConstants.dateFormats.contains(_dateFormat)
                  ? _dateFormat
                  : AppConstants.defaultDateFormat,
              prefixIcon: Icons.calendar_today_outlined,
              items: AppConstants.dateFormats
                  .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _dateFormat = v);
              },
            ),
            const SizedBox(height: 14),
            CustomDropdown<String>(
              label: 'Theme Appearance',
              value: _themePref,
              prefixIcon: Icons.palette_outlined,
              items: const [
                DropdownMenuItem(value: 'light', child: Text('Light')),
                DropdownMenuItem(value: 'dark', child: Text('Dark')),
                DropdownMenuItem(value: 'system', child: Text('System default')),
              ],
              onChanged: (v) {
                if (v != null) {
                  setState(() => _themePref = v);
                  auth.setThemePreference(v);
                }
              },
            ),
          ],
        ),
      ),
    );

    final invoiceCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Invoice Preferences', style: theme.textTheme.titleMedium),
            const SizedBox(height: 16),
            CustomTextField(
              controller: _invoicePrefix,
              label: 'Invoice Number Prefix',
              hint: 'INV',
              prefixIcon: Icons.tag_outlined,
              textCapitalization: TextCapitalization.characters,
            ),
            const SizedBox(height: 14),
            CustomDropdown<int>(
              label: 'Default Payment Terms',
              value: AppConstants.paymentTermsOptions.contains(_paymentTerms)
                  ? _paymentTerms
                  : 14,
              prefixIcon: Icons.schedule_outlined,
              items: AppConstants.paymentTermsOptions
                  .map((days) => DropdownMenuItem(value: days, child: Text('Net $days days')))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _paymentTerms = v);
              },
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: _paymentInstructions,
              label: 'Default Payment Instructions',
              hint: 'Bank account, IBAN, PayPal, or payment link...',
              prefixIcon: Icons.account_balance_outlined,
              maxLines: 3,
            ),
          ],
        ),
      ),
    );

    final securityCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Security & Session', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.lock_reset_outlined),
              title: const Text('Reset Password'),
              subtitle: const Text('Send a password reset link to your email'),
              trailing: SecondaryButton(
                label: 'Send Link',
                onPressed: () async {
                  final email = auth.user?.email;
                  if (email != null) {
                    await auth.sendPasswordReset(email);
                    if (context.mounted) {
                      showFeedback(context, 'Password reset email sent to $email.');
                    }
                  }
                },
              ),
            ),
            const Divider(height: 24),
            SecondaryButton(
              label: 'Sign out',
              icon: Icons.logout_rounded,
              destructive: true,
              expand: true,
              onPressed: () => _logout(auth),
            ),
          ],
        ),
      ),
    );

    final saveButton = PrimaryButton(
      label: 'Save Settings',
      icon: Icons.check_rounded,
      loading: _saving,
      onPressed: _savePreferences,
    );

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 780;
          if (!wide) {
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text('Settings', style: theme.textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(
                  'Configure your workspace, invoicing defaults, and appearance.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 18),
                accountCard,
                const SizedBox(height: 14),
                currencyCard,
                const SizedBox(height: 14),
                invoiceCard,
                const SizedBox(height: 16),
                saveButton,
                const SizedBox(height: 16),
                securityCard,
              ],
            );
          }

          final sections = [
            ('Profile & Business', Icons.person_outline, accountCard),
            ('Currency & Theme', Icons.palette_outlined, currencyCard),
            ('Invoice Defaults', Icons.receipt_long_outlined, invoiceCard),
            ('Security & Session', Icons.shield_outlined, securityCard),
          ];

          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Settings', style: theme.textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(
                  'Configure your workspace, invoicing defaults, and appearance.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 220,
                        child: Card(
                          child: ListView.separated(
                            shrinkWrap: true,
                            padding: const EdgeInsets.all(8),
                            itemCount: sections.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 4),
                            itemBuilder: (context, idx) {
                              final selected = _sectionIndex == idx;
                              return ListTile(
                                dense: true,
                                selected: selected,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(AppRadii.md),
                                ),
                                selectedTileColor:
                                    AppColors.accentTeal.withValues(alpha: 0.1),
                                leading: Icon(
                                  sections[idx].$2,
                                  size: 18,
                                  color: selected ? AppColors.accentTeal : null,
                                ),
                                title: Text(
                                  sections[idx].$1,
                                  style: TextStyle(
                                    fontWeight:
                                        selected ? FontWeight.w600 : FontWeight.w500,
                                  ),
                                ),
                                onTap: () => setState(() => _sectionIndex = idx),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: SingleChildScrollView(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: AppSpacing.maxFormWidth,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                sections[_sectionIndex].$3,
                                if (_sectionIndex == 1 || _sectionIndex == 2) ...[
                                  const SizedBox(height: 16),
                                  saveButton,
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
