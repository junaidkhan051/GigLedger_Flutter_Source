import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/design_tokens.dart';
import '../../providers/auth_provider.dart';
import '../../providers/client_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../widgets/common/app_widgets.dart';
import 'invoice_detail_screen.dart';
import 'invoice_form_screen.dart';

class InvoicesScreen extends StatefulWidget {
  const InvoicesScreen({super.key});

  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _statusFilter = 'All';
  String _clientFilter = 'All';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final invProv = context.watch<InvoiceProvider>();
    final clients = context.watch<ClientProvider>().clients;
    final dateFmt =
        context.watch<AppAuthProvider>().profile?.dateFormat ?? AppConstants.defaultDateFormat;

    if (_clientFilter != 'All' && !clients.any((c) => c.id == _clientFilter)) {
      _clientFilter = 'All';
    }

    final all = invProv.invoices;
    final paidCount = all.where((i) => i.effectiveStatus == 'Paid').length;
    final pendingCount = all
        .where((i) =>
            i.effectiveStatus == 'Sent' || i.effectiveStatus == 'Partially Paid')
        .length;
    final overdueCount = all.where((i) => i.effectiveStatus == 'Overdue').length;

    final filtered = all.where((inv) {
      final q = _query.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          inv.number.toLowerCase().contains(q) ||
          inv.clientName.toLowerCase().contains(q);
      final matchesStatus =
          _statusFilter == 'All' || inv.effectiveStatus == _statusFilter;
      final matchesClient = _clientFilter == 'All' || inv.clientId == _clientFilter;
      return matchesQuery && matchesStatus && matchesClient;
    }).toList();

    return Scaffold(
      body: Builder(
        builder: (context) {
          if (invProv.loading && invProv.invoices.isEmpty) {
            return const LoadingWidget(message: 'Loading invoices...');
          }
          if (invProv.error != null) {
            return ErrorStateWidget(message: invProv.error!);
          }

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                runSpacing: 12,
                spacing: 12,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Invoices', style: theme.textTheme.headlineMedium),
                      const SizedBox(height: 2),
                      Text(
                        'Create professional invoices, track payments, and export PDFs.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                  PrimaryButton(
                    label: 'Create Invoice',
                    icon: Icons.note_add_outlined,
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const InvoiceFormScreen()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Top Summary Strip
              LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth >= 900 ? 4 : 2;
                  return GridView.count(
                    crossAxisCount: cols,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: constraints.maxWidth >= 900 ? 1.8 : 1.55,
                    children: [
                      DashboardStatCard(
                        label: 'Total Invoices',
                        value: '${all.length}',
                        icon: Icons.receipt_long_outlined,
                        tint: AppColors.primaryNavy,
                      ),
                      DashboardStatCard(
                        label: 'Paid',
                        value: '$paidCount',
                        icon: Icons.check_circle_outline,
                        tint: AppColors.success,
                      ),
                      DashboardStatCard(
                        label: 'Pending',
                        value: '$pendingCount',
                        icon: Icons.schedule_outlined,
                        tint: AppColors.info,
                      ),
                      DashboardStatCard(
                        label: 'Overdue',
                        value: '$overdueCount',
                        icon: Icons.warning_amber_rounded,
                        tint: AppColors.danger,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 18),

              // Search & Client Filter
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 680;
                  final search = AppSearchBar(
                    controller: _searchCtrl,
                    hint: 'Search by invoice # or client name...',
                    onChanged: (v) => setState(() => _query = v),
                  );
                  final clientDropdown = DropdownButtonFormField<String>(
                    initialValue: _clientFilter,
                    decoration: const InputDecoration(
                      labelText: 'Client',
                      prefixIcon: Icon(Icons.people_outline, size: 18),
                    ),
                    items: [
                      const DropdownMenuItem(value: 'All', child: Text('All clients')),
                      ...clients.map(
                        (c) => DropdownMenuItem(
                          value: c.id,
                          child: Text(c.clientName, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _clientFilter = v);
                    },
                  );
                  if (wide) {
                    return Row(
                      children: [
                        Expanded(flex: 3, child: search),
                        const SizedBox(width: 12),
                        Expanded(flex: 2, child: clientDropdown),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      search,
                      if (clients.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        clientDropdown,
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: ['All', ...AppConstants.invoiceStatuses]
                      .map(
                        (s) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(s),
                            selected: _statusFilter == s,
                            onSelected: (_) => setState(() => _statusFilter = s),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 18),

              if (filtered.isEmpty)
                EmptyStateWidget(
                  icon: Icons.receipt_long_outlined,
                  title: invProv.invoices.isEmpty
                      ? 'No invoices yet'
                      : 'No matching invoices',
                  message: invProv.invoices.isEmpty
                      ? 'Create an invoice manually or from your unbilled time entries.'
                      : 'Try adjusting your search or status filter.',
                  actionLabel: invProv.invoices.isEmpty ? 'Create Invoice' : null,
                  onAction: invProv.invoices.isEmpty
                      ? () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const InvoiceFormScreen(),
                            ),
                          )
                      : null,
                )
              else
                ...filtered.map(
                  (inv) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InvoiceCard(
                      invoice: inv,
                      dateFormat: dateFmt,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => InvoiceDetailScreen(invoiceId: inv.id),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
