import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/time_entry_model.dart';
import '../repositories/time_repository.dart';
import '../services/timer_service.dart';

class TimeProvider extends ChangeNotifier {
  TimeProvider({
    TimeRepository? repository,
    TimerService? timerService,
  })  : _repo = repository ?? TimeRepository(),
        _timerService = timerService ?? TimerService();

  final TimeRepository _repo;
  final TimerService _timerService;

  StreamSubscription<List<TimeEntryModel>>? _entriesSub;
  StreamSubscription<ActiveTimerModel?>? _timerSub;

  List<TimeEntryModel> _entries = [];
  ActiveTimerModel? _activeTimer;
  bool _loading = false;
  String? _error;
  String? _activeUid;

  List<TimeEntryModel> get entries => _entries;
  ActiveTimerModel? get activeTimer => _activeTimer;
  bool get loading => _loading;
  String? get error => _error;

  List<TimeEntryModel> forProject(String projectId) =>
      _entries.where((e) => e.projectId == projectId).toList();

  void syncUser(String? uid) {
    if (_activeUid == uid) return;
    _activeUid = uid;
    _entriesSub?.cancel();
    _timerSub?.cancel();
    if (uid == null) {
      _entries = [];
      _activeTimer = null;
      _loading = false;
      _error = null;
      notifyListeners();
      return;
    }

    _loading = true;
    _error = null;
    notifyListeners();

    _entriesSub = _repo.watchTimeEntries().listen(
      (data) {
        _entries = data;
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

    _timerSub = _timerService.watchActiveTimer().listen((timer) {
      _activeTimer = timer;
      notifyListeners();
    });
  }

  Future<void> startTimer({
    required String projectId,
    required String description,
    bool billable = true,
  }) =>
      _timerService.startTimer(
        projectId: projectId,
        description: description,
        billable: billable,
      );

  Future<void> pauseTimer() => _timerService.pauseTimer();
  Future<void> resumeTimer() => _timerService.resumeTimer();

  Future<void> stopTimer({
    String? overrideDescription,
    bool? overrideBillable,
  }) =>
      _timerService.stopTimer(
        overrideDescription: overrideDescription,
        overrideBillable: overrideBillable,
      );

  Future<void> discardTimer() => _timerService.discardTimer();

  Future<void> addManualTimeEntry({
    required String projectId,
    required String description,
    required DateTime startAt,
    required DateTime endAt,
    required bool billable,
  }) =>
      _repo.addManualTimeEntry(
        projectId: projectId,
        description: description,
        startAt: startAt,
        endAt: endAt,
        billable: billable,
      );

  Future<void> deleteTimeEntry(TimeEntryModel entry) =>
      _repo.deleteTimeEntry(entry);

  @override
  void dispose() {
    _entriesSub?.cancel();
    _timerSub?.cancel();
    super.dispose();
  }
}

