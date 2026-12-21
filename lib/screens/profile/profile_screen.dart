import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/design_tokens.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/app_widgets.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _fullName;
  late final TextEditingController _businessName;
  late final TextEditingController _phone;
  late final TextEditingController _address;
  late final TextEditingController _country;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = context.read<AppAuthProvider>().profile;
    _fullName = TextEditingController(text: profile?.fullName ?? '');
    _businessName = TextEditingController(text: profile?.businessName ?? '');
    _phone = TextEditingController(text: profile?.phone ?? '');
    _address = TextEditingController(text: profile?.address ?? '');
    _country = TextEditingController(text: profile?.country ?? '');
  }

  @override
  void dispose() {
    _fullName.dispose();
    _businessName.dispose();
    _phone.dispose();
    _address.dispose();
    _country.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await context.read<AppAuthProvider>().updateProfile({
        'fullName': _fullName.text.trim(),
        'businessName': _businessName.text.trim(),
        'phone': _phone.text.trim(),
        'address': _address.text.trim(),
        'country': _country.text.trim(),
      });
      if (mounted) {
        showFeedback(context, 'Profile updated.');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) showFeedback(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    final verified = auth.isEmailVerified;

    return Scaffold(
      appBar: AppBar(title: const Text('Account & Business Profile')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppSpacing.maxFormWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: (verified ? AppColors.success : AppColors.warning)
                            .withValues(alpha: 0.12),
                        child: Icon(
                          verified
                              ? Icons.verified_user_outlined
                              : Icons.mark_email_unread_outlined,
                          color: verified ? AppColors.success : AppColors.warning,
                        ),
                      ),
                      title: Text(auth.user?.email ?? ''),
                      subtitle: Text(
                        verified ? 'Email verified' : 'Email not verified',
                      ),
                      trailing: verified
                          ? const StatusBadge(label: 'Active')
                          : TextButton(
                              onPressed: () async {
                                try {
                                  await auth.sendEmailVerification();
                                  if (context.mounted) {
                                    showFeedback(context, 'Verification email sent.');
                                  }
                                } catch (e) {
                                  if (context.mounted) {
                                    showFeedback(context, e.toString(), isError: true);
                                  }
                                }
                              },
                              child: const Text('Resend'),
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Personal & Business Details',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 16),
                          CustomTextField(
                            controller: _fullName,
                            label: 'Full Name *',
                            prefixIcon: Icons.person_outline,
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Full name is required.'
                                : null,
                          ),
                          const SizedBox(height: 14),
                          CustomTextField(
                            controller: _businessName,
                            label: 'Business / Studio Name',
                            prefixIcon: Icons.storefront_outlined,
                          ),
                          const SizedBox(height: 14),
                          CustomTextField(
                            controller: _phone,
                            label: 'Phone Number',
                            keyboardType: TextInputType.phone,
                            prefixIcon: Icons.phone_outlined,
                          ),
                          const SizedBox(height: 14),
                          CustomTextField(
                            controller: _address,
                            label: 'Business Address',
                            maxLines: 2,
                            prefixIcon: Icons.location_on_outlined,
                          ),
                          const SizedBox(height: 14),
                          CustomTextField(
                            controller: _country,
                            label: 'Country',
                            prefixIcon: Icons.public_outlined,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      SecondaryButton(
                        label: 'Cancel',
                        onPressed: _saving ? null : () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 12),
                      PrimaryButton(
                        label: 'Save Changes',
                        icon: Icons.check_rounded,
                        loading: _saving,
                        onPressed: _save,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
