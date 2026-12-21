import 'package:cloud_firestore/cloud_firestore.dart';
import 'user_model.dart';

enum ClientCategory {
  agency('Agency'),
  startup('Startup'),
  enterprise('Enterprise'),
  individual('Individual'),
  nonProfit('Non-Profit'),
  other('Other');

  const ClientCategory(this.label);
  final String label;

  static ClientCategory fromValue(String? value) {
    if (value == null) return ClientCategory.individual;
    for (final cat in ClientCategory.values) {
      if (cat.label.toLowerCase() == value.trim().toLowerCase() ||
          cat.name.toLowerCase() == value.trim().toLowerCase()) {
        return cat;
      }
    }
    return ClientCategory.other;
  }
}

class ClientModel {
  const ClientModel({
    required this.id,
    required this.clientName,
    required this.companyName,
    required this.email,
    required this.phone,
    required this.hourlyRate,
    required this.category,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
    this.address = '',
    this.country = '',
    this.currency = 'USD',
    this.notes = '',
  });

  final String id;
  final String clientName;
  final String companyName;
  final String email;
  final String phone;
  final double hourlyRate;
  final ClientCategory category;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  // Additional GigLedger fields preserved for invoice/project compatibility.
  final String address;
  final String country;
  final String currency;
  final String notes;

  // Compatibility aliases for existing GigLedger modules.
  String get name => clientName;
  String get company => companyName;

  Map<String, dynamic> toClientSnapshot() => {
        'id': id,
        'name': clientName,
        'clientName': clientName,
        'company': companyName,
        'companyName': companyName,
        'email': email,
        'phone': phone,
        'address': address,
        'country': country,
      };

  factory ClientModel.fromMap(String id, Map<String, dynamic> map) {
    final rawName = (map['clientName'] as String?) ?? (map['name'] as String?) ?? '';
    final rawCompany =
        (map['companyName'] as String?) ?? (map['company'] as String?) ?? '';
    return ClientModel(
      id: id,
      clientName: rawName,
      companyName: rawCompany,
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      hourlyRate: (map['hourlyRate'] as num?)?.toDouble() ?? 0.0,
      category: ClientCategory.fromValue(map['category'] as String?),
      isActive: map['isActive'] as bool? ?? true,
      createdAt: readDate(map['createdAt']),
      updatedAt: readDate(map['updatedAt']),
      address: map['address'] as String? ?? '',
      country: map['country'] as String? ?? '',
      currency: map['currency'] as String? ?? 'USD',
      notes: map['notes'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'clientName': clientName,
        'companyName': companyName,
        'email': email,
        'phone': phone,
        'hourlyRate': hourlyRate,
        'category': category.label,
        'isActive': isActive,
        'address': address,
        'country': country,
        'currency': currency,
        'notes': notes,
        'createdAt': createdAt != null
            ? Timestamp.fromDate(createdAt!)
            : FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

  Map<String, dynamic> toUpdateMap() => {
        'clientName': clientName,
        'companyName': companyName,
        'email': email,
        'phone': phone,
        'hourlyRate': hourlyRate,
        'category': category.label,
        'isActive': isActive,
        'address': address,
        'country': country,
        'currency': currency,
        'notes': notes,
        'updatedAt': FieldValue.serverTimestamp(),
      };

  ClientModel copyWith({
    String? id,
    String? clientName,
    String? companyName,
    String? email,
    String? phone,
    double? hourlyRate,
    ClientCategory? category,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? address,
    String? country,
    String? currency,
    String? notes,
  }) {
    return ClientModel(
      id: id ?? this.id,
      clientName: clientName ?? this.clientName,
      companyName: companyName ?? this.companyName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      hourlyRate: hourlyRate ?? this.hourlyRate,
      category: category ?? this.category,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      address: address ?? this.address,
      country: country ?? this.country,
      currency: currency ?? this.currency,
      notes: notes ?? this.notes,
    );
  }
}
