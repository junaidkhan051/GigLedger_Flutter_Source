import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/project_model.dart';
import '../models/time_entry_model.dart';
import '../services/firestore_service.dart';

class TimeRepository {
  TimeRepository({FirestoreService? firestoreService})
      : _fs = firestoreService ?? FirestoreService();

  final FirestoreService _fs;

  Stream<List<TimeEntryModel>> watchTimeEntries({int limit = 250}) {
    return _fs.timeEntries
        .orderBy('startAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => TimeEntryModel.fromMap(doc.id, doc.data()))
            .toList());
  }

  Future<void> addManualTimeEntry({
    required String projectId,
    required String description,
    required DateTime startAt,
    required DateTime endAt,
    required bool billable,
  }) async {
    if (!endAt.isAfter(startAt)) {
      throw ArgumentError('End time must be after start time.');
    }
    final projectSnap = await _fs.projects.doc(projectId).get();
    if (!projectSnap.exists || projectSnap.data() == null) {
      throw StateError('Selected project not found.');
    }
    final project = ProjectModel.fromMap(projectId, projectSnap.data()!);
    final duration = endAt.difference(startAt).inSeconds;
    if (duration <= 0) {
      throw ArgumentError('Duration must be greater than zero.');
    }

    await _fs.timeEntries.add({
      'projectId': projectId,
      'description': description.trim().isEmpty ? 'Manual entry' : description.trim(),
      'startAt': Timestamp.fromDate(startAt),
      'endAt': Timestamp.fromDate(endAt),
      'durationSeconds': duration,
      'hourlyRateMinor': project.hourlyRateMinor,
      'currency': project.currency,
      'billable': billable,
      'invoiceId': null,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteTimeEntry(TimeEntryModel entry) async {
    if (entry.isInvoiced) {
      throw StateError('Cannot delete a time entry that has already been invoiced.');
    }
    await _fs.timeEntries.doc(entry.id).delete();
  }
}

