import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/design_tokens.dart';
import '../../models/client_model.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/project_provider.dart';
import '../../repositories/client_repository.dart';
import '../../widgets/common/app_widgets.dart';
import 'add_client_screen.dart';
import 'client_detail_screen.dart';
import 'edit_client_screen.dart';

class ClientListScreen extends StatefulWidget {
  const ClientListScreen({super.key, this.repository});

  final ClientRepository? repository;

  @override
  State<ClientListScreen> createState() => _ClientListScreenState();
}

class _ClientListScreenState extends State<ClientListScreen> {
  late final ClientRepository _repo;
  final _searchCtrl = TextEditingController();
  String _query = '';
  ClientCategory? _categoryFilter;
  String _statusFilter = 'All';

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? ClientRepository();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<ClientModel> _applyFilters(List<ClientModel> clients) {
    final q = _query.trim().toLowerCase();
    return clients.where((c) {
      final matchesQuery = q.isEmpty ||
          c.clientName.toLowerCase().contains(q) ||
          c.companyName.toLowerCase().contains(q) ||
          c.email.toLowerCase().contains(q) ||
          c.phone.toLowerCase().contains(q);
      final matchesCategory =
          _categoryFilter == null || c.category == _categoryFilter;
      final matchesStatus = switch (_statusFilter) {
        'Active' => c.isActive,
        'Inactive' => !c.isActive,
        _ => true,
      };
      return matchesQuery && matchesCategory && matchesStatus;
    }).toList();
  }

  Future<void> _deleteClient(ClientModel client) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete client?',
      message:
          'Delete "${client.clientName}"? Associated projects and invoices will remain intact.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await _repo.deleteClient(client.id);
      if (mounted) {
        showFeedback(context, 'Client "${client.clientName}" deleted.');
      }
    } catch (e) {
      if (mounted) showFeedback(context, e.toString(), isError: true);
    }
  }

  void _openAdd() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddClientScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final projects = context.watch<ProjectProvider>().projects;
    final invoices = context.watch<InvoiceProvider>().invoices;

    return Scaffold(
      body: StreamBuilder<List<ClientModel>>(
        stream: _repo.watchClients(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const LoadingWidget(message: 'Loading clients...');
          }
          if (snapshot.hasError) {
            return ErrorStateWidget(
              message: snapshot.error.toString(),
              onRetry: () => setState(() {}),
            );
          }

          final allClients = snapshot.data ?? [];
          final filtered = _applyFilters(allClients);

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Header
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                runSpacing: 12,
                spacing: 12,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Clients', style: theme.textTheme.headlineMedium),
                          const SizedBox(width: 10),
                          StatusBadge(label: '${allClients.length} total'),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Manage your freelance client directory, hourly rates, and billing contacts.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                  PrimaryButton(
                    label: 'Add Client',
                    icon: Icons.person_add_alt_1_outlined,
                    onPressed: _openAdd,
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Search & Filter Bar
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 720;
                  final search = AppSearchBar(
                    controller: _searchCtrl,
                    hint: 'Search by name, company, email, or phone...',
                    onChanged: (v) => setState(() => _query = v),
                  );
                  final catDropdown = DropdownButtonFormField<ClientCategory?>(
                    initialValue: _categoryFilter,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      prefixIcon: Icon(Icons.category_outlined, size: 18),
                    ),
                    items: [
                      const DropdownMenuItem<ClientCategory?>(
                        value: null,
                        child: Text('All categories'),
                      ),
                      ...ClientCategory.values.map(
                        (cat) => DropdownMenuItem<ClientCategory?>(
                          value: cat,
                          child: Text(cat.label),
                        ),
                      ),
                    ],
                    onChanged: (v) => setState(() => _categoryFilter = v),
                  );
                  final statusDropdown = DropdownButtonFormField<String>(
                    initialValue: _statusFilter,
                    decoration: const InputDecoration(
                      labelText: 'Status',
                      prefixIcon: Icon(Icons.toggle_on_outlined, size: 18),
                    ),
                    items: const ['All', 'Active', 'Inactive']
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _statusFilter = v);
                    },
                  );

                  if (wide) {
                    return Row(
                      children: [
                        Expanded(flex: 3, child: search),
                        const SizedBox(width: 12),
                        Expanded(flex: 2, child: catDropdown),
                        const SizedBox(width: 12),
                        Expanded(flex: 1, child: statusDropdown),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      search,
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(child: catDropdown),
                          const SizedBox(width: 10),
                          Expanded(child: statusDropdown),
                        ],
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 18),

              if (filtered.isEmpty)
                EmptyStateWidget(
                  icon: Icons.people_outline_rounded,
                  title: allClients.isEmpty ? 'No clients yet' : 'No matching clients',
                  message: allClients.isEmpty
                      ? 'Add your first client to start tracking projects and sending invoices.'
                      : 'Try adjusting your search or filter criteria.',
                  actionLabel: allClients.isEmpty ? 'Add Client' : null,
                  onAction: allClients.isEmpty ? _openAdd : null,
                )
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth >= 840) {
                      return _buildDesktopTable(context, filtered);
                    }
                    return Column(
                      children: filtered.map((client) {
                        final projCount =
                            projects.where((p) => p.clientId == client.id).length;
                        final outstanding = invoices
                            .where((i) =>
                                i.clientId == client.id &&
                                i.status != 'Draft' &&
                                i.currency == client.currency)
                            .fold<int>(0, (sum, i) => sum + i.balanceMinor);

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: ClientCard(
                            client: client,
                            projectCount: projCount,
                            outstandingMinor: outstanding,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    ClientDetailScreen(clientId: client.id),
                              ),
                            ),
                            onEdit: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => EditClientScreen(client: client),
                              ),
                            ),
                            onDelete: () => _deleteClient(client),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDesktopTable(BuildContext context, List<ClientModel> clients) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 820),
          child: DataTable(
            showCheckboxColumn: false,
            headingRowHeight: 44,
            dataRowMinHeight: 58,
            dataRowMaxHeight: 64,
            columns: const [
              DataColumn(label: Text('Client')),
              DataColumn(label: Text('Company')),
              DataColumn(label: Text('Contact')),
              DataColumn(label: Text('Category')),
              DataColumn(label: Text('Hourly Rate')),
              DataColumn(label: Text('Status')),
              DataColumn(label: Text('Actions')),
            ],
            rows: clients.map((c) {
              return DataRow(
                onSelectChanged: (_) => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ClientDetailScreen(clientId: c.id),
                  ),
                ),
                cells: [
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor:
                              AppColors.accentTeal.withValues(alpha: 0.12),
                          foregroundColor: AppColors.accentTeal,
                          child: Text(
                            c.clientName.isNotEmpty
                                ? c.clientName[0].toUpperCase()
                                : 'C',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(c.clientName, style: theme.textTheme.titleSmall),
                      ],
                    ),
                  ),
                  DataCell(Text(c.companyName)),
                  DataCell(
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.email, style: theme.textTheme.bodySmall),
                        Text(c.phone, style: theme.textTheme.labelSmall),
                      ],
                    ),
                  ),
                  DataCell(StatusBadge(label: c.category.label)),
                  DataCell(
                    Text(
                      '${c.currency} ${c.hourlyRate.toStringAsFixed(2)}/hr',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  DataCell(
                    StatusBadge(label: c.isActive ? 'Active' : 'Inactive'),
                  ),
                  DataCell(
                    PopupMenuButton<String>(
                      onSelected: (v) {
                        if (v == 'view') {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  ClientDetailScreen(clientId: c.id),
                            ),
                          );
                        } else if (v == 'edit') {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => EditClientScreen(client: c),
                            ),
                          );
                        } else if (v == 'delete') {
                          _deleteClient(c);
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'view', child: Text('View details')),
                        PopupMenuItem(value: 'edit', child: Text('Edit')),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text(
                            'Delete',
                            style: TextStyle(color: AppColors.danger),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
