import 'package:flutter/material.dart';
import '../../core/theme/design_tokens.dart';
import '../../models/client_model.dart';
import '../../repositories/client_repository.dart';
import '../../widgets/clients/client_form_fields.dart';
import '../../widgets/common/app_widgets.dart';

class EditClientScreen extends StatefulWidget {
  const EditClientScreen({
    super.key,
    required this.client,
    this.repository,
  });

  final ClientModel client;
  final ClientRepository? repository;

  @override
  State<EditClientScreen> createState() => _EditClientScreenState();
}

class _EditClientScreenState extends State<EditClientScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _clientNameCtrl;
  late final TextEditingController _companyNameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _hourlyRateCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _countryCtrl;
  late final TextEditingController _notesCtrl;

  late final ClientRepository _repo;
  late ClientCategory _category;
  late String _currency;
  late bool _isActive;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? ClientRepository();
    final c = widget.client;
    _clientNameCtrl = TextEditingController(text: c.clientName);
    _companyNameCtrl = TextEditingController(text: c.companyName);
    _emailCtrl = TextEditingController(text: c.email);
    _phoneCtrl = TextEditingController(text: c.phone);
    _hourlyRateCtrl = TextEditingController(
      text: c.hourlyRate > 0 ? c.hourlyRate.toStringAsFixed(2) : '',
    );
    _addressCtrl = TextEditingController(text: c.address);
    _countryCtrl = TextEditingController(text: c.country);
    _notesCtrl = TextEditingController(text: c.notes);
    _category = c.category;
    _currency = c.currency;
    _isActive = c.isActive;
  }

  @override
  void dispose() {
    _clientNameCtrl.dispose();
    _companyNameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _hourlyRateCtrl.dispose();
    _addressCtrl.dispose();
    _countryCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final rate = double.parse(
        _hourlyRateCtrl.text.trim().replaceAll(',', ''),
      );
      final updated = widget.client.copyWith(
        clientName: _clientNameCtrl.text.trim(),
        companyName: _companyNameCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        hourlyRate: rate,
        category: _category,
        isActive: _isActive,
        address: _addressCtrl.text.trim(),
        country: _countryCtrl.text.trim(),
        currency: _currency,
        notes: _notesCtrl.text.trim(),
      );

      await _repo.updateClient(updated);
      if (mounted) {
        showFeedback(context, 'Client "${updated.clientName}" updated.');
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        showFeedback(context, e.toString(), isError: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Client')),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppSpacing.maxFormWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClientFormFields(
                    clientNameCtrl: _clientNameCtrl,
                    companyNameCtrl: _companyNameCtrl,
                    emailCtrl: _emailCtrl,
                    phoneCtrl: _phoneCtrl,
                    hourlyRateCtrl: _hourlyRateCtrl,
                    addressCtrl: _addressCtrl,
                    countryCtrl: _countryCtrl,
                    notesCtrl: _notesCtrl,
                    category: _category,
                    currency: _currency,
                    isActive: _isActive,
                    enabled: !_saving,
                    onCategoryChanged: (v) {
                      if (v != null) setState(() => _category = v);
                    },
                    onCurrencyChanged: (v) => setState(() => _currency = v),
                    onActiveChanged: (v) => setState(() => _isActive = v),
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
                        label: 'Save Client',
                        icon: Icons.check_rounded,
                        loading: _saving,
                        onPressed: _submit,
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
