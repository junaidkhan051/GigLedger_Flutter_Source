import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/invoice_model.dart';
import '../services/firestore_service.dart';

class InvoiceRepository {
  InvoiceRepository({FirestoreService? firestoreService})
      : _fs = firestoreService ?? FirestoreService();

  final FirestoreService _fs;

  Stream<List<InvoiceModel>> watchInvoices({int limit = 150}) {
    return _fs.invoices
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => InvoiceModel.fromMap(doc.id, doc.data()))
            .toList());
  }

  Future<String> createInvoice({
    required String clientId,
    String? projectId,
    required Map<String, dynamic> clientSnapshot,
    required Map<String, dynamic> freelancerSnapshot,
    required String currency,
    required List<InvoiceLineItem> items,
    required int subtotalMinor,
    required double taxPercent,
    required int discountMinor,
    required int totalMinor,
    required DateTime issueDate,
    required DateTime dueDate,
    required String status,
    required String notes,
    required String paymentInstructions,
    String invoicePrefix = 'INV',
    List<String> timeEntryIds = const [],
  }) async {
    if (items.isEmpty) {
      throw ArgumentError('Invoice must have at least one line item.');
    }
    if (totalMinor < 0) {
      throw ArgumentError('Invoice total cannot be negative.');
    }

    final invoiceRef = _fs.invoices.doc();
    final year = issueDate.year;
    final counterKey = 'invoice_$year';
    final counterRef = _fs.countersRef;
    final cleanPrefix = invoicePrefix.trim().isEmpty ? 'INV' : invoicePrefix.trim().toUpperCase();

    try {
      await _fs.db.runTransaction<String>((tx) async {
        final counterSnap = await tx.get(counterRef);
        final counterData = counterSnap.exists ? counterSnap.data() : null;
        final currentNumber = (counterData?[counterKey] as num?)?.toInt() ?? 0;
        final nextNumber = currentNumber + 1;

        final entryRefs = timeEntryIds.map((id) => _fs.timeEntries.doc(id)).toList();
        final entrySnaps = <DocumentSnapshot<Map<String, dynamic>>>[];
        for (final ref in entryRefs) {
          entrySnaps.add(await tx.get(ref));
        }

        for (final snap in entrySnaps) {
          if (!snap.exists) {
            throw StateError('A selected time entry no longer exists.');
          }
          final existingInvoiceId = snap.data()?['invoiceId'] as String?;
          if (existingInvoiceId != null && existingInvoiceId.isNotEmpty) {
            throw StateError('A selected time entry has already been invoiced.');
          }
        }

        final invoiceNumber = '$cleanPrefix-$year-${nextNumber.toString().padLeft(4, '0')}';

        if (counterSnap.exists) {
          tx.update(counterRef, {counterKey: nextNumber});
        } else {
          tx.set(counterRef, {counterKey: nextNumber});
        }

        tx.set(invoiceRef, {
          'number': invoiceNumber,
          'clientId': clientId,
          'projectId': projectId,
          'clientSnapshot': Map<String, dynamic>.from(clientSnapshot),
          'freelancerSnapshot': Map<String, dynamic>.from(freelancerSnapshot),
          'currency': currency,
          'items': items.map((e) => e.toMap()).toList(),
          'subtotalMinor': subtotalMinor,
          'taxPercent': taxPercent,
          'discountMinor': discountMinor,
          'totalMinor': totalMinor,
          'amountPaidMinor': 0,
          'issueDate': Timestamp.fromDate(issueDate),
          'dueDate': Timestamp.fromDate(dueDate),
          'status': status,
          'notes': notes,
          'paymentInstructions': paymentInstructions,
          'timeEntryIds': List<String>.from(timeEntryIds),
          'createdAt': FieldValue.serverTimestamp(),
        });

        for (final ref in entryRefs) {
          tx.update(ref, {'invoiceId': invoiceRef.id});
        }

        return invoiceRef.id;
      });
    } catch (e) {
      if (!e.toString().contains('converted Future')) rethrow;
      // Fallback for Flutter Web cloud_firestore_web JS-interop transaction bug
      final counterSnap = await counterRef.get();
      final counterData = counterSnap.exists ? counterSnap.data() : null;
      final currentNumber = (counterData?[counterKey] as num?)?.toInt() ?? 0;
      final nextNumber = currentNumber + 1;

      final entryRefs = timeEntryIds.map((id) => _fs.timeEntries.doc(id)).toList();
      for (final ref in entryRefs) {
        final snap = await ref.get();
        if (!snap.exists) {
          throw StateError('A selected time entry no longer exists.');
        }
        final existingInvoiceId = snap.data()?['invoiceId'] as String?;
        if (existingInvoiceId != null && existingInvoiceId.isNotEmpty) {
          throw StateError('A selected time entry has already been invoiced.');
        }
      }

      final invoiceNumber = '$cleanPrefix-$year-${nextNumber.toString().padLeft(4, '0')}';
      final batch = _fs.db.batch();
      if (counterSnap.exists) {
        batch.update(counterRef, {counterKey: nextNumber});
      } else {
        batch.set(counterRef, {counterKey: nextNumber});
      }
      batch.set(invoiceRef, {
        'number': invoiceNumber,
        'clientId': clientId,
        'projectId': projectId,
        'clientSnapshot': Map<String, dynamic>.from(clientSnapshot),
        'freelancerSnapshot': Map<String, dynamic>.from(freelancerSnapshot),
        'currency': currency,
        'items': items.map((e) => e.toMap()).toList(),
        'subtotalMinor': subtotalMinor,
        'taxPercent': taxPercent,
        'discountMinor': discountMinor,
        'totalMinor': totalMinor,
        'amountPaidMinor': 0,
        'issueDate': Timestamp.fromDate(issueDate),
        'dueDate': Timestamp.fromDate(dueDate),
        'status': status,
        'notes': notes,
        'paymentInstructions': paymentInstructions,
        'timeEntryIds': List<String>.from(timeEntryIds),
        'createdAt': FieldValue.serverTimestamp(),
      });
      for (final ref in entryRefs) {
        batch.update(ref, {'invoiceId': invoiceRef.id});
      }
      await batch.commit();
    }

    return invoiceRef.id;
  }

  Future<void> updateDraftInvoice({
    required InvoiceModel existing,
    required List<InvoiceLineItem> items,
    required int subtotalMinor,
    required double taxPercent,
    required int discountMinor,
    required int totalMinor,
    required DateTime issueDate,
    required DateTime dueDate,
    required String status,
    required String notes,
    required String paymentInstructions,
  }) async {
    if (existing.status != 'Draft') {
      throw StateError('Only draft invoices can be edited.');
    }
    if (items.isEmpty) {
      throw ArgumentError('Invoice must have at least one line item.');
    }
    if (totalMinor < 0) {
      throw ArgumentError('Invoice total cannot be negative.');
    }
    await _fs.invoices.doc(existing.id).update({
      'items': items.map((e) => e.toMap()).toList(),
      'subtotalMinor': subtotalMinor,
      'taxPercent': taxPercent,
      'discountMinor': discountMinor,
      'totalMinor': totalMinor,
      'issueDate': Timestamp.fromDate(issueDate),
      'dueDate': Timestamp.fromDate(dueDate),
      'status': status,
      'notes': notes,
      'paymentInstructions': paymentInstructions,
    });
  }

  Future<void> deleteDraftInvoice(InvoiceModel invoice) async {
    if (invoice.status != 'Draft') {
      throw StateError('Only draft invoices can be deleted.');
    }
    final invoiceRef = _fs.invoices.doc(invoice.id);
    await _fs.db.runTransaction((tx) async {
      final snap = await tx.get(invoiceRef);
      if (!snap.exists) return;
      final entryIds = List<String>.from(snap.data()?['timeEntryIds'] as List? ?? []);
      for (final entryId in entryIds) {
        tx.update(_fs.timeEntries.doc(entryId), {'invoiceId': null});
      }
      tx.delete(invoiceRef);
    });
  }

  Future<void> updateStatus(String invoiceId, String status) async {
    await _fs.invoices.doc(invoiceId).update({'status': status});
  }

  Future<void> recordPayment({
    required String invoiceId,
    required int amountMinor,
    required DateTime paidAt,
    String method = 'Bank Transfer',
    String reference = '',
    String notes = '',
  }) async {
    if (amountMinor <= 0) {
      throw ArgumentError('Payment amount must be greater than zero.');
    }

    final invoiceRef = _fs.invoices.doc(invoiceId);
    final paymentRef = _fs.payments.doc();

    await _fs.db.runTransaction((tx) async {
      final snap = await tx.get(invoiceRef);
      if (!snap.exists || snap.data() == null) {
        throw StateError('Invoice not found.');
      }
      final data = snap.data()!;
      final totalMinor = (data['totalMinor'] as num?)?.toInt() ?? 0;
      final previousPaid = (data['amountPaidMinor'] as num?)?.toInt() ?? 0;
      final remaining = totalMinor - previousPaid;

      if (remaining <= 0) {
        throw StateError('This invoice is already fully paid.');
      }
      if (amountMinor > remaining) {
        throw ArgumentError('Payment cannot exceed the remaining balance.');
      }

      final newPaid = previousPaid + amountMinor;
      final newStatus = newPaid >= totalMinor ? 'Paid' : 'Partially Paid';

      tx.update(invoiceRef, {
        'amountPaidMinor': newPaid,
        'status': newStatus,
      });

      tx.set(paymentRef, {
        'invoiceId': invoiceId,
        'clientId': data['clientId'] ?? '',
        'amountMinor': amountMinor,
        'currency': data['currency'] ?? 'USD',
        'paidAt': Timestamp.fromDate(paidAt),
        'method': method,
        'reference': reference.trim(),
        'notes': notes.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }
}

