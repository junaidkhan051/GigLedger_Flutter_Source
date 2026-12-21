import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../core/utils/formatters.dart';
import '../models/invoice_model.dart';

class PdfService {
  Future<Uint8List> buildInvoice(
    InvoiceModel invoice, {
    String dateFormat = 'dd MMM yyyy',
  }) async {
    final document = pw.Document();
    final freelancer = invoice.freelancerSnapshot;
    final client = invoice.clientSnapshot;

    final businessName = (freelancer['businessName'] as String?)?.trim().isNotEmpty == true
        ? (freelancer['businessName'] as String).trim()
        : ((freelancer['fullName'] as String?) ??
            (freelancer['name'] as String?) ??
            'Freelancer');

    final initials = _initials(businessName);
    final taxCalc = calculateInvoiceTotals(
      subtotalMinor: invoice.subtotalMinor,
      taxPercent: invoice.taxPercent,
      discountMinor: invoice.discountMinor,
    );

    final navy = PdfColor.fromHex('#172554');
    final teal = PdfColor.fromHex('#0F9D8A');
    final slate = PdfColor.fromHex('#475569');
    final lightBg = PdfColor.fromHex('#F8FAFC');
    final border = PdfColor.fromHex('#E2E8F0');

    final rows = <pw.TableRow>[
      _tableRow(
        ['Description', 'Qty / Hrs', 'Rate', 'Amount'],
        header: true,
        headerBg: navy,
      ),
      ...invoice.items.map(
        (item) => _tableRow([
          item.description,
          _quantity(item.quantity),
          money(item.rateMinor, invoice.currency),
          money(item.amountMinor, invoice.currency),
        ]),
      ),
    ];

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (context) => [
          // Header with Business Logo Placeholder & Freelancer Details
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Container(
                    width: 48,
                    height: 48,
                    decoration: pw.BoxDecoration(
                      color: navy,
                      borderRadius: pw.BorderRadius.circular(10),
                    ),
                    alignment: pw.Alignment.center,
                    child: pw.Text(
                      initials,
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                  pw.SizedBox(width: 14),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        businessName,
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                          color: navy,
                        ),
                      ),
                      if ((freelancer['email'] as String? ?? '').isNotEmpty)
                        pw.Text(
                          freelancer['email'] as String,
                          style: pw.TextStyle(fontSize: 9, color: slate),
                        ),
                      if ((freelancer['phone'] as String? ?? '').isNotEmpty)
                        pw.Text(
                          freelancer['phone'] as String,
                          style: pw.TextStyle(fontSize: 9, color: slate),
                        ),
                      if ((freelancer['address'] as String? ?? '').isNotEmpty)
                        pw.Text(
                          freelancer['address'] as String,
                          style: pw.TextStyle(fontSize: 9, color: slate),
                        ),
                    ],
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'INVOICE',
                    style: pw.TextStyle(
                      fontSize: 26,
                      fontWeight: pw.FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    invoice.number,
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                      color: teal,
                    ),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 24),

          // Client & Invoice Info Card
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: lightBg,
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: border),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'BILL TO',
                        style: pw.TextStyle(
                          fontSize: 8,
                          fontWeight: pw.FontWeight.bold,
                          color: slate,
                        ),
                      ),
                      pw.SizedBox(height: 5),
                      pw.Text(
                        client['name'] as String? ?? 'Client',
                        style: pw.TextStyle(
                          fontSize: 12,
                          fontWeight: pw.FontWeight.bold,
                          color: navy,
                        ),
                      ),
                      if ((client['company'] as String? ?? '').isNotEmpty)
                        pw.Text(
                          client['company'] as String,
                          style: pw.TextStyle(fontSize: 9.5, color: slate),
                        ),
                      if ((client['email'] as String? ?? '').isNotEmpty)
                        pw.Text(
                          client['email'] as String,
                          style: pw.TextStyle(fontSize: 9, color: slate),
                        ),
                      if ((client['address'] as String? ?? '').isNotEmpty)
                        pw.Text(
                          client['address'] as String,
                          style: pw.TextStyle(fontSize: 9, color: slate),
                        ),
                    ],
                  ),
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    _labelValue('Issue Date', dateLabel(invoice.issueDate, dateFormat), slate),
                    pw.SizedBox(height: 6),
                    _labelValue('Due Date', dateLabel(invoice.dueDate, dateFormat), slate),
                    pw.SizedBox(height: 6),
                    _labelValue('Status', invoice.effectiveStatus.toUpperCase(), teal),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),

          // Itemized Table
          pw.Table(
            border: pw.TableBorder(
              horizontalInside: pw.BorderSide(color: border, width: 0.6),
              bottom: pw.BorderSide(color: border, width: 1),
            ),
            columnWidths: const {
              0: pw.FlexColumnWidth(4.2),
              1: pw.FlexColumnWidth(1.1),
              2: pw.FlexColumnWidth(1.6),
              3: pw.FlexColumnWidth(1.7),
            },
            children: rows,
          ),
          pw.SizedBox(height: 18),

          // Totals
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.SizedBox(
              width: 230,
              child: pw.Column(
                children: [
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
                  pw.Divider(color: border, height: 14),
                  _totalRow(
                    'Total',
                    money(invoice.totalMinor, invoice.currency),
                    bold: true,
                    color: navy,
                  ),
                  _totalRow(
                    'Amount Paid',
                    money(invoice.amountPaidMinor, invoice.currency),
                  ),
                  pw.Container(
                    margin: const pw.EdgeInsets.only(top: 4),
                    padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: pw.BoxDecoration(
                      color: lightBg,
                      borderRadius: pw.BorderRadius.circular(6),
                    ),
                    child: _totalRow(
                      'Balance Due',
                      money(invoice.balanceMinor, invoice.currency),
                      bold: true,
                      color: teal,
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (invoice.paymentInstructions.trim().isNotEmpty) ...[
            pw.SizedBox(height: 22),
            pw.Text(
              'PAYMENT INSTRUCTIONS',
              style: pw.TextStyle(
                fontSize: 8.5,
                fontWeight: pw.FontWeight.bold,
                color: navy,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              invoice.paymentInstructions.trim(),
              style: pw.TextStyle(fontSize: 9, color: slate, lineSpacing: 3),
            ),
          ],

          if (invoice.notes.trim().isNotEmpty) ...[
            pw.SizedBox(height: 16),
            pw.Text(
              'NOTES',
              style: pw.TextStyle(
                fontSize: 8.5,
                fontWeight: pw.FontWeight.bold,
                color: navy,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              invoice.notes.trim(),
              style: pw.TextStyle(fontSize: 9, color: slate, lineSpacing: 3),
            ),
          ],

          pw.SizedBox(height: 28),
          pw.Divider(color: border),
          pw.SizedBox(height: 6),
          pw.Center(
            child: pw.Text(
              'Thank you for your business.',
              style: pw.TextStyle(
                fontSize: 9.5,
                color: slate,
                fontStyle: pw.FontStyle.italic,
              ),
            ),
          ),
        ],
      ),
    );

    return document.save();
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'GL';
    if (parts.length == 1) return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  pw.TableRow _tableRow(
    List<String> values, {
    bool header = false,
    PdfColor? headerBg,
  }) =>
      pw.TableRow(
        decoration: header
            ? pw.BoxDecoration(
                color: headerBg ?? PdfColors.grey200,
                borderRadius: const pw.BorderRadius.vertical(top: pw.Radius.circular(4)),
              )
            : null,
        children: values.asMap().entries.map((entry) {
          return pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 9),
            child: pw.Text(
              entry.value,
              textAlign: entry.key == 0 ? pw.TextAlign.left : pw.TextAlign.right,
              style: pw.TextStyle(
                fontSize: header ? 8.5 : 9,
                fontWeight: header ? pw.FontWeight.bold : pw.FontWeight.normal,
                color: header ? PdfColors.white : PdfColors.black,
              ),
            ),
          );
        }).toList(),
      );

  pw.Widget _labelValue(String label, String value, PdfColor accent) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Text(
            label.toUpperCase(),
            style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 9.5,
              fontWeight: pw.FontWeight.bold,
              color: accent,
            ),
          ),
        ],
      );

  pw.Widget _totalRow(
    String label,
    String value, {
    bool bold = false,
    PdfColor? color,
  }) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 3),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: 9.5,
                fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                color: color,
              ),
            ),
            pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 9.5,
                fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                color: color,
              ),
            ),
          ],
        ),
      );

  String _quantity(double value) =>
      value.toStringAsFixed(value % 1 == 0 ? 0 : 2);
}

