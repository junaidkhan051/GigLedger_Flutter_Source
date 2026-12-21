import 'package:flutter/material.dart';
import '../../core/utils/formatters.dart';
import '../../models/records.dart';
import '../../services/firestore_service.dart';
import '../../widgets/common_widgets.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _db = FirestoreService();

  String _groupMoney(List<InvoiceRecord> invoices, {required bool paid}) {
    final totals = <String, int>{};
    for (final invoice in invoices) {
      final value = paid ? invoice.amountPaidMinor : invoice.balanceMinor;
      totals[invoice.currency] = (totals[invoice.currency] ?? 0) + value;
    }
    if (totals.isEmpty) return '0.00';
    if (totals.length > 1) return 'Multiple currencies';
    final entry = totals.entries.first;
    return money(entry.value, entry.key);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<InvoiceRecord>>(
      stream: _db.watchInvoices(),
      builder: (context, invoiceSnapshot) {
        final invoices = invoiceSnapshot.data ?? [];
        return StreamBuilder<List<ProjectRecord>>(
          stream: _db.watchProjects(),
          builder: (context, projectSnapshot) {
            final projects = projectSnapshot.data ?? [];
            return StreamBuilder<List<ClientRecord>>(
              stream: _db.watchClients(),
              builder: (context, clientSnapshot) {
                final clients = clientSnapshot.data ?? [];
                return StreamBuilder<List<TimeEntryRecord>>(
                  stream: _db.watchTimeEntries(),
                  builder: (context, timeSnapshot) {
                    final entries = timeSnapshot.data ?? [];
                    final active = projects.where((p) => p.status == 'In Progress').length;
                    final billableSeconds = entries.where((e) => e.billable).fold<int>(0, (sum, e) => sum + e.durationSeconds);
                    final recent = invoices.take(4).toList();
                    return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Your freelance business, at a glance.', style: TextStyle(color: Colors.black54)),
                        const SizedBox(height: 18),
                        GridView.count(
                          crossAxisCount: MediaQuery.sizeOf(context).width > 650 ? 4 : 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.45,
                          children: [
                            MetricCard(label: 'Collected payments', value: _groupMoney(invoices, paid: true), icon: Icons.account_balance_wallet_outlined),
                            MetricCard(label: 'Outstanding', value: _groupMoney(invoices, paid: false), icon: Icons.pending_actions, tint: const Color(0xFFD18B32)),
                            MetricCard(label: 'Active projects', value: '$active', icon: Icons.work_outline, tint: const Color(0xFF4769B2)),
                            MetricCard(label: 'Billable time', value: durationLabel(billableSeconds), icon: Icons.timer_outlined, tint: const Color(0xFF8A63B5)),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Row(children: [
                          const Expanded(child: Text('Workspace', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
                          Text('${clients.length} clients · ${projects.length} projects', style: const TextStyle(color: Colors.black54, fontSize: 12)),
                        ]),
                        const SizedBox(height: 12),
                        Row(children: [
                          Expanded(child: _shortcut(Icons.person_add_alt_1, 'Add client', 'Keep contacts organized', () => _showHint(context, 'Open Clients and tap + to add a client.'))),
                          const SizedBox(width: 10),
                          Expanded(child: _shortcut(Icons.add_business, 'New project', 'Track milestones and rates', () => _showHint(context, 'Open Projects and tap + to create a project.'))),
                        ]),
                        const SizedBox(height: 10),
                        Row(children: [
                          Expanded(child: _shortcut(Icons.timer, 'Track time', 'Log billable work', () => _showHint(context, 'Open Time and start a timer for a project.'))),
                          const SizedBox(width: 10),
                          Expanded(child: _shortcut(Icons.note_add_outlined, 'New invoice', 'Bill your client', () => _showHint(context, 'Open Invoices and tap + to create an invoice.'))),
                        ]),
                        const SizedBox(height: 24),
                        const Text('Recent invoices', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 10),
                        if (invoiceSnapshot.connectionState == ConnectionState.waiting)
                          const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
                        else if (recent.isEmpty)
                          const EmptyState(icon: Icons.receipt_long_outlined, title: 'No invoices yet', message: 'Create your first invoice when you are ready to bill a client.')
                        else
                          ...recent.map((invoice) => Card(
                                margin: const EdgeInsets.only(bottom: 9),
                                child: ListTile(
                                  leading: const CircleAvatar(child: Icon(Icons.description_outlined)),
                                  title: Text(invoice.number, style: const TextStyle(fontWeight: FontWeight.w700)),
                                  subtitle: Text(invoice.clientSnapshot['name'] as String? ?? 'Client'),
                                  trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                                    Text(money(invoice.totalMinor, invoice.currency), style: const TextStyle(fontWeight: FontWeight.w800)),
                                    const SizedBox(height: 4),
                                    StatusChip(label: invoice.status),
                                  ]),
                                ),
                              )),
                      ]),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _shortcut(IconData icon, String title, String subtitle, VoidCallback onTap) =>
      Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0xFFEAF6F4), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: const Color(0xFF0F9D8A))),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.black54), maxLines: 2),
              ])),
            ]),
          ),
        ),
      );

  void _showHint(BuildContext context, String message) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
