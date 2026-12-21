import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/project_model.dart';
import '../repositories/project_repository.dart';

class ProjectProvider extends ChangeNotifier {
  ProjectProvider({ProjectRepository? repository})
      : _repo = repository ?? ProjectRepository();

  final ProjectRepository _repo;
  StreamSubscription<List<ProjectModel>>? _sub;

  List<ProjectModel> _projects = [];
  bool _loading = false;
  String? _error;
  String? _activeUid;

  List<ProjectModel> get projects => _projects;
  bool get loading => _loading;
  String? get error => _error;

  ProjectModel? byId(String id) {
    for (final p in _projects) {
      if (p.id == id) return p;
    }
    return null;
  }

  List<ProjectModel> forClient(String clientId) =>
      _projects.where((p) => p.clientId == clientId).toList();

  void syncUser(String? uid) {
    if (_activeUid == uid) return;
    _activeUid = uid;
    _sub?.cancel();
    if (uid == null) {
      _projects = [];
      _loading = false;
      _error = null;
      notifyListeners();
      return;
    }

    _loading = true;
    _error = null;
    notifyListeners();

    _sub = _repo.watchProjects().listen(
      (data) {
        _projects = data;
        _loading = false;
        _error = null;
        notifyListeners();
      },
      onError: (e) {
        _loading = false;
        _error = e.toString();
        notifyListeners();
      },
    );
  }

  Future<void> saveProject(ProjectModel project) => _repo.saveProject(project);
  Future<void> updateStatus(String projectId, String status) =>
      _repo.updateStatus(projectId, status);
  Future<void> deleteProject(String projectId) =>
      _repo.deleteProject(projectId);

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

