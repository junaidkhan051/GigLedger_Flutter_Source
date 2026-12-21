import '../models/payment_model.dart';
import '../services/firestore_service.dart';

class PaymentRepository {
  PaymentRepository({FirestoreService? firestoreService})
      : _fs = firestoreService ?? FirestoreService();

  final FirestoreService _fs;

  Stream<List<PaymentModel>> watchPaymentsForInvoice(String invoiceId) {
    return _fs.payments
        .where('invoiceId', isEqualTo: invoiceId)
        .orderBy('paidAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => PaymentModel.fromMap(doc.id, doc.data()))
            .toList());
  }

  Stream<List<PaymentModel>> watchAllPayments({int limit = 200}) {
    return _fs.payments
        .orderBy('paidAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => PaymentModel.fromMap(doc.id, doc.data()))
            .toList());
  }
}

