import 'package:cloud_firestore/cloud_firestore.dart';
import 'user_model.dart';

class TimeEntryModel {
  const TimeEntryModel({
    required this.id,
    required this.projectId,
    required this.description,
    required this.startAt,
    required this.endAt,
    required this.durationSeconds,
    required this.hourlyRateMinor,
    this.currency = 'USD',
    this.billable = true,
    this.invoiceId,
    this.createdAt,
  });

  final String id;
  final String projectId;
  final String description;
  final DateTime startAt;
  final DateTime endAt;
  final int durationSeconds;
  final int hourlyRateMinor;
  final String currency;
  final bool billable;
  final String? invoiceId;
  final DateTime? createdAt;

  bool get isInvoiced => invoiceId != null && invoiceId!.isNotEmpty;

  /// Calculates billable amount in minor units safely.
  int get amountMinor {
    if (!billable || durationSeconds <= 0 || hourlyRateMinor <= 0) return 0;
    return ((durationSeconds * hourlyRateMinor) / 3600).round();
  }

  factory TimeEntryModel.fromMap(String id, Map<String, dynamic> map) =>
      TimeEntryModel(
        id: id,
        projectId: map['projectId'] as String? ?? '',
        description: map['description'] as String? ?? '',
        startAt: readDate(map['startAt']) ?? DateTime.now(),
        endAt: readDate(map['endAt']) ?? DateTime.now(),
        durationSeconds: (map['durationSeconds'] as num?)?.toInt() ?? 0,
        hourlyRateMinor: (map['hourlyRateMinor'] as num?)?.toInt() ?? 0,
        currency: map['currency'] as String? ?? 'USD',
        billable: map['billable'] as bool? ?? true,
        invoiceId: map['invoiceId'] as String?,
        createdAt: readDate(map['createdAt']),
      );

  Map<String, dynamic> toMap() => {
        'projectId': projectId,
        'description': description,
        'startAt': Timestamp.fromDate(startAt),
        'endAt': Timestamp.fromDate(endAt),
        'durationSeconds': durationSeconds,
        'hourlyRateMinor': hourlyRateMinor,
        'currency': currency,
        'billable': billable,
        'invoiceId': invoiceId,
        'createdAt': createdAt != null
            ? Timestamp.fromDate(createdAt!)
            : FieldValue.serverTimestamp(),
      };
}

class ActiveTimerModel {
  const ActiveTimerModel({
    required this.projectId,
    required this.description,
    required this.startedAt,
    required this.hourlyRateMinor,
    required this.currency,
    this.billable = true,
    this.accumulatedSeconds = 0,
    this.isPaused = false,
    this.pausedAt,
  });

  final String projectId;
  final String description;
  final DateTime startedAt;
  final int hourlyRateMinor;
  final String currency;
  final bool billable;
  final int accumulatedSeconds;
  final bool isPaused;
  final DateTime? pausedAt;

  int elapsedSeconds([DateTime? now]) {
    if (isPaused) return accumulatedSeconds;
    final current = now ?? DateTime.now();
    final running = current.difference(startedAt).inSeconds;
    return accumulatedSeconds + (running < 0 ? 0 : running);
  }

  factory ActiveTimerModel.fromMap(Map<String, dynamic> map) => ActiveTimerModel(
        projectId: map['projectId'] as String? ?? '',
        description: map['description'] as String? ?? '',
        startedAt: readDate(map['startedAt']) ?? DateTime.now(),
        hourlyRateMinor: (map['hourlyRateMinor'] as num?)?.toInt() ??
            (map['clientRateMinor'] as num?)?.toInt() ??
            0,
        currency: map['currency'] as String? ?? 'USD',
        billable: map['billable'] as bool? ?? true,
        accumulatedSeconds: (map['accumulatedSeconds'] as num?)?.toInt() ?? 0,
        isPaused: map['isPaused'] as bool? ?? false,
        pausedAt: readDate(map['pausedAt']),
      );
}

