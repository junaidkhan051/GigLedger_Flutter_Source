import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/project_model.dart';
import '../services/firestore_service.dart';

class ProjectRepository {
  ProjectRepository({FirestoreService? firestoreService})
      : _fs = firestoreService ?? FirestoreService();

  final FirestoreService _fs;

  Stream<List<ProjectModel>> watchProjects({int limit = 150}) {
    return _fs.projects
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => ProjectModel.fromMap(doc.id, doc.data()))
            .toList());
  }

  Future<void> saveProject(ProjectModel project) async {
    if (project.title.trim().isEmpty) {
      throw ArgumentError('Project title is required.');
    }
    if (project.clientId.trim().isEmpty) {
      throw ArgumentError('A valid client must be selected.');
    }
    final clientSnap = await _fs.clients.doc(project.clientId).get();
    if (!clientSnap.exists) {
      throw StateError('Selected client does not exist.');
    }

    if (project.id.isEmpty) {
      await _fs.projects.add(project.toMap());
    } else {
      await _fs.projects.doc(project.id).set(project.toMap(), SetOptions(merge: true));
    }
  }

  Future<void> updateStatus(String projectId, String status) async {
    await _fs.projects.doc(projectId).update({'status': status});
  }

  Future<void> deleteProject(String projectId) async {
    // Firestore does not enforce foreign keys. Block deletion while related
    // records exist so time entries, invoices, and an active timer are not
    // left pointing at a missing project.
    final relatedChecks = await Future.wait([
      _fs.timeEntries.where('projectId', isEqualTo: projectId).limit(1).get(),
      _fs.invoices.where('projectId', isEqualTo: projectId).limit(1).get(),
    ]);
    final activeTimer = await _fs.activeTimerRef.get();
    final timerUsesProject =
        activeTimer.exists && activeTimer.data()?['projectId'] == projectId;

    if (timerUsesProject ||
        relatedChecks.any((snap) => snap.docs.isNotEmpty)) {
      throw StateError(
        'This project has time entries, invoices, or an active timer and '
        'cannot be deleted. Mark it Cancelled or Completed instead to keep '
        'historical records.',
      );
    }
    await _fs.projects.doc(projectId).delete();
  }
}

