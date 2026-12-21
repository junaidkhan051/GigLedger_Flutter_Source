import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/records.dart';

class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  String get uid {
    final userId = _auth.currentUser?.uid;
    if (userId == null) throw StateError('You must be signed in.');
    return userId;
  }

  DocumentReference<Map<String, dynamic>> get userRef =>
      _firestore.collection('users').doc(uid);
  CollectionReference<Map<String, dynamic>> get clients => userRef.collection('clients');
  CollectionReference<Map<String, dynamic>> get projects => userRef.collection('projects');
  CollectionReference<Map<String, dynamic>> get timeEntries => userRef.collection('timeEntries');
  CollectionReference<Map<String, dynamic>> get invoices => userRef.collection('invoices');
  DocumentReference<Map<String, dynamic>> get activeTimer => userRef.collection('meta').doc('activeTimer');
  DocumentReference<Map<String, dynamic>> get counters => userRef.collection('meta').doc('counters');

  Stream<Map<String, dynamic>?> profileStream() => userRef.snapshots().map((s) => s.data());
  Future<Map<String, dynamic>> getProfile() async => (await userRef.get()).data() ?? {};
  Future<void> updateProfile(Map<String, dynamic> values) => userRef.set(values, SetOptions(merge: true));

  Stream<List<ClientRecord>> watchClients() => clients
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => ClientRecord.fromMap(d.id, d.data())).toList());

  Stream<List<ProjectRecord>> watchProjects() => projects
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => ProjectRecord.fromMap(d.id, d.data())).toList());

  Stream<List<TimeEntryRecord>> watchTimeEntries() => timeEntries
      .orderBy('startAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => TimeEntryRecord.fromMap(d.id, d.data())).toList());

  Stream<List<InvoiceRecord>> watchInvoices() => invoices
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => InvoiceRecord.fromMap(d.id, d.data())).toList());

  Stream<Map<String, dynamic>?> watchActiveTimer() => activeTimer.snapshots().map((s) => s.data());

  Future<void> saveClient(ClientRecord client) async {
    if (client.id.isEmpty) {
      await clients.add(client.toMap());
    } else {
      await clients.doc(client.id).set(client.toMap(), SetOptions(merge: true));
    }
  }

  Future<void> deleteClient(String id) => clients.doc(id).delete();

  Future<void> saveProject(ProjectRecord project) async {
    if (project.id.isEmpty) {
      await projects.add(project.toMap());
    } else {
      await projects.doc(project.id).set(project.toMap(), SetOptions(merge: true));
    }
  }

  Future<void> updateProjectStatus(String id, String status) =>
      projects.doc(id).update({'status': status});

  Future<void> deleteProject(String id) => projects.doc(id).delete();

  Future<void> addManualTimeEntry({
    required String projectId,
    required String description,
    required DateTime startAt,
    required DateTime endAt,
    required bool billable,
  }) async {
    if (!endAt.isAfter(startAt)) throw ArgumentError('End time must be after start time.');
    final projectSnapshot = await projects.doc(projectId).get();
    if (!projectSnapshot.exists) throw StateError('Project not found.');
    final project = ProjectRecord.fromMap(projectId, projectSnapshot.data()!);
    await timeEntries.add({
      'projectId': projectId,
      'description': description.trim(),
      'startAt': startAt,
      'endAt': endAt,
      'durationSeconds': endAt.difference(startAt).inSeconds,
      'hourlyRateMinor': project.hourlyRateMinor,
      'billable': billable,
      'invoiceId': null,
    });
  }

  Future<void> startTimer({required String projectId, required String description}) async {
    final projectRef = projects.doc(projectId);
    await _firestore.runTransaction((transaction) async {
      final timerSnapshot = await transaction.get(activeTimer);
      if (timerSnapshot.exists) throw StateError('A timer is already running. Stop it first.');
      final projectSnapshot = await transaction.get(projectRef);
      if (!projectSnapshot.exists) throw StateError('Project not found.');
      final project = ProjectRecord.fromMap(projectId, projectSnapshot.data()!);
      transaction.set(activeTimer, {
        'projectId': projectId,
        'description': description.trim(),
        'startedAt': FieldValue.serverTimestamp(),
        'clientRateMinor': project.hourlyRateMinor,
        'currency': project.currency,
      });
    });
  }

  Future<void> stopTimer() async {
    final newEntry = timeEntries.doc();
    await _firestore.runTransaction((transaction) async {
      final timerSnapshot = await transaction.get(activeTimer);
      if (!timerSnapshot.exists) throw StateError('There is no active timer.');
      final timer = timerSnapshot.data()!;
      final projectRef = projects.doc(timer['projectId'] as String);
      final projectSnapshot = await transaction.get(projectRef);
      if (!projectSnapshot.exists) throw StateError('The timer project no longer exists.');
      final now = DateTime.now();
      final startedAt = readDate(timer['startedAt']) ?? now;
      final duration = now.difference(startedAt).inSeconds;
      if (duration <= 0) throw StateError('Timer duration is too short to save.');
      transaction.set(newEntry, {
        'projectId': timer['projectId'],
        'description': timer['description'] ?? '',
        'startAt': startedAt,
        'endAt': now,
        'durationSeconds': duration,
        'hourlyRateMinor': (timer['clientRateMinor'] as num?)?.toInt() ?? 0,
        'billable': true,
        'invoiceId': null,
      });
      transaction.delete(activeTimer);
    });
  }

  Future<String> createInvoice({
    required Map<String, dynamic> clientSnapshot,
    required Map<String, dynamic> freelancerSnapshot,
    required String currency,
    required List<Map<String, dynamic>> items,
    required int subtotalMinor,
    required double taxPercent,
    required int discountMinor,
    required int totalMinor,
    required DateTime issueDate,
    required DateTime dueDate,
    required String notes,
    List<String> timeEntryIds = const [],
  }) async {
    final invoiceRef = invoices.doc();
    final year = issueDate.year;
    final counterKey = 'invoice_$year';
    final counterRef = counters;

    await _firestore.runTransaction((transaction) async {
      final counterSnapshot = await transaction.get(counterRef);
      final currentNumber = (counterSnapshot.data()?[counterKey] as num?)?.toInt() ?? 0;
      final nextNumber = currentNumber + 1;
      final entryRefs = timeEntryIds.map((id) => timeEntries.doc(id)).toList();
      final entrySnapshots = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final ref in entryRefs) {
        entrySnapshots.add(await transaction.get(ref));
      }
      for (final entry in entrySnapshots) {
        if (!entry.exists) throw StateError('A selected time entry no longer exists.');
        if (entry.data()?['invoiceId'] != null) {
          throw StateError('A selected time entry has already been invoiced.');
        }
      }
      final invoiceNumber = 'GL-$year-${nextNumber.toString().padLeft(4, '0')}';
      transaction.set(counterRef, {counterKey: nextNumber}, SetOptions(merge: true));
      transaction.set(invoiceRef, {
        'number': invoiceNumber,
        'clientSnapshot': clientSnapshot,
        'freelancerSnapshot': freelancerSnapshot,
        'currency': currency,
        'items': items,
        'subtotalMinor': subtotalMinor,
        'taxPercent': taxPercent,
        'discountMinor': discountMinor,
        'totalMinor': totalMinor,
        'amountPaidMinor': 0,
        'issueDate': issueDate,
        'dueDate': dueDate,
        'status': 'Sent',
        'notes': notes,
        'timeEntryIds': timeEntryIds,
        'createdAt': FieldValue.serverTimestamp(),
      });
      for (final ref in entryRefs) {
        transaction.update(ref, {'invoiceId': invoiceRef.id});
      }
    });
    return invoiceRef.id;
  }

  Future<void> recordPayment(String invoiceId, int amountMinor) async {
    if (amountMinor <= 0) throw ArgumentError('Payment must be greater than zero.');
    final ref = invoices.doc(invoiceId);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      if (!snapshot.exists) throw StateError('Invoice not found.');
      final map = snapshot.data()!;
      final total = (map['totalMinor'] as num?)?.toInt() ?? 0;
      final previous = (map['amountPaidMinor'] as num?)?.toInt() ?? 0;
      final updated = (previous + amountMinor).clamp(0, total);
      final status = updated >= total ? 'Paid' : 'Partially Paid';
      transaction.update(ref, {
        'amountPaidMinor': updated,
        'status': status,
      });
    });
  }

  Future<void> updateInvoiceStatus(String invoiceId, String status) =>
      invoices.doc(invoiceId).update({'status': status});
}
