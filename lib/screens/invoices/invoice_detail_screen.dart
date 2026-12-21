import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/invoice_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/payment_provider.dart';
import '../../services/pdf_service.dart';
import '../../widgets/common/app_widgets.dart';
import 'invoice_form_screen.dart';

class InvoiceDetailScreen extends StatelessWidget {
  const InvoiceDetailScreen({super.key, required this.invoiceId});
  final String invoiceId;

  @override
  Widget build(BuildContext context) {
    final invoice = context.watch<InvoiceProvider>().byId(invoiceId);
    if (invoice == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Invoice')),
        body: const EmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'Invoice not found',
          message: 'This invoice may have been deleted.',
        ),
      );
    }

    final payments = context.watch<PaymentProvider>().forInvoice(invoice.id);
    final dateFmt =
        context.watch<AppAuthProvider>().profile?.dateFormat ?? AppConstants.defaultDateFormat;
    final taxCalc = calculateInvoiceTotals(
      subtotalMinor: invoice.subtotalMinor,
      taxPercent: invoice.taxPercent,
      discountMinor: invoice.discountMinor,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(invoice.number),
        actions: [
          IconButton(
            tooltip: 'Preview & Print PDF',
            onPressed: () => _openPdfPreview(context, invoice, dateFmt),
            icon: const Icon(Icons.picture_as_pdf_outlined),
          ),
          IconButton(
            tooltip: 'Share PDF',
            onPressed: () => _sharePdf(context, invoice, dateFmt),
            icon: const Icon(Icons.share_outlined),
          ),
          if (invoice.status == 'Draft')
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'edit') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => InvoiceFormScreen(existingDraft: invoice),
                    ),
                  );
                } else if (v == 'delete') {
                  _deleteDraft(context, invoice);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit draft')),
                PopupMenuItem(value: 'delete', child: Text('Delete draft')),
              ],
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              invoice.clientName,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                            ),
                            if ((invoice.clientSnapshot['company'] as String? ?? '').isNotEmpty)
                              Text(invoice.clientSnapshot['company'] as String),
                          ],
                        ),
                      ),
                      StatusBadge(label: invoice.effectiveStatus),
                    ],
                  ),
                  const Divider(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: _meta('Issue Date', dateLabel(invoice.issueDate, dateFmt)),
                      ),
                      Expanded(
                        child: _meta('Due Date', dateLabel(invoice.dueDate, dateFmt)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Line Items',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  ...invoice.items.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.description,
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  '${item.quantity} × ${money(item.rateMinor, invoice.currency)}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            money(item.amountMinor, invoice.currency),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 20),
                  _totalRow('Subtotal', money(invoice.subtotalMinor, invoice.currency)),
                  if (invoice.taxPercent > 0)
                    _totalRow(
                      'Tax (${invoice.taxPercent.toStringAsFixed(2)}%)',
                      money(taxCalc.taxMinor, invoice.currency),
                    ),
                  if (invoice.discountMinor > 0)
                    _totalRow(
                      'Discount',
                      '-${money(invoice.discountMinor, invoice.currency)}',
                    ),
                  _totalRow(
                    'Total',
                    money(invoice.totalMinor, invoice.currency),
                    bold: true,
                  ),
                  _totalRow(
                    'Amount Paid',
                    money(invoice.amountPaidMinor, invoice.currency),
                  ),
                  _totalRow(
                    'Balance Due',
                    money(invoice.balanceMinor, invoice.currency),
                    bold: true,
                    color: invoice.balanceMinor > 0 ? AppTheme.teal : null,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              if (invoice.status == 'Draft')
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () async {
                      await context
                          .read<InvoiceProvider>()
                          .updateStatus(invoice.id, 'Sent');
                      if (context.mounted) {
                        showFeedback(context, 'Invoice marked as Sent.');
                      }
                    },
                    icon: const Icon(Icons.send_outlined),
                    label: const Text('Mark as Sent'),
                  ),
                )
              else if (invoice.balanceMinor > 0)
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _recordPaymentDialog(context, invoice),
                    icon: const Icon(Icons.payments_outlined),
                    label: const Text('Record Payment'),
                  ),
                ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openPdfPreview(context, invoice, dateFmt),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('PDF / Print'),
                ),
              ),
            ],
          ),
          if (payments.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Text(
              'Payment History',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            ...payments.map(
              (p) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.check_circle_outline)),
                  title: Text(
                    money(p.amountMinor, p.currency),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    '${p.method} · ${dateLabel(p.paidAt, dateFmt)}${p.reference.isNotEmpty ? ' · Ref: ${p.reference}' : ''}',
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _meta(String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      );

  Widget _totalRow(String label, String value, {bool bold = false, Color? color}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w500)),
            Text(
              value,
              style: TextStyle(
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      );

  Future<void> _recordPaymentDialog(BuildContext context, InvoiceModel invoice) async {
    final formKey = GlobalKey<FormState>();
    final amountCtrl = TextEditingController(
      text: minorToDecimalString(invoice.balanceMinor),
    );
    final refCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    var method = 'Bank Transfer';
    var paidAt = DateTime.now();
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Record payment'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: amountCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Amount (${invoice.currency}) *',
                      helperText: 'Remaining: ${money(invoice.balanceMinor, invoice.currency)}',
                    ),
                    validator: (v) {
                      final minor = moneyToMinor(v ?? '');
                      if (minor <= 0) return 'Enter a valid amount.';
                      if (minor > invoice.balanceMinor) {
                        return 'Cannot exceed remaining balance.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: method,
                    decoration: const InputDecoration(labelText: 'Payment method'),
                    items: const [
                      'Bank Transfer',
                      'Cash',
                      'Card',
                      'PayPal',
                      'Wise',
                      'Other',
                    ].map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => method = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: refCtrl,
                    decoration: const InputDecoration(labelText: 'Reference / Transaction ID'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: paidAt,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now().add(const Duration(days: 1)),
                      );
                      if (picked != null) setDialogState(() => paidAt = picked);
                    },
                    icon: const Icon(Icons.calendar_today_outlined, size: 16),
                    label: Text('Paid on: ${dateLabel(paidAt)}'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => saving = true);
                      try {
                        await context.read<InvoiceProvider>().recordPayment(
                              invoiceId: invoice.id,
                              amountMinor: moneyToMinor(amountCtrl.text),
                              paidAt: paidAt,
                              method: method,
                              reference: refCtrl.text.trim(),
                              notes: notesCtrl.text.trim(),
                            );
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                        if (context.mounted) showFeedback(context, 'Payment recorded.');
                      } catch (e) {
                        setDialogState(() => saving = false);
                        if (dialogContext.mounted) {
                          showFeedback(dialogContext, e.toString(), isError: true);
                        }
                      }
                    },
              child: Text(saving ? 'Saving...' : 'Save payment'),
            ),
          ],
        ),
      ),
    );

    amountCtrl.dispose();
    refCtrl.dispose();
    notesCtrl.dispose();
  }

  Future<void> _deleteDraft(BuildContext context, InvoiceModel invoice) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete draft invoice?',
      message: 'Delete ${invoice.number}? Any linked time entries will become unbilled again.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    try {
      await context.read<InvoiceProvider>().deleteDraftInvoice(invoice);
      if (context.mounted) {
        Navigator.pop(context);
        showFeedback(context, 'Draft invoice deleted.');
      }
    } catch (e) {
      if (context.mounted) showFeedback(context, e.toString(), isError: true);
    }
  }

  void _openPdfPreview(BuildContext context, InvoiceModel invoice, String dateFmt) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text('${invoice.number} PDF')),
          body: PdfPreview(
            canChangePageFormat: false,
            canChangeOrientation: false,
            pdfFileName: '${invoice.number}.pdf',
            build: (_) => PdfService().buildInvoice(invoice, dateFormat: dateFmt),
          ),
        ),
      ),
    );
  }

  Future<void> _sharePdf(BuildContext context, InvoiceModel invoice, String dateFmt) async {
    try {
      final bytes = await PdfService().buildInvoice(invoice, dateFormat: dateFmt);
      await Printing.sharePdf(bytes: bytes, filename: '${invoice.number}.pdf');
    } catch (e) {
      if (context.mounted) showFeedback(context, e.toString(), isError: true);
    }
  }
}

