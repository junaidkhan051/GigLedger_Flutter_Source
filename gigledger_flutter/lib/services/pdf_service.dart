import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../core/utils/formatters.dart';
import '../models/records.dart';

class PdfService {
  Future<Uint8List> buildInvoice(InvoiceRecord invoice) async {
    final document = pw.Document();
    final freelancer = invoice.freelancerSnapshot;
    final client = invoice.clientSnapshot;
    final rows = <pw.TableRow>[
      _tableRow(['Description', 'Qty', 'Rate', 'Amount'], header: true),
      ...invoice.items.map((item) => _tableRow([
            item['description']?.toString() ?? 'Work',
            _quantity(item['quantity']),
            money((item['rateMinor'] as num?)?.toInt() ?? 0, invoice.currency),
            money((item['amountMinor'] as num?)?.toInt() ?? 0, invoice.currency),
          ])),
    ];

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(38),
        build: (context) => [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Text('INVOICE', style: pw.TextStyle(fontSize: 27, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#172554'))),
                pw.SizedBox(height: 7),
                pw.Text(invoice.number, style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700)),
              ]),
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
                pw.Text((freelancer['businessName'] as String?)?.isNotEmpty == true ? freelancer['businessName'] as String : (freelancer['name'] as String? ?? 'Freelancer'), style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                if ((freelancer['email'] as String? ?? '').isNotEmpty) pw.Text(freelancer['email'] as String, style: const pw.TextStyle(fontSize: 9)),
                if ((freelancer['phone'] as String? ?? '').isNotEmpty) pw.Text(freelancer['phone'] as String, style: const pw.TextStyle(fontSize: 9)),
                if ((freelancer['address'] as String? ?? '').isNotEmpty) pw.Text(freelancer['address'] as String, style: const pw.TextStyle(fontSize: 9)),
              ]),
            ],
          ),
          pw.SizedBox(height: 28),
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: const pw.BoxDecoration(color: PdfColors.grey100),
            child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Text('BILL TO', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: PdfColors.grey700)),
                pw.SizedBox(height: 6),
                pw.Text(client['name'] as String? ?? 'Client', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
                if ((client['company'] as String? ?? '').isNotEmpty) pw.Text(client['company'] as String, style: const pw.TextStyle(fontSize: 9)),
                if ((client['email'] as String? ?? '').isNotEmpty) pw.Text(client['email'] as String, style: const pw.TextStyle(fontSize: 9)),
                if ((client['address'] as String? ?? '').isNotEmpty) pw.Text(client['address'] as String, style: const pw.TextStyle(fontSize: 9)),
              ])),
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
                _labelValue('Issue date', dateLabel(invoice.issueDate)),
                pw.SizedBox(height: 6),
                _labelValue('Due date', dateLabel(invoice.dueDate)),
                pw.SizedBox(height: 6),
                _labelValue('Status', invoice.status.toUpperCase()),
              ]),
            ]),
          ),
          pw.SizedBox(height: 22),
          pw.Table(
            border: pw.TableBorder(horizontalInside: const pw.BorderSide(color: PdfColors.grey300, width: .5), bottom: const pw.BorderSide(color: PdfColors.grey400, width: .7)),
            columnWidths: {
              0: const pw.FlexColumnWidth(4),
              1: const pw.FlexColumnWidth(1),
              2: const pw.FlexColumnWidth(1.7),
              3: const pw.FlexColumnWidth(1.7),
            },
            children: rows,
          ),
          pw.SizedBox(height: 16),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.SizedBox(
              width: 220,
              child: pw.Column(children: [
                _totalRow('Subtotal', money(invoice.subtotalMinor, invoice.currency)),
                _totalRow('Tax (${invoice.taxPercent.toStringAsFixed(2)}%)', money((invoice.subtotalMinor * invoice.taxPercent / 100).round(), invoice.currency)),
                _totalRow('Discount', '-${money(invoice.discountMinor, invoice.currency)}'),
                pw.Divider(color: PdfColors.grey500),
                _totalRow('TOTAL', money(invoice.totalMinor, invoice.currency), bold: true),
                _totalRow('Paid', money(invoice.amountPaidMinor, invoice.currency)),
                _totalRow('Balance due', money(invoice.balanceMinor, invoice.currency), bold: true),
              ]),
            ),
          ),
          if (invoice.notes.trim().isNotEmpty) ...[
            pw.SizedBox(height: 25),
            pw.Text('NOTES', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.grey700)),
            pw.SizedBox(height: 5),
            pw.Text(invoice.notes, style: const pw.TextStyle(fontSize: 9, lineSpacing: 3)),
          ],
          pw.SizedBox(height: 28),
          pw.Divider(color: PdfColors.grey300),
          pw.Center(child: pw.Text('Thank you for your business.', style: pw.TextStyle(fontSize: 9, color: PdfColors.grey700, fontStyle: pw.FontStyle.italic))),
        ],
      ),
    );
    return document.save();
  }

  pw.TableRow _tableRow(List<String> values, {bool header = false}) => pw.TableRow(
        decoration: header ? const pw.BoxDecoration(color: PdfColors.grey200) : null,
        children: values.asMap().entries.map((entry) => pw.Padding(
              padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 9),
              child: pw.Text(
                entry.value,
                textAlign: entry.key == 0 ? pw.TextAlign.left : pw.TextAlign.right,
                style: pw.TextStyle(fontSize: header ? 8 : 8.5, fontWeight: header ? pw.FontWeight.bold : pw.FontWeight.normal),
              ),
            )).toList(),
      );

  pw.Widget _labelValue(String label, String value) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Text(label.toUpperCase(), style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700)),
          pw.Text(value, style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
        ],
      );

  pw.Widget _totalRow(String label, String value, {bool bold = false}) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 3),
        child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Text(label, style: pw.TextStyle(fontSize: 9, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
          pw.Text(value, style: pw.TextStyle(fontSize: 9, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
        ]),
      );

  String _quantity(dynamic value) {
    if (value is num) return value.toStringAsFixed(value % 1 == 0 ? 0 : 2);
    return value?.toString() ?? '1';
  }
}
