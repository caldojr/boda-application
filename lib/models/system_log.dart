import 'package:cloud_firestore/cloud_firestore.dart';

class SystemLog {
  final String? id;
  final DateTime timestamp;
  final String? userId;
  final String? userEmail;
  final String action;
  final String what;
  final String? where;
  final String? how;
  final Map<String, dynamic>? metadata;

  SystemLog({
    this.id,
    required this.timestamp,
    this.userId,
    this.userEmail,
    required this.action,
    required this.what,
    this.where,
    this.how,
    this.metadata,
  });

  factory SystemLog.fromMap(String id, Map<String, dynamic> map) {
    return SystemLog(
      id: id,
      timestamp: (map['timestamp'] as Timestamp).toDate(),
      userId: map['userId'] as String?,
      userEmail: map['userEmail'] as String?,
      action: map['action'] as String? ?? '',
      what: map['what'] as String? ?? '',
      where: map['where'] as String?,
      how: map['how'] as String?,
      metadata: (map['metadata'] as Map?)?.cast<String, dynamic>(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'timestamp': Timestamp.fromDate(timestamp),
      'userId': userId,
      'userEmail': userEmail,
      'action': action,
      'what': what,
      'where': where,
      'how': how,
      'metadata': metadata,
    };
  }
}
