import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';

class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirebaseFirestore get db => _firestore;

  String get uid {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      throw StateError('You must be signed in to perform this action.');
    }
    return userId;
  }

  String? get uidOrNull => _auth.currentUser?.uid;

  DocumentReference<Map<String, dynamic>> get userRef =>
      _firestore.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> get clients =>
      userRef.collection('clients');

  CollectionReference<Map<String, dynamic>> get projects =>
      userRef.collection('projects');

  CollectionReference<Map<String, dynamic>> get timeEntries =>
      userRef.collection('timeEntries');

  CollectionReference<Map<String, dynamic>> get invoices =>
      userRef.collection('invoices');

  CollectionReference<Map<String, dynamic>> get payments =>
      userRef.collection('payments');

  DocumentReference<Map<String, dynamic>> get activeTimerRef =>
      userRef.collection('meta').doc('activeTimer');

  DocumentReference<Map<String, dynamic>> get countersRef =>
      userRef.collection('meta').doc('counters');

  Stream<UserModel?> watchProfile() {
    return userRef.snapshots().map((snap) {
      final data = snap.data();
      if (data == null) return null;
      return UserModel.fromMap(uid, data);
    });
  }

  Future<UserModel> getProfile() async {
    final snap = await userRef.get();
    final data = snap.data();
    if (data == null) {
      final user = _auth.currentUser;
      return UserModel(
        uid: uid,
        fullName: user?.displayName ?? '',
        email: user?.email ?? '',
      );
    }
    return UserModel.fromMap(uid, data);
  }

  Future<void> updateProfile(Map<String, dynamic> values) async {
    await userRef.set(values, SetOptions(merge: true));
    if (values.containsKey('fullName') && _auth.currentUser != null) {
      await _auth.currentUser!.updateDisplayName(values['fullName'] as String);
    }
  }
}

