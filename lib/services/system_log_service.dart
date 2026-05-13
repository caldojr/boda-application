import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/system_log.dart';

class SystemLogService {
  SystemLogService._();
  static final instance = SystemLogService._();

  final CollectionReference _col = FirebaseFirestore.instance.collection('system_logs');

  Future<void> log({
    required String action,
    required String what,
    String? where,
    String? how,
    Map<String, dynamic>? metadata,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    final log = SystemLog(
      timestamp: DateTime.now().toUtc(),
      userId: user?.uid,
      userEmail: user?.email,
      action: action,
      what: what,
      where: where,
      how: how,
      metadata: metadata,
    );
    await _col.add(log.toMap());
  }

  Stream<List<SystemLog>> streamRecent({int limit = 200}) {
    return _col.orderBy('timestamp', descending: true).limit(limit).snapshots().map((snap) {
      return snap.docs.map((d) => SystemLog.fromMap(d.id, d.data() as Map<String, dynamic>)).toList();
    });
  }

  Future<List<SystemLog>> queryAll({int limit = 500}) async {
    final snap = await _col.orderBy('timestamp', descending: true).limit(limit).get();
    return snap.docs.map((d) => SystemLog.fromMap(d.id, d.data() as Map<String, dynamic>)).toList();
  }
}
