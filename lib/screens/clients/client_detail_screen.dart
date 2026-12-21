import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/utils/formatters.dart';
import '../../models/client_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/project_provider.dart';
import '../../repositories/client_repository.dart';
import '../../widgets/common/app_widgets.dart';
import '../invoices/invoice_detail_screen.dart';
import '../projects/project_detail_screen.dart';
import '../projects/project_form_dialog.dart';
import 'edit_client_screen.dart';

class ClientDetailScreen extends StatelessWidget {
  const ClientDetailScreen({
    super.key,
    required this.clientId,
    this.repository,
  });

  final String clientId;
  final ClientRepository? repository;

  @override
  Widget build(BuildContext context) {
    final repo = repository ?? ClientRepository();
    final projects = context.watch<ProjectProvider>().forClient(clientId);
    final invoices = context.watch<InvoiceProvider>().forClient(clientId);
    final dateFmt =
        context.watch<AppAuthProvider>().profile?.dateFormat ?? 'dd MMM yyyy';

    return StreamBuilder<ClientModel?>(
      stream: repo.watchClient(clientId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return Scaffold(
            appBar: AppBar(title: const Text('Client Details')),
            body: const LoadingState(message: 'Loading client...'),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Client Details')),
            body: ErrorState(message: snapshot.error.toString()),
          );
        }

        final client = snapshot.data;
        if (client == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Client')),
            body: const EmptyState(
              icon: Icons.person_off_outlined,
              title: 'Client not found',
              message: 'This client may have been deleted.',
            ),
          );
        }

        final outstandingByCurrency = <String, int>{};
        for (final inv in invoices) {
          if (inv.status != 'Draft' && inv.balanceMinor > 0) {
            outstandingByCurrency[inv.currency] =
                (outstandingByCurrency[inv.currency] ?? 0) + inv.balanceMinor;
          }
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(client.clientName),
            actions: [
              IconButton(
                tooltip: 'Edit client',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EditClientScreen(client: client),
                  ),
                ),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Delete client',
                onPressed: () => _delete(context, repo, client),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            child: Text(
                              client.clientName.isNotEmpty
                                  ? client.clientName[0].toUpperCase()
                                  : 'C',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 18,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  client.clientName,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                if (client.companyName.isNotEmpty)
                                  Text(
                                    client.companyName,
                                    style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.65),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              StatusBadge(label: client.category.label),
                              const SizedBox(height: 4),
                              StatusBadge(
                                label: client.isActive ? 'Active' : 'Inactive',
                              ),
                            ],
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      _infoRow(Icons.email_outlined, client.email),
                      _infoRow(Icons.phone_outlined, client.phone),
                      _infoRow(
                        Icons.attach_money_rounded,
                        'Hourly Rate: ${client.currency} ${client.hourlyRate.toStringAsFixed(2)}/hr',
                      ),
                      if (client.address.isNotEmpty)
                        _infoRow(Icons.location_on_outlined, client.address),
                      if (client.country.isNotEmpty)
                        _infoRow(Icons.public_outlined, client.country),
                      if (client.createdAt != null)
                        _infoRow(
                          Icons.schedule_outlined,
                          'Created: ${dateTimeLabel(client.createdAt, dateFmt)}',
                        ),
                      if (client.updatedAt != null)
                        _infoRow(
                          Icons.update_outlined,
                          'Updated: ${dateTimeLabel(client.updatedAt, dateFmt)}',
                        ),
                      if (client.notes.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          client.notes,
                          style: TextStyle(
                            fontSize: 13,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Outstanding Balance',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            if (outstandingByCurrency.isEmpty)
                              Text(
                                money(0, client.currency),
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              )
                            else
                              ...outstandingByCurrency.entries.map(
                                (e) => Text(
                                  money(e.value, e.key),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${projects.length} projects',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${invoices.length} invoices',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Projects',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => showProjectFormDialog(
                      context,
                      initialClientId: client.id,
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('New project'),
                  ),
                ],
              ),
              if (projects.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No projects for this client yet.'),
                  ),
                )
              else
                ...projects.map(
                  (p) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text(
                        p.title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        'Rate: ${money(p.hourlyRateMinor, p.currency)}/hr · Due ${dateLabel(p.deadline, dateFmt)}',
                      ),
                      trailing: StatusBadge(label: p.status),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProjectDetailScreen(projectId: p.id),
                        ),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              const Text(
                'Invoices',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              if (invoices.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No invoices for this client yet.'),
                  ),
                )
              else
                ...invoices.map(
                  (inv) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text(
                        inv.number,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text('Due ${dateLabel(inv.dueDate, dateFmt)}'),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            money(inv.totalMinor, inv.currency),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          StatusBadge(label: inv.effectiveStatus),
                        ],
                      ),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              InvoiceDetailScreen(invoiceId: inv.id),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _infoRow(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          children: [
            Icon(icon, size: 16),
            const SizedBox(width: 8),
            Expanded(child: Text(text)),
          ],
        ),
      );

  Future<void> _delete(
    BuildContext context,
    ClientRepository repo,
    ClientModel client,
  ) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete client?',
      message:
          'Delete ${client.clientName}? Associated projects and invoices will remain intact.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    try {
      await repo.deleteClient(client.id);
      if (context.mounted) {
        Navigator.pop(context);
        showFeedback(context, 'Client deleted.');
      }
    } catch (e) {
      if (context.mounted) showFeedback(context, e.toString(), isError: true);
    }
  }
}
