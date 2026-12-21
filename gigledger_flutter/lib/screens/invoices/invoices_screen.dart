import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import '../../core/utils/formatters.dart';
import '../../models/records.dart';
import '../../services/firestore_service.dart';
import '../../services/pdf_service.dart';
import '../../widgets/common_widgets.dart';

class InvoicesScreen extends StatefulWidget {
  const InvoicesScreen({super.key});

  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  final _db = FirestoreService();
  final _pdf = PdfService();
  String _filter = 'All';
  bool _busy = false;

  String _displayStatus(InvoiceRecord invoice) {
    if (invoice.balanceMinor > 0 && invoice.dueDate.isBefore(DateTime.now()) && invoice.status != 'Draft') return 'Overdue';
    return invoice.status;
  }

  Future<void> _createInvoice(
    List<ClientRecord> clients,
    List<ProjectRecord> projects,
    List<TimeEntryRecord> entries,
  ) async {
    if (clients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add a client before creating an invoice.')));
      return;
    }
    final formKey = GlobalKey<FormState>();
    final description = TextEditingController(text: 'Professional services');
    final manualAmount = TextEditingController();
    final tax = TextEditingController(text: '0');
    final discount = TextEditingController(text: '0');
    final notes = TextEditingController();
    final selectedClient = ValueNotifier<String>(clients.first.id);
    final selectedEntries = ValueNotifier<Set<String>>({});
    DateTime dueDate = DateTime.now().add(const Duration(days: 14));
    final projectMap = {for (final project in projects) project.id: project};
    int subtotalFor(String clientId) {
      var total = moneyToMinor(manualAmount.text);
      for (final entry in entries) {
        if (selectedEntries.value.contains(entry.id) && entry.invoiceId == null && entry.billable && projectMap[entry.projectId]?.clientId == clientId) {
          total += entry.amountMinor;
        }
      }
      return total;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final selectedClientRecord = clients.firstWhere((c) => c.id == selectedClient.value);
          final unbilled = entries.where((entry) => entry.invoiceId == null && entry.billable && projectMap[entry.projectId]?.clientId == selectedClient.value).toList();
          final subtotal = subtotalFor(selectedClient.value);
          final taxPercent = double.tryParse(tax.text) ?? 0;
          final discountMinor = moneyToMinor(discount.text);
          final taxMinor = (subtotal * taxPercent / 100).round();
          final total = (subtotal + taxMinor - discountMinor).clamp(0, 1 << 60).toInt();
          return AlertDialog(
            title: const Text('Create invoice'),
            content: SizedBox(
              width: 500,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    ValueListenableBuilder<String>(
                      valueListenable: selectedClient,
                      builder: (context, value, _) => DropdownButtonFormField<String>(
                        initialValue: value,
                        decoration: const InputDecoration(labelText: 'Bill to client'),
                        items: clients.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
                        onChanged: (v) { if (v != null) { selectedClient.value = v; selectedEntries.value = {}; setDialogState(() {}); } },
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text('Add a manual line item', style: TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    TextFormField(controller: description, decoration: const InputDecoration(labelText: 'Description')),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: manualAmount,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(labelText: 'Amount (${selectedClientRecord.currency})'),
                      onChanged: (_) => setDialogState(() {}),
                      validator: (v) => v != null && v.trim().isNotEmpty && double.tryParse(v.replaceAll(',', '')) == null ? 'Enter a valid amount.' : null,
                    ),
                    const SizedBox(height: 16),
                    Row(children: [
                      const Expanded(child: Text('Unbilled time entries', style: TextStyle(fontWeight: FontWeight.w800))),
                      Text('${unbilled.length} available', style: const TextStyle(color: Colors.black54, fontSize: 11)),
                    ]),
                    const SizedBox(height: 4),
                    if (unbilled.isEmpty)
                      const Text('No unbilled billable time for this client.', style: TextStyle(color: Colors.black54, fontSize: 12))
                    else
                      Container(
                        constraints: const BoxConstraints(maxHeight: 190),
                        decoration: BoxDecoration(color: const Color(0xFFF7F8FC), borderRadius: BorderRadius.circular(14)),
                        child: ValueListenableBuilder<Set<String>>(
                          valueListenable: selectedEntries,
                          builder: (context, selected, _) => ListView(
                            shrinkWrap: true,
                            children: unbilled.map((entry) {
                              final project = projectMap[entry.projectId];
                              return CheckboxListTile(
                                dense: true,
                                controlAffinity: ListTileControlAffinity.leading,
                                value: selected.contains(entry.id),
                                title: Text(project?.title ?? 'Project', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                                subtitle: Text('${entry.description.isEmpty ? 'Work session' : entry.description} · ${durationLabel(entry.durationSeconds)} · ${money(entry.amountMinor, selectedClientRecord.currency)}', style: const TextStyle(fontSize: 11)),
                                onChanged: (checked) {
                                  final next = {...selected};
                                  if (checked == true) { next.add(entry.id); } else { next.remove(entry.id); }
                                  selectedEntries.value = next;
                                  setDialogState(() {});
                                },
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(child: TextFormField(controller: tax, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Tax %'), onChanged: (_) => setDialogState(() {}), validator: (v) { final n = double.tryParse(v ?? '0'); return n == null || n < 0 ? 'Invalid tax' : null; })),
                      const SizedBox(width: 10),
                      Expanded(child: TextFormField(controller: discount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Discount amount'), onChanged: (_) => setDialogState(() {}), validator: (v) { final n = double.tryParse(v ?? '0'); return n == null || n < 0 ? 'Invalid discount' : null; })),
                    ]),
                    const SizedBox(height: 10),
                    TextField(controller: notes, decoration: const InputDecoration(labelText: 'Payment instructions / notes'), maxLines: 2),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showDatePicker(context: context, initialDate: dueDate, firstDate: DateTime.now().subtract(const Duration(days: 365)), lastDate: DateTime(2100));
                        if (picked != null) setDialogState(() => dueDate = picked);
                      },
                      icon: const Icon(Icons.event_outlined),
                      label: Text('Due date: ${dateLabel(dueDate)}'),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(color: const Color(0xFFEAF6F4), borderRadius: BorderRadius.circular(13)),
                      child: Column(children: [
                        _summaryRow('Subtotal', money(subtotal, selectedClientRecord.currency)),
                        _summaryRow('Tax', money(taxMinor, selectedClientRecord.currency)),
                        _summaryRow('Discount', '-${money(discountMinor, selectedClientRecord.currency)}'),
                        const Divider(height: 16),
                        _summaryRow('Total due', money(total, selectedClientRecord.currency), bold: true),
                      ]),
                    ),
                  ]),
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
              FilledButton(
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  if (subtotal <= 0) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text('Add a manual amount or select billable time entries.')));
                    return;
                  }
                  final items = <Map<String, dynamic>>[];
                  final manualMinor = moneyToMinor(manualAmount.text);
                  if (manualMinor > 0) {
                    items.add({'description': description.text.trim().isEmpty ? 'Services' : description.text.trim(), 'quantity': 1, 'rateMinor': manualMinor, 'amountMinor': manualMinor});
                  }
                  final selected = selectedEntries.value;
                  final timeEntryIds = <String>[];
                  for (final entry in unbilled.where((e) => selected.contains(e.id))) {
                    final quantity = entry.durationSeconds / 3600;
                    items.add({
                      'description': '${projectMap[entry.projectId]?.title ?? 'Project'}: ${entry.description.isEmpty ? 'Tracked work' : entry.description}',
                      'quantity': quantity,
                      'rateMinor': entry.hourlyRateMinor,
                      'amountMinor': entry.amountMinor,
                      'timeEntryId': entry.id,
                      'projectId': entry.projectId,
                    });
                    timeEntryIds.add(entry.id);
                  }
                  final client = selectedClientRecord;
                  try {
                    final profile = await _db.getProfile();
                    await _db.createInvoice(
                      clientSnapshot: {
                        'name': client.name, 'company': client.company, 'email': client.email,
                        'phone': client.phone, 'address': client.address, 'country': client.country,
                      },
                      freelancerSnapshot: {
                        'name': profile['name'] ?? '', 'businessName': profile['businessName'] ?? '',
                        'email': profile['email'] ?? '', 'phone': profile['phone'] ?? '', 'address': profile['address'] ?? '',
                      },
                      currency: client.currency,
                      items: items,
                      subtotalMinor: subtotal,
                      taxPercent: taxPercent,
                      discountMinor: discountMinor,
                      totalMinor: total,
                      issueDate: DateTime.now(),
                      dueDate: dueDate,
                      notes: notes.text.trim(),
                      timeEntryIds: timeEntryIds,
                    );
                    if (dialogContext.mounted) Navigator.pop(dialogContext);
                  } catch (error) {
                    if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(content: Text(error.toString().replaceFirst('Bad state: ', ''))));
                  }
                },
                child: const Text('Save invoice'),
              ),
            ],
          );
        },
      ),
    );
    description.dispose(); manualAmount.dispose(); tax.dispose(); discount.dispose(); notes.dispose(); selectedClient.dispose(); selectedEntries.dispose();
  }

  static Widget _summaryRow(String label, String value, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.normal)),
          Text(value, style: TextStyle(fontWeight: bold ? FontWeight.w900 : FontWeight.w600)),
        ]),
      );

  Future<void> _openInvoice(InvoiceRecord invoice) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Wrap(
            runSpacing: 12,
            children: [
              Row(children: [
                Expanded(child: Text(invoice.number, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900))),
                StatusChip(label: _displayStatus(invoice)),
              ]),
              Text('Bill to ${invoice.clientSnapshot['name'] ?? 'Client'} · ${dateLabel(invoice.issueDate)}'),
              Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(children: [
                _summaryRow('Total', money(invoice.totalMinor, invoice.currency)),
                _summaryRow('Paid', money(invoice.amountPaidMinor, invoice.currency)),
                _summaryRow('Balance due', money(invoice.balanceMinor, invoice.currency), bold: true),
              ]))),
              Row(children: [
                Expanded(child: OutlinedButton.icon(onPressed: () => _sharePdf(invoice), icon: const Icon(Icons.share_outlined), label: const Text('Share PDF'))),
                const SizedBox(width: 10),
                Expanded(child: FilledButton.icon(onPressed: () => _printPdf(invoice), icon: const Icon(Icons.picture_as_pdf_outlined), label: const Text('Preview / Print'))),
              ]),
              if (invoice.balanceMinor > 0)
                SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: () => _recordPayment(invoice), icon: const Icon(Icons.payments_outlined), label: const Text('Record payment'))),
              if (invoice.items.isNotEmpty) ...[
                const Text('Line items', style: TextStyle(fontWeight: FontWeight.w800)),
                ...invoice.items.map((item) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(item['description']?.toString() ?? 'Work'),
                      subtitle: Text('Quantity: ${(item['quantity'] ?? 1)}'),
                      trailing: Text(money((item['amountMinor'] as num?)?.toInt() ?? 0, invoice.currency), style: const TextStyle(fontWeight: FontWeight.w800)),
                    )),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _recordPayment(InvoiceRecord invoice) async {
    final amount = TextEditingController(text: (invoice.balanceMinor / 100).toStringAsFixed(2));
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Record payment'),
        content: TextField(controller: amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: 'Amount (${invoice.currency})')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final minor = moneyToMinor(amount.text);
              if (minor <= 0) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text('Enter a valid payment amount.')));
                return;
              }
              try {
                await _db.recordPayment(invoice.id, minor);
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Payment recorded.')));
              } catch (error) {
                if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(content: Text(error.toString())));
              }
            },
            child: const Text('Save payment'),
          ),
        ],
      ),
    );
    amount.dispose();
  }

  Future<void> _printPdf(InvoiceRecord invoice) async {
    setState(() => _busy = true);
    try {
      final bytes = await _pdf.buildInvoice(invoice);
      await Printing.layoutPdf(name: '${invoice.number}.pdf', onLayout: (_) async => bytes);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PDF error: $error')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sharePdf(InvoiceRecord invoice) async {
    setState(() => _busy = true);
    try {
      final bytes = await _pdf.buildInvoice(invoice);
      await Printing.sharePdf(bytes: bytes, filename: '${invoice.number}.pdf');
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PDF error: $error')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ClientRecord>>(
      stream: _db.watchClients(),
      builder: (context, clientSnapshot) {
        return StreamBuilder<List<ProjectRecord>>(
          stream: _db.watchProjects(),
          builder: (context, projectSnapshot) {
            return StreamBuilder<List<TimeEntryRecord>>(
              stream: _db.watchTimeEntries(),
              builder: (context, timeSnapshot) {
                return StreamBuilder<List<InvoiceRecord>>(
                  stream: _db.watchInvoices(),
                  builder: (context, invoiceSnapshot) {
                    final invoices = invoiceSnapshot.data ?? [];
                    final filtered = _filter == 'All' ? invoices : invoices.where((i) => _displayStatus(i) == _filter).toList();
                    final filters = const ['All', 'Draft', 'Sent', 'Partially Paid', 'Paid', 'Overdue'];
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                      child: Column(children: [
                        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: filters.map((f) => Padding(
                          padding: const EdgeInsets.only(right: 7),
                          child: ChoiceChip(label: Text(f), selected: _filter == f, onSelected: (_) => setState(() => _filter = f)),
                        )).toList())),
                        const SizedBox(height: 12),
                        Row(children: [
                          Expanded(child: Text('${filtered.length} invoices', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                          FilledButton.icon(onPressed: _busy || !clientSnapshot.hasData || !projectSnapshot.hasData || !timeSnapshot.hasData ? null : () => _createInvoice(clientSnapshot.data!, projectSnapshot.data!, timeSnapshot.data!), icon: const Icon(Icons.add, size: 18), label: const Text('Create invoice')),
                        ]),
                        const SizedBox(height: 12),
                        Expanded(
                          child: invoiceSnapshot.connectionState == ConnectionState.waiting
                              ? const Center(child: CircularProgressIndicator())
                              : filtered.isEmpty
                                  ? const EmptyState(icon: Icons.receipt_long_outlined, title: 'No invoices found', message: 'Create an invoice manually or include unbilled billable time entries.')
                                  : ListView.separated(
                                      itemCount: filtered.length,
                                      separatorBuilder: (_, __) => const SizedBox(height: 9),
                                      itemBuilder: (context, index) {
                                        final invoice = filtered[index];
                                        return Card(
                                          child: ListTile(
                                            contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                                            leading: const CircleAvatar(child: Icon(Icons.receipt_long_outlined)),
                                            title: Text(invoice.number, style: const TextStyle(fontWeight: FontWeight.w800)),
                                            subtitle: Text('${invoice.clientSnapshot['name'] ?? 'Client'} · Due ${dateLabel(invoice.dueDate)}'),
                                            trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                                              Text(money(invoice.totalMinor, invoice.currency), style: const TextStyle(fontWeight: FontWeight.w900)),
                                              const SizedBox(height: 5),
                                              StatusChip(label: _displayStatus(invoice)),
                                            ]),
                                            onTap: () => _openInvoice(invoice),
                                          ),
                                        );
                                      },
                                    ),
                        ),
                        if (_busy) const LinearProgressIndicator(),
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
}
