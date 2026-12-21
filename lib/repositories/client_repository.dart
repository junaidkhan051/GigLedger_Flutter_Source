import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/client_model.dart';
import '../services/client_service.dart';
import '../services/firestore_service.dart';

class ClientRepositoryException implements Exception {
  const ClientRepositoryException(this.message);
  final String message;

  @override
  String toString() => message;
}

class ClientRepository {
  ClientRepository({FirestoreService? firestoreService})
      : _fs = firestoreService ?? FirestoreService();

  final FirestoreService _fs;

  Stream<List<ClientModel>> watchClients({int limit = 100}) {
    return _fs.clients
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => ClientModel.fromMap(doc.id, doc.data()))
            .toList())
        .handleError((Object error) {
      throw _mapError(error);
    });
  }

  Stream<ClientModel?> watchClient(String clientId) {
    return _fs.clients.doc(clientId).snapshots().map((doc) {
      final data = doc.data();
      if (!doc.exists || data == null) return null;
      return ClientModel.fromMap(doc.id, data);
    }).handleError((Object error) {
      throw _mapError(error);
    });
  }

  Future<String> createClient(ClientModel client) async {
    ClientService.validateClientModel(client);
    try {
      final existingSnap = await _fs.clients.get();
      final existing = existingSnap.docs
          .map((d) => ClientModel.fromMap(d.id, d.data()))
          .toList();

      ClientService.checkForDuplicates(
        existingClients: existing,
        email: client.email,
        phone: client.phone,
      );

      final docRef = await _fs.clients.add(client.toMap());
      return docRef.id;
    } catch (e) {
      throw _mapError(e);
    }
  }

  Future<void> updateClient(ClientModel client) async {
    if (client.id.trim().isEmpty) {
      throw const ClientRepositoryException('Client ID is required for update.');
    }
    ClientService.validateClientModel(client);
    try {
      final existingSnap = await _fs.clients.get();
      final existing = existingSnap.docs
          .map((d) => ClientModel.fromMap(d.id, d.data()))
          .toList();

      ClientService.checkForDuplicates(
        existingClients: existing,
        email: client.email,
        phone: client.phone,
        excludeClientId: client.id,
      );

      await _fs.clients.doc(client.id).update(client.toUpdateMap());
    } catch (e) {
      throw _mapError(e);
    }
  }

  Future<void> saveClient(ClientModel client) async {
    if (client.id.isEmpty) {
      await createClient(client);
    } else {
      await updateClient(client);
    }
  }

  Future<void> deleteClient(String clientId) async {
    try {
      // Firestore does not enforce foreign keys. Block deletion while
      // related records exist so projects, invoices, and payments are not
      // left pointing at a missing client. The user can deactivate the
      // client instead when historical records must be retained.
      final relatedChecks = await Future.wait([
        _fs.projects.where('clientId', isEqualTo: clientId).limit(1).get(),
        _fs.invoices.where('clientId', isEqualTo: clientId).limit(1).get(),
        _fs.payments.where('clientId', isEqualTo: clientId).limit(1).get(),
      ]);
      if (relatedChecks.any((snap) => snap.docs.isNotEmpty)) {
        throw const ClientRepositoryException(
          'This client has projects, invoices, or payments and cannot be '
          'deleted. Deactivate the client instead to keep historical records.',
        );
      }
      await _fs.clients.doc(clientId).delete();
    } catch (e) {
      throw _mapError(e);
    }
  }

  Exception _mapError(Object error) {
    if (error is ClientValidationException || error is ClientRepositoryException) {
      return error as Exception;
    }
    if (error is StateError) {
      return ClientRepositoryException(error.message);
    }
    if (error is FirebaseException) {
      return switch (error.code) {
        'permission-denied' => const ClientRepositoryException(
            'Permission denied. Please sign in again or check Firestore security rules.',
          ),
        'unavailable' || 'network-request-failed' => const ClientRepositoryException(
            'Network unavailable. Check your internet connection and try again.',
          ),
        'not-found' => const ClientRepositoryException(
            'Client record was not found. It may have been deleted.',
          ),
        'invalid-argument' => const ClientRepositoryException(
            'Invalid client data provided.',
          ),
        _ => ClientRepositoryException(
            error.message ?? 'Database error (${error.code}).',
          ),
      };
    }
    return ClientRepositoryException(error.toString());
  }
}
