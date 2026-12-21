import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/client_model.dart';
import '../repositories/client_repository.dart';

class ClientProvider extends ChangeNotifier {
  ClientProvider({ClientRepository? repository})
      : _repo = repository ?? ClientRepository();

  final ClientRepository _repo;
  StreamSubscription<List<ClientModel>>? _sub;

  List<ClientModel> _clients = [];
  bool _loading = false;
  String? _error;
  String? _activeUid;

  List<ClientModel> get clients => _clients;
  bool get loading => _loading;
  String? get error => _error;

  ClientModel? byId(String id) {
    for (final c in _clients) {
      if (c.id == id) return c;
    }
    return null;
  }

  void syncUser(String? uid) {
    if (_activeUid == uid) return;
    _activeUid = uid;
    _sub?.cancel();
    if (uid == null) {
      _clients = [];
      _loading = false;
      _error = null;
      notifyListeners();
      return;
    }

    _loading = true;
    _error = null;
    notifyListeners();

    _sub = _repo.watchClients().listen(
      (data) {
        _clients = data;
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

  Future<void> saveClient(ClientModel client) => _repo.saveClient(client);
  Future<void> deleteClient(String clientId) => _repo.deleteClient(clientId);

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

