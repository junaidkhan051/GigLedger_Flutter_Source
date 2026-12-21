import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/design_tokens.dart';
import '../../models/client_model.dart';
import '../../providers/auth_provider.dart';
import '../../repositories/client_repository.dart';
import '../../widgets/clients/client_form_fields.dart';
import '../../widgets/common/app_widgets.dart';

class AddClientScreen extends StatefulWidget {
  const AddClientScreen({super.key, this.repository});

  final ClientRepository? repository;

  @override
  State<AddClientScreen> createState() => _AddClientScreenState();
}

class _AddClientScreenState extends State<AddClientScreen> {
  final _formKey = GlobalKey<FormState>();
  final _clientNameCtrl = TextEditingController();
  final _companyNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _hourlyRateCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _countryCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  late final ClientRepository _repo;
  ClientCategory? _category;
  String _currency = AppConstants.defaultCurrency;
  bool _isActive = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? ClientRepository();
    final defaultCurr =
        context.read<AppAuthProvider>().profile?.defaultCurrency;
    if (defaultCurr != null &&
        AppConstants.supportedCurrencies.contains(defaultCurr)) {
      _currency = defaultCurr;
    }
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
    if (_category == null) {
      showFeedback(context, 'Please select a client category.', isError: true);
      return;
    }

    setState(() => _saving = true);
    try {
      final rate = double.parse(
        _hourlyRateCtrl.text.trim().replaceAll(',', ''),
      );
      final client = ClientModel(
        id: '',
        clientName: _clientNameCtrl.text.trim(),
        companyName: _companyNameCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        hourlyRate: rate,
        category: _category!,
        isActive: _isActive,
        address: _addressCtrl.text.trim(),
        country: _countryCtrl.text.trim(),
        currency: _currency,
        notes: _notesCtrl.text.trim(),
      );

      await _repo.createClient(client);
      if (mounted) {
        showFeedback(context, 'Client "${client.clientName}" created.');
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
      appBar: AppBar(title: const Text('Add Client')),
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
                    onCategoryChanged: (v) => setState(() => _category = v),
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
