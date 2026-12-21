import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/project_model.dart';
import '../models/time_entry_model.dart';
import '../models/user_model.dart';
import 'firestore_service.dart';

class TimerService {
  TimerService({FirestoreService? firestoreService})
      : _fs = firestoreService ?? FirestoreService();

  final FirestoreService _fs;

  Stream<ActiveTimerModel?> watchActiveTimer() {
    return _fs.activeTimerRef.snapshots().map((snap) {
      final data = snap.data();
      if (!snap.exists || data == null) return null;
      return ActiveTimerModel.fromMap(data);
    });
  }

  Future<void> startTimer({
    required String projectId,
    required String description,
    bool billable = true,
  }) async {
    final projectRef = _fs.projects.doc(projectId);
    final timerRef = _fs.activeTimerRef;

    await _fs.db.runTransaction((tx) async {
      final timerSnap = await tx.get(timerRef);
      if (timerSnap.exists) {
        throw StateError('A timer is already running. Stop or discard it first.');
      }
      final projectSnap = await tx.get(projectRef);
      if (!projectSnap.exists || projectSnap.data() == null) {
        throw StateError('Selected project no longer exists.');
      }
      final project = ProjectModel.fromMap(projectId, projectSnap.data()!);
      tx.set(timerRef, {
        'projectId': projectId,
        'description': description.trim(),
        'startedAt': FieldValue.serverTimestamp(),
        'hourlyRateMinor': project.hourlyRateMinor,
        'currency': project.currency,
        'billable': billable,
        'accumulatedSeconds': 0,
        'isPaused': false,
        'pausedAt': null,
      });
    });
  }

  Future<void> pauseTimer() async {
    final timerRef = _fs.activeTimerRef;
    await _fs.db.runTransaction((tx) async {
      final snap = await tx.get(timerRef);
      if (!snap.exists || snap.data() == null) {
        throw StateError('There is no active timer to pause.');
      }
      final data = snap.data()!;
      if (data['isPaused'] == true) return;
      final now = DateTime.now();
      final startedAt = readDate(data['startedAt']) ?? now;
      final prevAccumulated = (data['accumulatedSeconds'] as num?)?.toInt() ?? 0;
      final delta = now.difference(startedAt).inSeconds;
      final totalAccumulated = prevAccumulated + (delta < 0 ? 0 : delta);

      tx.update(timerRef, {
        'accumulatedSeconds': totalAccumulated,
        'isPaused': true,
        'pausedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> resumeTimer() async {
    final timerRef = _fs.activeTimerRef;
    await _fs.db.runTransaction((tx) async {
      final snap = await tx.get(timerRef);
      if (!snap.exists || snap.data() == null) {
        throw StateError('There is no active timer to resume.');
      }
      final data = snap.data()!;
      if (data['isPaused'] != true) return;
      tx.update(timerRef, {
        'startedAt': FieldValue.serverTimestamp(),
        'isPaused': false,
        'pausedAt': null,
      });
    });
  }

  Future<void> stopTimer({
    String? overrideDescription,
    bool? overrideBillable,
  }) async {
    final newEntryRef = _fs.timeEntries.doc();
    final timerRef = _fs.activeTimerRef;

    await _fs.db.runTransaction((tx) async {
      final timerSnap = await tx.get(timerRef);
      if (!timerSnap.exists || timerSnap.data() == null) {
        throw StateError('There is no active timer.');
      }
      final data = timerSnap.data()!;
      final projectId = data['projectId'] as String? ?? '';
      final projectSnap = await tx.get(_fs.projects.doc(projectId));
      if (!projectSnap.exists) {
        throw StateError('The timer project no longer exists.');
      }

      final now = DateTime.now();
      final isPaused = data['isPaused'] == true;
      final startedAt = readDate(data['startedAt']) ?? now;
      final accumulated = (data['accumulatedSeconds'] as num?)?.toInt() ?? 0;
      final runningDelta = isPaused ? 0 : now.difference(startedAt).inSeconds;
      final totalSeconds = accumulated + (runningDelta < 0 ? 0 : runningDelta);
      final durationSeconds = totalSeconds <= 0 ? 1 : totalSeconds;

      final entryStart = now.subtract(Duration(seconds: durationSeconds));
      final description = (overrideDescription ?? data['description'] as String? ?? '').trim();
      final billable = overrideBillable ?? (data['billable'] as bool? ?? true);

      tx.set(newEntryRef, {
        'projectId': projectId,
        'description': description.isEmpty ? 'Tracked work' : description,
        'startAt': Timestamp.fromDate(entryStart),
        'endAt': Timestamp.fromDate(now),
        'durationSeconds': durationSeconds,
        'hourlyRateMinor': (data['hourlyRateMinor'] as num?)?.toInt() ?? 0,
        'currency': data['currency'] as String? ?? 'USD',
        'billable': billable,
        'invoiceId': null,
        'createdAt': FieldValue.serverTimestamp(),
      });
      tx.delete(timerRef);
    });
  }

  Future<void> discardTimer() async {
    await _fs.activeTimerRef.delete();
  }
}

