import 'package:cloud_firestore/cloud_firestore.dart';
import 'user_model.dart';

class ProjectModel {
  const ProjectModel({
    required this.id,
    required this.title,
    required this.clientId,
    this.description = '',
    this.budgetMinor = 0,
    this.hourlyRateMinor = 0,
    this.currency = 'USD',
    this.status = 'Planned',
    this.notes = '',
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
  final String notes;
  final DateTime? startDate;
  final DateTime? deadline;
  final DateTime? createdAt;

  factory ProjectModel.fromMap(String id, Map<String, dynamic> map) => ProjectModel(
        id: id,
        title: map['title'] as String? ?? '',
        clientId: map['clientId'] as String? ?? '',
        description: map['description'] as String? ?? '',
        budgetMinor: (map['budgetMinor'] as num?)?.toInt() ?? 0,
        hourlyRateMinor: (map['hourlyRateMinor'] as num?)?.toInt() ?? 0,
        currency: map['currency'] as String? ?? 'USD',
        status: map['status'] as String? ?? 'Planned',
        notes: map['notes'] as String? ?? '',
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
        'notes': notes,
        'startDate': startDate != null ? Timestamp.fromDate(startDate!) : null,
        'deadline': deadline != null ? Timestamp.fromDate(deadline!) : null,
        'createdAt': createdAt != null
            ? Timestamp.fromDate(createdAt!)
            : FieldValue.serverTimestamp(),
      };
}

