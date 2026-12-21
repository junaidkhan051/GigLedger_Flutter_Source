import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/design_tokens.dart';
import '../../models/client_model.dart';
import '../../services/client_service.dart';
import '../common/app_inputs.dart';

class ClientFormFields extends StatelessWidget {
  const ClientFormFields({
    super.key,
    required this.clientNameCtrl,
    required this.companyNameCtrl,
    required this.emailCtrl,
    required this.phoneCtrl,
    required this.hourlyRateCtrl,
    required this.addressCtrl,
    required this.countryCtrl,
    required this.notesCtrl,
    required this.category,
    required this.currency,
    required this.isActive,
    required this.onCategoryChanged,
    required this.onCurrencyChanged,
    required this.onActiveChanged,
    this.enabled = true,
  });

  final TextEditingController clientNameCtrl;
  final TextEditingController companyNameCtrl;
  final TextEditingController emailCtrl;
  final TextEditingController phoneCtrl;
  final TextEditingController hourlyRateCtrl;
  final TextEditingController addressCtrl;
  final TextEditingController countryCtrl;
  final TextEditingController notesCtrl;
  final ClientCategory? category;
  final String currency;
  final bool isActive;
  final ValueChanged<ClientCategory?> onCategoryChanged;
  final ValueChanged<String> onCurrencyChanged;
  final ValueChanged<bool> onActiveChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final twoCol = constraints.maxWidth >= 560;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SectionCard(
              title: 'Basic Information',
              subtitle: 'Primary contact and company details.',
              children: [
                _responsiveRow(
                  twoCol: twoCol,
                  left: CustomTextField(
                    controller: clientNameCtrl,
                    label: 'Client Name *',
                    hint: 'e.g. Alice Johnson (2–50 chars)',
                    prefixIcon: Icons.person_outline,
                    textInputAction: TextInputAction.next,
                    enabled: enabled,
                    validator: ClientService.validateClientName,
                  ),
                  right: CustomTextField(
                    controller: companyNameCtrl,
                    label: 'Company Name *',
                    hint: 'e.g. Acme Digital LLC',
                    prefixIcon: Icons.business_outlined,
                    textInputAction: TextInputAction.next,
                    enabled: enabled,
                    validator: ClientService.validateCompanyName,
                  ),
                ),
                const SizedBox(height: 14),
                _responsiveRow(
                  twoCol: twoCol,
                  left: CustomTextField(
                    controller: emailCtrl,
                    label: 'Email Address *',
                    hint: 'name@company.com',
                    prefixIcon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    enabled: enabled,
                    validator: ClientService.validateEmail,
                  ),
                  right: CustomTextField(
                    controller: phoneCtrl,
                    label: 'Phone Number *',
                    hint: '+1 555 123 4567',
                    prefixIcon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    enabled: enabled,
                    validator: ClientService.validatePhone,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SectionCard(
              title: 'Billing Information',
              subtitle: 'Default rate, currency, and client classification.',
              children: [
                _responsiveRow(
                  twoCol: twoCol,
                  left: CustomTextField(
                    controller: hourlyRateCtrl,
                    label: 'Hourly Rate ($currency) *',
                    hint: 'e.g. 85.00',
                    prefixIcon: Icons.attach_money_rounded,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textInputAction: TextInputAction.next,
                    enabled: enabled,
                    validator: ClientService.validateHourlyRate,
                  ),
                  right: CustomDropdown<String>(
                    label: 'Currency *',
                    value: AppConstants.supportedCurrencies.contains(currency)
                        ? currency
                        : AppConstants.defaultCurrency,
                    prefixIcon: Icons.payments_outlined,
                    enabled: enabled,
                    items: AppConstants.supportedCurrencies
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) onCurrencyChanged(v);
                    },
                  ),
                ),
                const SizedBox(height: 14),
                CustomDropdown<ClientCategory>(
                  label: 'Category *',
                  hint: 'Select client category',
                  value: category,
                  prefixIcon: Icons.category_outlined,
                  enabled: enabled,
                  items: ClientCategory.values
                      .map((cat) => DropdownMenuItem(value: cat, child: Text(cat.label)))
                      .toList(),
                  onChanged: onCategoryChanged,
                  validator: ClientService.validateCategory,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SectionCard(
              title: 'Additional Information',
              subtitle: 'Status, billing address, and internal notes.',
              children: [
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),
                  child: SwitchListTile(
                    title: Text(
                      'Active Client',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    subtitle: Text(
                      isActive
                          ? 'Available for new projects and invoicing'
                          : 'Archived / inactive client',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    value: isActive,
                    onChanged: enabled ? onActiveChanged : null,
                  ),
                ),
                const SizedBox(height: 14),
                _responsiveRow(
                  twoCol: twoCol,
                  left: CustomTextField(
                    controller: addressCtrl,
                    label: 'Billing Address',
                    hint: 'Street, City, Postal Code',
                    prefixIcon: Icons.location_on_outlined,
                    enabled: enabled,
                  ),
                  right: CustomTextField(
                    controller: countryCtrl,
                    label: 'Country',
                    hint: 'e.g. United States',
                    prefixIcon: Icons.public_outlined,
                    enabled: enabled,
                  ),
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: notesCtrl,
                  label: 'Notes',
                  hint: 'Payment preferences, timezone, or internal remarks...',
                  prefixIcon: Icons.notes_outlined,
                  maxLines: 3,
                  enabled: enabled,
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _responsiveRow({
    required bool twoCol,
    required Widget left,
    required Widget right,
  }) {
    if (!twoCol) {
      return Column(
        children: [
          left,
          const SizedBox(height: 14),
          right,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: left),
        const SizedBox(width: 14),
        Expanded(child: right),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 2),
            Text(subtitle, style: theme.textTheme.bodySmall),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }
}
