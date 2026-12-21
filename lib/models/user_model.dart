import 'package:cloud_firestore/cloud_firestore.dart';

DateTime? readDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  if (value is String) return DateTime.tryParse(value);
  return null;
}

class UserModel {
  const UserModel({
    required this.uid,
    required this.fullName,
    required this.email,
    this.businessName = '',
    this.phone = '',
    this.address = '',
    this.country = '',
    this.defaultCurrency = 'USD',
    this.dateFormat = 'dd MMM yyyy',
    this.themePreference = 'light',
    this.invoicePrefix = 'INV',
    this.defaultPaymentTermsDays = 14,
    this.defaultPaymentInstructions = '',
    this.createdAt,
  });

  final String uid;
  final String fullName;
  final String email;
  final String businessName;
  final String phone;
  final String address;
  final String country;
  final String defaultCurrency;
  final String dateFormat;
  final String themePreference; // 'light' | 'dark' | 'system'
  final String invoicePrefix;
  final int defaultPaymentTermsDays;
  final String defaultPaymentInstructions;
  final DateTime? createdAt;

  String get displayBusinessOrName =>
      businessName.trim().isNotEmpty ? businessName.trim() : fullName.trim();

  Map<String, dynamic> toFreelancerSnapshot() => {
        'fullName': fullName,
        'name': fullName,
        'businessName': businessName,
        'email': email,
        'phone': phone,
        'address': address,
        'country': country,
      };

  factory UserModel.fromMap(String uid, Map<String, dynamic> map) => UserModel(
        uid: uid,
        fullName: (map['fullName'] as String?) ?? (map['name'] as String?) ?? '',
        email: map['email'] as String? ?? '',
        businessName: map['businessName'] as String? ?? '',
        phone: map['phone'] as String? ?? '',
        address: map['address'] as String? ?? '',
        country: map['country'] as String? ?? '',
        defaultCurrency: map['defaultCurrency'] as String? ?? 'USD',
        dateFormat: map['dateFormat'] as String? ?? 'dd MMM yyyy',
        themePreference: map['themePreference'] as String? ?? 'light',
        invoicePrefix: map['invoicePrefix'] as String? ?? 'INV',
        defaultPaymentTermsDays:
            (map['defaultPaymentTermsDays'] as num?)?.toInt() ?? 14,
        defaultPaymentInstructions:
            map['defaultPaymentInstructions'] as String? ?? '',
        createdAt: readDate(map['createdAt']),
      );

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'fullName': fullName,
        'email': email,
        'businessName': businessName,
        'phone': phone,
        'address': address,
        'country': country,
        'defaultCurrency': defaultCurrency,
        'dateFormat': dateFormat,
        'themePreference': themePreference,
        'invoicePrefix': invoicePrefix,
        'defaultPaymentTermsDays': defaultPaymentTermsDays,
        'defaultPaymentInstructions': defaultPaymentInstructions,
        'createdAt': createdAt ?? FieldValue.serverTimestamp(),
      };

  UserModel copyWith({
    String? fullName,
    String? email,
    String? businessName,
    String? phone,
    String? address,
    String? country,
    String? defaultCurrency,
    String? dateFormat,
    String? themePreference,
    String? invoicePrefix,
    int? defaultPaymentTermsDays,
    String? defaultPaymentInstructions,
  }) {
    return UserModel(
      uid: uid,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      businessName: businessName ?? this.businessName,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      country: country ?? this.country,
      defaultCurrency: defaultCurrency ?? this.defaultCurrency,
      dateFormat: dateFormat ?? this.dateFormat,
      themePreference: themePreference ?? this.themePreference,
      invoicePrefix: invoicePrefix ?? this.invoicePrefix,
      defaultPaymentTermsDays:
          defaultPaymentTermsDays ?? this.defaultPaymentTermsDays,
      defaultPaymentInstructions:
          defaultPaymentInstructions ?? this.defaultPaymentInstructions,
      createdAt: createdAt,
    );
  }
}

