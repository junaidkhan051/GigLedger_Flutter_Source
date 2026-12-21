import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/design_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../models/invoice_model.dart';
import '../../models/time_entry_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/client_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/project_provider.dart';
import '../../providers/time_provider.dart';
import '../../widgets/common/app_widgets.dart';

class _EditableLineItem {
  _EditableLineItem({
    String description = '',
    String quantity = '1',
    String rate = '',
  })  : descCtrl = TextEditingController(text: description),
        qtyCtrl = TextEditingController(text: quantity),
        rateCtrl = TextEditingController(text: rate);

  final TextEditingController descCtrl;
  final TextEditingController qtyCtrl;
  final TextEditingController rateCtrl;

  double get qty => double.tryParse(qtyCtrl.text.trim()) ?? 0;
  int get rateMinor => moneyToMinor(rateCtrl.text);
  int get amountMinor => (qty * rateMinor).round();

  void dispose() {
    descCtrl.dispose();
    qtyCtrl.dispose();
    rateCtrl.dispose();
  }
}

class InvoiceFormScreen extends StatefulWidget {
  const InvoiceFormScreen({
    super.key,
    this.existingDraft,
    this.initialClientId,
    this.initialProjectId,
  });

  final InvoiceModel? existingDraft;
  final String? initialClientId;
  final String? initialProjectId;

  @override
  State<InvoiceFormScreen> createState() => _InvoiceFormScreenState();
}

class _InvoiceFormScreenState extends State<InvoiceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _taxCtrl = TextEditingController(text: '0');
  final _discountCtrl = TextEditingController(text: '0');
  late final TextEditingController _notesCtrl;
  late final TextEditingController _instructionsCtrl;

  final List<_EditableLineItem> _customItems = [];
  final Set<String> _selectedTimeEntryIds = {};

  String? _clientId;
  String? _projectId;
  String _currency = AppConstants.defaultCurrency;
  late DateTime _issueDate;
  late DateTime _dueDate;
  bool _saving = false;

  bool get _isEditing => widget.existingDraft != null;

  @override
  void initState() {
    super.initState();
    final profile = context.read<AppAuthProvider>().profile;
    final clients = context.read<ClientProvider>().clients;
    final projects = context.read<ProjectProvider>().projects;
    final draft = widget.existingDraft;

    if (draft != null) {
      _clientId = draft.clientId;
      _projectId = draft.projectId;
      _currency = draft.currency;
      _issueDate = draft.issueDate;
      _dueDate = draft.dueDate;
      _taxCtrl.text = draft.taxPercent.toString();
      _discountCtrl.text = minorToDecimalString(draft.discountMinor);
      _notesCtrl = TextEditingController(text: draft.notes);
      _instructionsCtrl = TextEditingController(text: draft.paymentInstructions);
      for (final item in draft.items) {
        if (item.timeEntryId == null) {
          _customItems.add(
            _EditableLineItem(
              description: item.description,
              quantity: item.quantity.toString(),
              rate: minorToDecimalString(item.rateMinor),
            ),
          );
        } else {
          _selectedTimeEntryIds.add(item.timeEntryId!);
        }
      }
    } else {
      final terms = profile?.defaultPaymentTermsDays ?? AppConstants.defaultPaymentTermsDays;
      _issueDate = DateTime.now();
      _dueDate = _issueDate.add(Duration(days: terms));
      _notesCtrl = TextEditingController();
      _instructionsCtrl = TextEditingController(
        text: profile?.defaultPaymentInstructions ?? '',
      );

      if (widget.initialClientId != null &&
          clients.any((c) => c.id == widget.initialClientId)) {
        _clientId = widget.initialClientId;
      } else if (clients.isNotEmpty) {
        _clientId = clients.first.id;
      }

      if (widget.initialProjectId != null &&
          projects.any((p) => p.id == widget.initialProjectId)) {
        _projectId = widget.initialProjectId;
        final proj = projects.firstWhere((p) => p.id == _projectId);
        _clientId = proj.clientId;
        _currency = proj.currency;
      } else if (_clientId != null) {
        _currency = clients.firstWhere((c) => c.id == _clientId).currency;
      }

      _customItems.add(_EditableLineItem(description: 'Professional services', quantity: '1'));
    }
  }

  @override
  void dispose() {
    _taxCtrl.dispose();
    _discountCtrl.dispose();
    _notesCtrl.dispose();
    _instructionsCtrl.dispose();
    for (final item in _customItems) {
      item.dispose();
    }
    super.dispose();
  }

  Future<void> _save({required String status}) async {
    if (!_formKey.currentState!.validate()) return;
    if (_clientId == null) {
      showFeedback(context, 'Select a client first.', isError: true);
      return;
    }

    final clients = context.read<ClientProvider>().clients;
    final projects = context.read<ProjectProvider>().projects;
    final allEntries = context.read<TimeProvider>().entries;
    final profile = context.read<AppAuthProvider>().profile;

    final client = clients.firstWhere((c) => c.id == _clientId);
    final projectMap = {for (final p in projects) p.id: p};

    final items = <InvoiceLineItem>[];
    for (final custom in _customItems) {
      if (custom.descCtrl.text.trim().isNotEmpty && custom.amountMinor > 0) {
        items.add(
          InvoiceLineItem(
            description: custom.descCtrl.text.trim(),
            quantity: custom.qty,
            rateMinor: custom.rateMinor,
            amountMinor: custom.amountMinor,
          ),
        );
      }
    }

    final selectedEntries = allEntries
        .where((e) => _selectedTimeEntryIds.contains(e.id))
        .toList();
    for (final entry in selectedEntries) {
      final projTitle = projectMap[entry.projectId]?.title ?? 'Project';
      final hours = entry.durationSeconds / 3600;
      items.add(
        InvoiceLineItem(
          description: '$projTitle: ${entry.description}',
          quantity: double.parse(hours.toStringAsFixed(2)),
          rateMinor: entry.hourlyRateMinor,
          amountMinor: entry.amountMinor,
          timeEntryId: entry.id,
        ),
      );
    }

    if (items.isEmpty) {
      showFeedback(
        context,
        'Add at least one line item or select unbilled time entries.',
        isError: true,
      );
      return;
    }

    final subtotalMinor = items.fold<int>(0, (s, item) => s + item.amountMinor);
    final taxPercent = double.tryParse(_taxCtrl.text.trim()) ?? 0;
    final discountMinor = moneyToMinor(_discountCtrl.text);
    final totals = calculateInvoiceTotals(
      subtotalMinor: subtotalMinor,
      taxPercent: taxPercent,
      discountMinor: discountMinor,
    );

    if (totals.totalMinor <= 0 && subtotalMinor > 0 && discountMinor > subtotalMinor + totals.taxMinor) {
      showFeedback(context, 'Discount cannot exceed total amount.', isError: true);
      return;
    }

    setState(() => _saving = true);
    try {
      final invProv = context.read<InvoiceProvider>();
      if (_isEditing) {
        await invProv.updateDraftInvoice(
          existing: widget.existingDraft!,
          items: items,
          subtotalMinor: subtotalMinor,
          taxPercent: taxPercent,
          discountMinor: discountMinor,
          totalMinor: totals.totalMinor,
          issueDate: _issueDate,
          dueDate: _dueDate,
          status: status,
          notes: _notesCtrl.text.trim(),
          paymentInstructions: _instructionsCtrl.text.trim(),
        );
      } else {
        await invProv.createInvoice(
          clientId: client.id,
          projectId: _projectId,
          clientSnapshot: client.toClientSnapshot(),
          freelancerSnapshot: profile?.toFreelancerSnapshot() ?? {},
          currency: _currency,
          items: items,
          subtotalMinor: subtotalMinor,
          taxPercent: taxPercent,
          discountMinor: discountMinor,
          totalMinor: totals.totalMinor,
          issueDate: _issueDate,
          dueDate: _dueDate,
          status: status,
          notes: _notesCtrl.text.trim(),
          paymentInstructions: _instructionsCtrl.text.trim(),
          invoicePrefix: profile?.invoicePrefix ?? AppConstants.defaultInvoicePrefix,
          timeEntryIds: selectedEntries.map((e) => e.id).toList(),
        );
      }

      if (mounted) {
        Navigator.pop(context);
        showFeedback(
          context,
          status == 'Draft' ? 'Invoice saved as draft.' : 'Invoice issued.',
        );
      }
    } catch (e) {
      if (mounted) showFeedback(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final clients = context.watch<ClientProvider>().clients;
    final projects = context.watch<ProjectProvider>().projects;
    final entries = context.watch<TimeProvider>().entries;
    final dateFmt =
        context.watch<AppAuthProvider>().profile?.dateFormat ?? AppConstants.defaultDateFormat;

    if (clients.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Create Invoice')),
        body: const EmptyState(
          icon: Icons.people_outline,
          title: 'No clients available',
          message: 'Add a client before creating an invoice.',
        ),
      );
    }

    final projectMap = {for (final p in projects) p.id: p};
    final clientProjects =
        projects.where((p) => p.clientId == _clientId).toList();
    if (_projectId != null && !clientProjects.any((p) => p.id == _projectId)) {
      _projectId = null;
    }

    final unbilledEntries = entries.where((e) {
      if (!e.billable || e.isInvoiced) return false;
      final proj = projectMap[e.projectId];
      if (proj == null || proj.clientId != _clientId) return false;
      if (_projectId != null && proj.id != _projectId) return false;
      return proj.currency == _currency;
    }).toList();

    final customSubtotal =
        _customItems.fold<int>(0, (s, item) => s + item.amountMinor);
    final timeSubtotal = unbilledEntries
        .where((e) => _selectedTimeEntryIds.contains(e.id))
        .fold<int>(0, (s, e) => s + e.amountMinor);
    final subtotal = customSubtotal + timeSubtotal;
    final taxPct = double.tryParse(_taxCtrl.text.trim()) ?? 0;
    final discountMinor = moneyToMinor(_discountCtrl.text);
    final totals = calculateInvoiceTotals(
      subtotalMinor: subtotal,
      taxPercent: taxPct,
      discountMinor: discountMinor,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Draft Invoice' : 'Create Invoice'),
      ),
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
            DropdownButtonFormField<String>(
              initialValue: _clientId,
              decoration: const InputDecoration(labelText: 'Bill to client *'),
              items: clients
                  .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                  .toList(),
              onChanged: _isEditing
                  ? null
                  : (v) {
                      if (v != null) {
                        final client = clients.firstWhere((c) => c.id == v);
                        setState(() {
                          _clientId = v;
                          _projectId = null;
                          _currency = client.currency;
                          _selectedTimeEntryIds.clear();
                        });
                      }
                    },
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String?>(
                    initialValue: _projectId,
                    decoration: const InputDecoration(labelText: 'Project (optional)'),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('All client projects'),
                      ),
                      ...clientProjects.map(
                        (p) => DropdownMenuItem<String?>(
                          value: p.id,
                          child: Text(p.title, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                    onChanged: _isEditing
                        ? null
                        : (v) {
                            setState(() {
                              _projectId = v;
                              if (v != null) {
                                _currency = projectMap[v]!.currency;
                              }
                              _selectedTimeEntryIds.clear();
                            });
                          },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: AppConstants.supportedCurrencies.contains(_currency)
                        ? _currency
                        : AppConstants.defaultCurrency,
                    decoration: const InputDecoration(labelText: 'Currency'),
                    items: AppConstants.supportedCurrencies
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: _isEditing
                        ? null
                        : (v) {
                            if (v != null) {
                              setState(() {
                                _currency = v;
                                _selectedTimeEntryIds.clear();
                              });
                            }
                          },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _issueDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) setState(() => _issueDate = picked);
                    },
                    icon: const Icon(Icons.calendar_today_outlined, size: 16),
                    label: Text('Issue: ${dateLabel(_issueDate, dateFmt)}'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _dueDate,
                        firstDate: _issueDate,
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) setState(() => _dueDate = picked);
                    },
                    icon: const Icon(Icons.event_outlined, size: 16),
                    label: Text('Due: ${dateLabel(_dueDate, dateFmt)}'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Custom Line Items
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Line Items',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => setState(() => _customItems.add(_EditableLineItem())),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add item'),
                ),
              ],
            ),
            ..._customItems.asMap().entries.map((entry) {
              final idx = entry.key;
              final item = entry.value;
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: item.descCtrl,
                              decoration: const InputDecoration(labelText: 'Description'),
                            ),
                          ),
                          if (_customItems.length > 1)
                            IconButton(
                              onPressed: () {
                                setState(() {
                                  _customItems.removeAt(idx).dispose();
                                });
                              },
                              icon: const Icon(Icons.delete_outline, size: 20),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: item.qtyCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(labelText: 'Qty / Hrs'),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: item.rateCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(decimal: true),
                              decoration: InputDecoration(labelText: 'Rate ($_currency)'),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            money(item.amountMinor, _currency),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),

            // Unbilled Time Entries
            if (!_isEditing) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Unbilled Time Entries',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                  ),
                  Text('${unbilledEntries.length} available'),
                ],
              ),
              const SizedBox(height: 6),
              if (unbilledEntries.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(14),
                    child: Text('No unbilled billable time entries for this selection.'),
                  ),
                )
              else
                ...unbilledEntries.map((TimeEntryModel e) {
                  final checked = _selectedTimeEntryIds.contains(e.id);
                  return Card(
                    margin: const EdgeInsets.only(bottom: 6),
                    child: CheckboxListTile(
                      value: checked,
                      onChanged: (v) {
                        setState(() {
                          if (v == true) {
                            _selectedTimeEntryIds.add(e.id);
                          } else {
                            _selectedTimeEntryIds.remove(e.id);
                          }
                        });
                      },
                      title: Text(e.description, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        '${projectMap[e.projectId]?.title ?? ''} · ${durationLabel(e.durationSeconds)}',
                      ),
                      secondary: Text(
                        money(e.amountMinor, _currency),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  );
                }),
            ],

            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _taxCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Tax %'),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _discountCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: 'Discount ($_currency)'),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _instructionsCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Payment instructions'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Notes'),
            ),
            const SizedBox(height: 16),

            // Totals Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _totalRow('Subtotal', money(subtotal, _currency)),
                    _totalRow(
                      'Tax (${taxPct.toStringAsFixed(2)}%)',
                      money(totals.taxMinor, _currency),
                    ),
                    _totalRow('Discount', '-${money(discountMinor, _currency)}'),
                    const Divider(height: 18),
                    _totalRow(
                      'Total',
                      money(totals.totalMinor, _currency),
                      bold: true,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : () => _save(status: 'Draft'),
                    child: const Text('Save Draft'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving ? null : () => _save(status: 'Sent'),
                    child: Text(_saving ? 'Saving...' : 'Issue Invoice'),
                  ),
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

  Widget _totalRow(String label, String value, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w500),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: bold ? 17 : 14,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      );
}

