import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:gigledger/core/utils/formatters.dart';
import 'package:gigledger/models/invoice_model.dart';
import 'package:gigledger/models/time_entry_model.dart';
import 'package:gigledger/services/pdf_service.dart';

void main() {
  group('Financial & Formatter Utilities', () {
    test('moneyToMinor parses decimals without floating-point drift', () {
      expect(moneyToMinor('19.99'), 1999);
      expect(moneyToMinor('1,250.50'), 125050);
      expect(moneyToMinor('0.01'), 1);
      expect(moneyToMinor('100'), 10000);
      expect(moneyToMinor(''), 0);
    });

    test('money formats minor units with currency', () {
      expect(money(125050, 'USD'), 'USD 1,250.50');
      expect(money(0, 'PKR'), 'PKR 0.00');
      expect(money(-500, 'EUR'), '-EUR 5.00');
    });

    test('calculateInvoiceTotals computes tax and discount accurately', () {
      final result = calculateInvoiceTotals(
        subtotalMinor: 100000, // 1000.00
        taxPercent: 10.0,
        discountMinor: 5000, // 50.00
      );
      expect(result.taxMinor, 10000);
      expect(result.totalMinor, 105000);

      // Never returns negative total
      final clamped = calculateInvoiceTotals(
        subtotalMinor: 1000,
        taxPercent: 0,
        discountMinor: 5000,
      );
      expect(clamped.totalMinor, 0);
    });

    test('isValidEmail validates emails', () {
      expect(isValidEmail('freelancer@example.com'), isTrue);
      expect(isValidEmail('invalid-email'), isFalse);
      expect(isValidEmail(''), isFalse);
    });
  });

  group('Time Tracking Models', () {
    test('TimeEntryModel computes billable amountMinor', () {
      final now = DateTime.now();
      final billableEntry = TimeEntryModel(
        id: 't1',
        projectId: 'p1',
        description: 'API integration',
        startAt: now.subtract(const Duration(minutes: 90)),
        endAt: now,
        durationSeconds: 5400, // 1.5 hours
        hourlyRateMinor: 10000, // 100.00/hr
        billable: true,
      );
      expect(billableEntry.amountMinor, 15000);

      final nonBillable = TimeEntryModel(
        id: 't2',
        projectId: 'p1',
        description: 'Internal meeting',
        startAt: now.subtract(const Duration(hours: 1)),
        endAt: now,
        durationSeconds: 3600,
        hourlyRateMinor: 10000,
        billable: false,
      );
      expect(nonBillable.amountMinor, 0);
    });

    test('ActiveTimerModel calculates elapsed time when running and paused', () {
      final started = DateTime.now().subtract(const Duration(seconds: 45));
      final running = ActiveTimerModel(
        projectId: 'p1',
        description: 'Design',
        startedAt: started,
        hourlyRateMinor: 5000,
        currency: 'USD',
        accumulatedSeconds: 15,
        isPaused: false,
      );
      expect(running.elapsedSeconds(), greaterThanOrEqualTo(59));

      final paused = ActiveTimerModel(
        projectId: 'p1',
        description: 'Design',
        startedAt: started,
        hourlyRateMinor: 5000,
        currency: 'USD',
        accumulatedSeconds: 120,
        isPaused: true,
      );
      expect(paused.elapsedSeconds(), 120);
    });
  });

  group('Invoice & PDF Generation', () {
    test('InvoiceModel tracks balance and overdue status', () {
      final pastDue = DateTime.now().subtract(const Duration(days: 3));
      final overdueInv = InvoiceModel(
        id: 'i1',
        number: 'INV-2026-0001',
        clientId: 'c1',
        clientSnapshot: const {'name': 'Acme Corp'},
        freelancerSnapshot: const {'fullName': 'Alex'},
        currency: 'USD',
        items: const [
          InvoiceLineItem(
            description: 'Development',
            quantity: 10,
            rateMinor: 10000,
            amountMinor: 100000,
          ),
        ],
        subtotalMinor: 100000,
        taxPercent: 0,
        discountMinor: 0,
        totalMinor: 100000,
        amountPaidMinor: 25000,
        issueDate: pastDue.subtract(const Duration(days: 14)),
        dueDate: pastDue,
        status: 'Partially Paid',
      );
      expect(overdueInv.balanceMinor, 75000);
      expect(overdueInv.isOverdue, isTrue);
      expect(overdueInv.effectiveStatus, 'Overdue');
    });

    test('PdfService generates valid PDF bytes', () async {
      final now = DateTime.now();
      final invoice = InvoiceModel(
        id: 'i2',
        number: 'INV-2026-0002',
        clientId: 'c1',
        clientSnapshot: const {
          'name': 'Sarah Connor',
          'company': 'Cyberdyne',
          'email': 'sarah@example.com',
          'address': '123 Tech Ave',
        },
        freelancerSnapshot: const {
          'fullName': 'John Doe',
          'businessName': 'Doe Studio',
          'email': 'john@doestudio.dev',
          'phone': '+1 555 0100',
          'address': '456 Creative Blvd',
        },
        currency: 'USD',
        items: const [
          InvoiceLineItem(
            description: 'Flutter App Development',
            quantity: 12.5,
            rateMinor: 8000,
            amountMinor: 100000,
          ),
        ],
        subtotalMinor: 100000,
        taxPercent: 5,
        discountMinor: 2000,
        totalMinor: 103000,
        amountPaidMinor: 50000,
        issueDate: now,
        dueDate: now.add(const Duration(days: 14)),
        status: 'Partially Paid',
        notes: 'Thank you for working with us.',
        paymentInstructions: 'Wire transfer to IBAN XX0000',
      );

      final bytes = await PdfService().buildInvoice(invoice);
      expect(bytes, isNotEmpty);
      expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    });
  });
}

