import 'package:cloud_firestore/cloud_firestore.dart';
import 'user_model.dart';

class PaymentModel {
  const PaymentModel({
    required this.id,
    required this.invoiceId,
    required this.clientId,
    required this.amountMinor,
    required this.currency,
    required this.paidAt,
    this.method = 'Bank Transfer',
    this.reference = '',
    this.notes = '',
    this.createdAt,
  });

  final String id;
  final String invoiceId;
  final String clientId;
  final int amountMinor;
  final String currency;
  final DateTime paidAt;
  final String method;
  final String reference;
  final String notes;
  final DateTime? createdAt;

  factory PaymentModel.fromMap(String id, Map<String, dynamic> map) =>
      PaymentModel(
        id: id,
        invoiceId: map['invoiceId'] as String? ?? '',
        clientId: map['clientId'] as String? ?? '',
        amountMinor: (map['amountMinor'] as num?)?.toInt() ?? 0,
        currency: map['currency'] as String? ?? 'USD',
        paidAt: readDate(map['paidAt']) ?? DateTime.now(),
        method: map['method'] as String? ?? 'Bank Transfer',
        reference: map['reference'] as String? ?? '',
        notes: map['notes'] as String? ?? '',
        createdAt: readDate(map['createdAt']),
      );

  Map<String, dynamic> toMap() => {
        'invoiceId': invoiceId,
        'clientId': clientId,
        'amountMinor': amountMinor,
        'currency': currency,
        'paidAt': Timestamp.fromDate(paidAt),
        'method': method,
        'reference': reference,
        'notes': notes,
        'createdAt': createdAt != null
            ? Timestamp.fromDate(createdAt!)
            : FieldValue.serverTimestamp(),
      };
}

