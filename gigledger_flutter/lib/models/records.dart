import 'package:cloud_firestore/cloud_firestore.dart';

DateTime? readDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  return null;
}

class ClientRecord {
  const ClientRecord({
    required this.id,
    required this.name,
    this.company = '',
    this.email = '',
    this.phone = '',
    this.address = '',
    this.country = '',
    this.currency = 'USD',
    this.notes = '',
    this.createdAt,
  });

  final String id;
  final String name;
  final String company;
  final String email;
  final String phone;
  final String address;
  final String country;
  final String currency;
  final String notes;
  final DateTime? createdAt;

  factory ClientRecord.fromMap(String id, Map<String, dynamic> map) => ClientRecord(
        id: id,
        name: map['name'] as String? ?? '',
        company: map['company'] as String? ?? '',
        email: map['email'] as String? ?? '',
        phone: map['phone'] as String? ?? '',
        address: map['address'] as String? ?? '',
        country: map['country'] as String? ?? '',
        currency: map['currency'] as String? ?? 'USD',
        notes: map['notes'] as String? ?? '',
        createdAt: readDate(map['createdAt']),
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'company': company,
        'email': email,
        'phone': phone,
        'address': address,
        'country': country,
        'currency': currency,
        'notes': notes,
        'createdAt': createdAt ?? DateTime.now(),
      };
}

class ProjectRecord {
  const ProjectRecord({
    required this.id,
    required this.title,
    required this.clientId,
    this.description = '',
    this.budgetMinor = 0,
    this.hourlyRateMinor = 0,
    this.currency = 'USD',
    this.status = 'Planned',
    this.startDate,
    this.deadline,
    this.createdAt,
  });

  final String id;
  final String title;
  final String clientId;
  final String description;
  final int budgetMinor;
  final int hourlyRateMinor;
  final String currency;
  final String status;
  final DateTime? startDate;
  final DateTime? deadline;
  final DateTime? createdAt;

  factory ProjectRecord.fromMap(String id, Map<String, dynamic> map) => ProjectRecord(
        id: id,
        title: map['title'] as String? ?? '',
        clientId: map['clientId'] as String? ?? '',
        description: map['description'] as String? ?? '',
        budgetMinor: (map['budgetMinor'] as num?)?.toInt() ?? 0,
        hourlyRateMinor: (map['hourlyRateMinor'] as num?)?.toInt() ?? 0,
        currency: map['currency'] as String? ?? 'USD',
        status: map['status'] as String? ?? 'Planned',
        startDate: readDate(map['startDate']),
        deadline: readDate(map['deadline']),
        createdAt: readDate(map['createdAt']),
      );

  Map<String, dynamic> toMap() => {
        'title': title,
        'clientId': clientId,
        'description': description,
        'budgetMinor': budgetMinor,
        'hourlyRateMinor': hourlyRateMinor,
        'currency': currency,
        'status': status,
        'startDate': startDate,
        'deadline': deadline,
        'createdAt': createdAt ?? DateTime.now(),
      };
}

class TimeEntryRecord {
  const TimeEntryRecord({
    required this.id,
    required this.projectId,
    required this.description,
    required this.startAt,
    required this.endAt,
    required this.durationSeconds,
    required this.hourlyRateMinor,
    this.billable = true,
    this.invoiceId,
  });

  final String id;
  final String projectId;
  final String description;
  final DateTime startAt;
  final DateTime endAt;
  final int durationSeconds;
  final int hourlyRateMinor;
  final bool billable;
  final String? invoiceId;

  int get amountMinor => ((durationSeconds / 3600) * hourlyRateMinor).round();

  factory TimeEntryRecord.fromMap(String id, Map<String, dynamic> map) => TimeEntryRecord(
        id: id,
        projectId: map['projectId'] as String? ?? '',
        description: map['description'] as String? ?? '',
        startAt: readDate(map['startAt']) ?? DateTime.now(),
        endAt: readDate(map['endAt']) ?? DateTime.now(),
        durationSeconds: (map['durationSeconds'] as num?)?.toInt() ?? 0,
        hourlyRateMinor: (map['hourlyRateMinor'] as num?)?.toInt() ?? 0,
        billable: map['billable'] as bool? ?? true,
        invoiceId: map['invoiceId'] as String?,
      );

  Map<String, dynamic> toMap() => {
        'projectId': projectId,
        'description': description,
        'startAt': startAt,
        'endAt': endAt,
        'durationSeconds': durationSeconds,
        'hourlyRateMinor': hourlyRateMinor,
        'billable': billable,
        'invoiceId': invoiceId,
      };
}

class InvoiceRecord {
  const InvoiceRecord({
    required this.id,
    required this.number,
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
    this.timeEntryIds = const [],
    this.createdAt,
  });

  final String id;
  final String number;
  final Map<String, dynamic> clientSnapshot;
  final Map<String, dynamic> freelancerSnapshot;
  final String currency;
  final List<Map<String, dynamic>> items;
  final int subtotalMinor;
  final double taxPercent;
  final int discountMinor;
  final int totalMinor;
  final int amountPaidMinor;
  final DateTime issueDate;
  final DateTime dueDate;
  final String status;
  final String notes;
  final List<String> timeEntryIds;
  final DateTime? createdAt;

  int get balanceMinor => (totalMinor - amountPaidMinor).clamp(0, totalMinor).toInt();

  factory InvoiceRecord.fromMap(String id, Map<String, dynamic> map) => InvoiceRecord(
        id: id,
        number: map['number'] as String? ?? 'INV-0000',
        clientSnapshot: Map<String, dynamic>.from(map['clientSnapshot'] as Map? ?? {}),
        freelancerSnapshot: Map<String, dynamic>.from(map['freelancerSnapshot'] as Map? ?? {}),
        currency: map['currency'] as String? ?? 'USD',
        items: (map['items'] as List? ?? [])
            .map((item) => Map<String, dynamic>.from(item as Map))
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
        timeEntryIds: List<String>.from(map['timeEntryIds'] as List? ?? []),
        createdAt: readDate(map['createdAt']),
      );

  Map<String, dynamic> toMap() => {
        'number': number,
        'clientSnapshot': clientSnapshot,
        'freelancerSnapshot': freelancerSnapshot,
        'currency': currency,
        'items': items,
        'subtotalMinor': subtotalMinor,
        'taxPercent': taxPercent,
        'discountMinor': discountMinor,
        'totalMinor': totalMinor,
        'amountPaidMinor': amountPaidMinor,
        'issueDate': issueDate,
        'dueDate': dueDate,
        'status': status,
        'notes': notes,
        'timeEntryIds': timeEntryIds,
        'createdAt': createdAt ?? DateTime.now(),
      };
}
