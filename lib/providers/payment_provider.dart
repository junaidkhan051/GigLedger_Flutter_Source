import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/payment_model.dart';
import '../repositories/payment_repository.dart';

class PaymentProvider extends ChangeNotifier {
  PaymentProvider({PaymentRepository? repository})
      : _repo = repository ?? PaymentRepository();

  final PaymentRepository _repo;
  StreamSubscription<List<PaymentModel>>? _sub;

  List<PaymentModel> _payments = [];
  bool _loading = false;
  String? _activeUid;

  List<PaymentModel> get payments => _payments;
  bool get loading => _loading;

  List<PaymentModel> forInvoice(String invoiceId) =>
      _payments.where((p) => p.invoiceId == invoiceId).toList();

  void syncUser(String? uid) {
    if (_activeUid == uid) return;
    _activeUid = uid;
    _sub?.cancel();
    if (uid == null) {
      _payments = [];
      _loading = false;
      notifyListeners();
      return;
    }

    _loading = true;
    notifyListeners();
    _sub = _repo.watchAllPayments().listen(
      (data) {
        _payments = data;
        _loading = false;
        notifyListeners();
      },
      onError: (_) {
        _loading = false;
        notifyListeners();
      },
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

