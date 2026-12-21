import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/invoice_model.dart';
import '../repositories/invoice_repository.dart';

class InvoiceProvider extends ChangeNotifier {
  InvoiceProvider({InvoiceRepository? repository})
      : _repo = repository ?? InvoiceRepository();

  final InvoiceRepository _repo;
  StreamSubscription<List<InvoiceModel>>? _sub;

  List<InvoiceModel> _invoices = [];
  bool _loading = false;
  String? _error;
  String? _activeUid;

  List<InvoiceModel> get invoices => _invoices;
  bool get loading => _loading;
  String? get error => _error;

  InvoiceModel? byId(String id) {
    for (final inv in _invoices) {
      if (inv.id == id) return inv;
    }
    return null;
  }

  List<InvoiceModel> forClient(String clientId) =>
      _invoices.where((inv) => inv.clientId == clientId).toList();

  List<InvoiceModel> forProject(String projectId) =>
      _invoices.where((inv) => inv.projectId == projectId).toList();

  void syncUser(String? uid) {
    if (_activeUid == uid) return;
    _activeUid = uid;
    _sub?.cancel();
    if (uid == null) {
      _invoices = [];
      _loading = false;
      _error = null;
      notifyListeners();
      return;
    }

    _loading = true;
    _error = null;
    notifyListeners();

    _sub = _repo.watchInvoices().listen(
      (data) {
        _invoices = data;
        _loading = false;
        _error = null;
        notifyListeners();
      },
      onError: (e) {
        _loading = false;
        _error = e.toString();
        notifyListeners();
      },
    );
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
  }) =>
      _repo.createInvoice(
        clientId: clientId,
        projectId: projectId,
        clientSnapshot: clientSnapshot,
        freelancerSnapshot: freelancerSnapshot,
        currency: currency,
        items: items,
        subtotalMinor: subtotalMinor,
        taxPercent: taxPercent,
        discountMinor: discountMinor,
        totalMinor: totalMinor,
        issueDate: issueDate,
        dueDate: dueDate,
        status: status,
        notes: notes,
        paymentInstructions: paymentInstructions,
        invoicePrefix: invoicePrefix,
        timeEntryIds: timeEntryIds,
      );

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
  }) =>
      _repo.updateDraftInvoice(
        existing: existing,
        items: items,
        subtotalMinor: subtotalMinor,
        taxPercent: taxPercent,
        discountMinor: discountMinor,
        totalMinor: totalMinor,
        issueDate: issueDate,
        dueDate: dueDate,
        status: status,
        notes: notes,
        paymentInstructions: paymentInstructions,
      );

  Future<void> deleteDraftInvoice(InvoiceModel invoice) =>
      _repo.deleteDraftInvoice(invoice);

  Future<void> updateStatus(String invoiceId, String status) =>
      _repo.updateStatus(invoiceId, status);

  Future<void> recordPayment({
    required String invoiceId,
    required int amountMinor,
    required DateTime paidAt,
    String method = 'Bank Transfer',
    String reference = '',
    String notes = '',
  }) =>
      _repo.recordPayment(
        invoiceId: invoiceId,
        amountMinor: amountMinor,
        paidAt: paidAt,
        method: method,
        reference: reference,
        notes: notes,
      );

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

