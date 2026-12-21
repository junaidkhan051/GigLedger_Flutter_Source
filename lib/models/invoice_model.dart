import 'package:cloud_firestore/cloud_firestore.dart';
import 'user_model.dart';

class InvoiceLineItem {
  const InvoiceLineItem({
    required this.description,
    required this.quantity,
    required this.rateMinor,
    required this.amountMinor,
    this.timeEntryId,
  });

  final String description;
  final double quantity;
  final int rateMinor;
  final int amountMinor;
  final String? timeEntryId;

  factory InvoiceLineItem.fromMap(Map<String, dynamic> map) => InvoiceLineItem(
        description: map['description'] as String? ?? 'Service',
        quantity: (map['quantity'] as num?)?.toDouble() ?? 1,
        rateMinor: (map['rateMinor'] as num?)?.toInt() ?? 0,
        amountMinor: (map['amountMinor'] as num?)?.toInt() ?? 0,
        timeEntryId: map['timeEntryId'] as String?,
      );

  Map<String, dynamic> toMap() => {
        'description': description,
        'quantity': quantity,
        'rateMinor': rateMinor,
        'amountMinor': amountMinor,
        if (timeEntryId != null) 'timeEntryId': timeEntryId,
      };
}

class InvoiceModel {
  const InvoiceModel({
    required this.id,
    required this.number,
    required this.clientId,
    this.projectId,
    required this.clientSnapshot,
    required this.freelancerSnapshot,
    required this.currency,
    required this.items,
    required this.subtotalMinor,
    required this.taxPercent,
    required this.discountMinor,
    required this.totalMinor,
    required this.amountPaidMinor,
    required this.issueDate,
    required this.dueDate,
    required this.status,
    this.notes = '',
    this.paymentInstructions = '',
    this.timeEntryIds = const [],
    this.createdAt,
  });

  final String id;
  final String number;
  final String clientId;
  final String? projectId;
  final Map<String, dynamic> clientSnapshot;
  final Map<String, dynamic> freelancerSnapshot;
  final String currency;
  final List<InvoiceLineItem> items;
  final int subtotalMinor;
  final double taxPercent;
  final int discountMinor;
  final int totalMinor;
  final int amountPaidMinor;
  final DateTime issueDate;
  final DateTime dueDate;
  final String status;
  final String notes;
  final String paymentInstructions;
  final List<String> timeEntryIds;
  final DateTime? createdAt;

  int get balanceMinor =>
      (totalMinor - amountPaidMinor).clamp(0, totalMinor).toInt();

  bool get isOverdue =>
      balanceMinor > 0 &&
      status != 'Draft' &&
      status != 'Paid' &&
      dueDate.isBefore(DateTime(
        DateTime.now().year,
        DateTime.now().month,
        DateTime.now().day,
      ));

  String get effectiveStatus {
    if (isOverdue) return 'Overdue';
    return status;
  }

  String get clientName => clientSnapshot['name'] as String? ?? 'Client';

  factory InvoiceModel.fromMap(String id, Map<String, dynamic> map) {
    final clientSnap =
        Map<String, dynamic>.from(map['clientSnapshot'] as Map? ?? {});
    return InvoiceModel(
      id: id,
      number: map['number'] as String? ?? 'INV-0000',
      clientId: (map['clientId'] as String?) ??
          (clientSnap['id'] as String?) ??
          '',
      projectId: map['projectId'] as String?,
      clientSnapshot: clientSnap,
      freelancerSnapshot:
          Map<String, dynamic>.from(map['freelancerSnapshot'] as Map? ?? {}),
      currency: map['currency'] as String? ?? 'USD',
      items: (map['items'] as List? ?? [])
          .map((item) =>
              InvoiceLineItem.fromMap(Map<String, dynamic>.from(item as Map)))
          .toList(),
      subtotalMinor: (map['subtotalMinor'] as num?)?.toInt() ?? 0,
      taxPercent: (map['taxPercent'] as num?)?.toDouble() ?? 0,
      discountMinor: (map['discountMinor'] as num?)?.toInt() ?? 0,
      totalMinor: (map['totalMinor'] as num?)?.toInt() ?? 0,
      amountPaidMinor: (map['amountPaidMinor'] as num?)?.toInt() ?? 0,
      issueDate: readDate(map['issueDate']) ?? DateTime.now(),
      dueDate: readDate(map['dueDate']) ?? DateTime.now(),
      status: map['status'] as String? ?? 'Draft',
      notes: map['notes'] as String? ?? '',
      paymentInstructions: map['paymentInstructions'] as String? ?? '',
      timeEntryIds: List<String>.from(map['timeEntryIds'] as List? ?? []),
      createdAt: readDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'number': number,
        'clientId': clientId,
        'projectId': projectId,
        'clientSnapshot': clientSnapshot,
        'freelancerSnapshot': freelancerSnapshot,
        'currency': currency,
        'items': items.map((e) => e.toMap()).toList(),
        'subtotalMinor': subtotalMinor,
        'taxPercent': taxPercent,
        'discountMinor': discountMinor,
        'totalMinor': totalMinor,
        'amountPaidMinor': amountPaidMinor,
        'issueDate': Timestamp.fromDate(issueDate),
        'dueDate': Timestamp.fromDate(dueDate),
        'status': status,
        'notes': notes,
        'paymentInstructions': paymentInstructions,
        'timeEntryIds': timeEntryIds,
        'createdAt': createdAt != null
            ? Timestamp.fromDate(createdAt!)
            : FieldValue.serverTimestamp(),
      };
}

