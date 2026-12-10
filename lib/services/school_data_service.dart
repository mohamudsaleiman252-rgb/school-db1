import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/administrative_record.dart';
import '../models/school_record.dart';

class SchoolDataService {
  SchoolDataService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  String get _uid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw StateError('You must be signed in to access school records.');
    }
    return uid;
  }

  CollectionReference<Map<String, dynamic>> _collection(RecordType type) =>
      _firestore.collection(type.collection);

  CollectionReference<Map<String, dynamic>> _administrativeCollection(
    AdministrativeRecordType type,
  ) => _firestore.collection(type.collection);

  Stream<QuerySnapshot<Map<String, dynamic>>> watchRecords(RecordType type) {
    return _collection(type).where('createdBy', isEqualTo: _uid).snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchAdministrativeRecords(
    AdministrativeRecordType type,
  ) {
    return _administrativeCollection(type)
        .where('createdBy', isEqualTo: _uid)
        .snapshots();
  }

  Future<void> saveRecord(
    RecordType type, {
    String? documentId,
    required Map<String, dynamic> values,
  }) async {
    final now = FieldValue.serverTimestamp();
    if (documentId == null) {
      await _collection(
        type,
      ).add({...values, 'createdBy': _uid, 'createdAt': now, 'updatedAt': now});
    } else {
      await _collection(type)
          .doc(documentId)
          .update({...values, 'updatedAt': now});
    }
  }

  Future<void> deleteRecord(RecordType type, String documentId) {
    return _collection(type).doc(documentId).delete();
  }

  Future<void> saveAdministrativeRecord(
    AdministrativeRecordType type, {
    String? documentId,
    required Map<String, dynamic> values,
  }) async {
    final now = FieldValue.serverTimestamp();
    final collection = _administrativeCollection(type);
    if (documentId == null) {
      await collection.add({
        ...values,
        'createdBy': _uid,
        'createdAt': now,
        'updatedAt': now,
      });
    } else {
      await collection.doc(documentId).update({...values, 'updatedAt': now});
    }
  }

  Future<void> deleteAdministrativeRecord(
    AdministrativeRecordType type,
    String documentId,
  ) {
    return _administrativeCollection(type).doc(documentId).delete();
  }
}
