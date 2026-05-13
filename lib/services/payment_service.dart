import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:boda/services/system_log_service.dart';

class RepaymentRecord {
  const RepaymentRecord({
    required this.id,
    required this.riderUid,
    required this.ownerId,
    required this.riderName,
    required this.amountPaid,
    required this.dailyTarget,
    required this.carryOverAmount,
    required this.totalDue,
    required this.remainingAmount,
    required this.colorMark,
    required this.status,
    required this.dueDate,
    required this.createdAt,
    this.confirmedAt,
  });

  final String id;
  final String riderUid;
  final String ownerId;
  final String riderName;
  final double amountPaid;
  final double dailyTarget;
  final double carryOverAmount;
  final double totalDue;
  final double remainingAmount;
  final String colorMark;
  final String status;
  final DateTime dueDate;
  final DateTime createdAt;
  final DateTime? confirmedAt;

  factory RepaymentRecord.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    return RepaymentRecord(
      id: doc.id,
      riderUid: (data['riderUid'] as String?) ?? '',
      ownerId: (data['ownerId'] as String?) ?? '',
      riderName: (data['riderName'] as String?) ?? 'Rider',
      amountPaid: _readAmount(data['amountPaid']) ?? 0,
      dailyTarget: _readAmount(data['dailyTarget']) ?? 0,
      carryOverAmount: _readAmount(data['carryOverAmount']) ?? 0,
      totalDue: _readAmount(data['totalDue']) ?? 0,
      remainingAmount: _readAmount(data['remainingAmount']) ?? 0,
      colorMark: (data['colorMark'] as String?) ?? 'red',
      status: (data['status'] as String?) ?? 'pending',
      dueDate: _readDate(data['dueDate']) ?? DateTime.now(),
      createdAt: _readDate(data['createdAt']) ?? DateTime.now(),
      confirmedAt: _readDate(data['confirmedAt']),
    );
  }
}

class RiderPaymentSnapshot {
  const RiderPaymentSnapshot({
    required this.dailyTarget,
    required this.carryOverAmount,
    required this.totalDue,
    required this.totalSubmittedToday,
    required this.remainingAmount,
    required this.colorMark,
    required this.history,
  });

  final double dailyTarget;
  final double carryOverAmount;
  final double totalDue;
  final double totalSubmittedToday;
  final double remainingAmount;
  final String colorMark;
  final List<RepaymentRecord> history;
}

class PaymentService {
  PaymentService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  Stream<List<RepaymentRecord>> riderRepayments(String riderUid) {
    return _firestore
        .collection('repayments')
        .where('riderUid', isEqualTo: riderUid)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(RepaymentRecord.fromDoc)
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
        );
  }

  Stream<List<RepaymentRecord>> ownerPendingRepayments(String ownerUid) {
    return _firestore
        .collection('repayments')
        .where('ownerId', isEqualTo: ownerUid)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(RepaymentRecord.fromDoc)
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
        );
  }

  Stream<List<RepaymentRecord>> ownerConfirmedRepayments(String ownerUid) {
    return _firestore
        .collection('repayments')
        .where('ownerId', isEqualTo: ownerUid)
        .where('status', isEqualTo: 'confirmed')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(RepaymentRecord.fromDoc)
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
        );
  }

  Future<RiderPaymentSnapshot> loadRiderPaymentSnapshot(String riderUid) async {
    final riderDoc = await _firestore.collection('users').doc(riderUid).get();
    final riderData = riderDoc.data() ?? <String, dynamic>{};
    final repaymentsSnapshot = await _firestore
        .collection('repayments')
        .where('riderUid', isEqualTo: riderUid)
        .get();

    final history = repaymentsSnapshot.docs.map(RepaymentRecord.fromDoc).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return buildSnapshot(
      riderData: riderData,
      history: history,
    );
  }

  RiderPaymentSnapshot buildSnapshot({
    required Map<String, dynamic> riderData,
    required List<RepaymentRecord> history,
  }) {
    final today = _startOfDay(DateTime.now());
    final dailyTarget = _readAmount(riderData['dailyRepayment']) ?? 0;
    final contractStart = _readDate(riderData['contractStartDate']) ??
        _readDate(riderData['createdAt']) ??
        today;
    final daysBeforeToday = math.max(today.difference(_startOfDay(contractStart)).inDays, 0);
    final expectedBeforeToday = dailyTarget * daysBeforeToday;
    final confirmedBeforeToday = history
        .where((payment) =>
            payment.status == 'confirmed' &&
            _startOfDay(payment.dueDate).isBefore(today))
        .fold<double>(0, (sum, payment) => sum + payment.amountPaid);
    final carryOverAmount =
        math.max(expectedBeforeToday - confirmedBeforeToday, 0).toDouble();
    final totalDue = dailyTarget + carryOverAmount;
    final submittedToday = history
        .where((payment) => _isSameDay(payment.dueDate, today))
        .fold<double>(0, (sum, payment) => sum + payment.amountPaid);
    final remainingAmount = math.max(totalDue - submittedToday, 0).toDouble();
    final colorMark = evaluateColorMark(
      amountPaid: submittedToday,
      comparisonTarget: totalDue == 0 ? dailyTarget : totalDue,
    );

    return RiderPaymentSnapshot(
      dailyTarget: dailyTarget,
      carryOverAmount: carryOverAmount,
      totalDue: totalDue,
      totalSubmittedToday: submittedToday,
      remainingAmount: remainingAmount,
      colorMark: colorMark,
      history: history,
    );
  }

  Future<void> submitRiderPayment({
    required String riderUid,
    required String riderName,
    required double amountPaid,
  }) async {
    final riderDoc = await _firestore.collection('users').doc(riderUid).get();
    final riderData = riderDoc.data() ?? <String, dynamic>{};
    final ownerId = (riderData['ownerId'] as String?) ?? '';
    if (ownerId.isEmpty) {
      throw FirebaseAuthException(
        code: 'missing-owner',
        message: 'This rider is not linked to an owner account.',
      );
    }

    final snapshot = await loadRiderPaymentSnapshot(riderUid);
    final remainingBeforeSubmit = snapshot.remainingAmount > 0
        ? snapshot.remainingAmount
        : snapshot.totalDue;
    final dueDate = _startOfDay(DateTime.now());
    final totalSubmittedAfter = snapshot.totalSubmittedToday + amountPaid;
    final remainingAmount =
        math.max(snapshot.totalDue - totalSubmittedAfter, 0).toDouble();
    final colorMark = evaluateColorMark(
      amountPaid: totalSubmittedAfter,
      comparisonTarget: snapshot.totalDue == 0 ? snapshot.dailyTarget : snapshot.totalDue,
    );

    final ref = await _firestore.collection('repayments').add({
      'riderUid': riderUid,
      'ownerId': ownerId,
      'riderName': riderName,
      'amountPaid': amountPaid,
      'dailyTarget': snapshot.dailyTarget,
      'carryOverAmount': snapshot.carryOverAmount,
      'totalDue': snapshot.totalDue,
      'remainingAmount': remainingAmount,
      'remainingBeforeSubmit': remainingBeforeSubmit,
      'colorMark': colorMark,
      'status': 'pending',
      'dueDate': Timestamp.fromDate(dueDate),
      'createdAt': Timestamp.now(),
    });
    await SystemLogService.instance.log(
      action: 'submit_rider_payment',
      what: 'Rider payment submitted',
      where: 'PaymentService.submitRiderPayment',
      metadata: {'repaymentId': ref.id, 'riderUid': riderUid, 'ownerId': ownerId, 'amountPaid': amountPaid},
    );
  }

  Future<void> confirmReceipt({
    required String repaymentId,
  }) async {
    final owner = _auth.currentUser;
    if (owner == null) {
      throw FirebaseAuthException(
        code: 'not-signed-in',
        message: 'You must be signed in to confirm payments.',
      );
    }

    final repaymentRef = _firestore.collection('repayments').doc(repaymentId);
    final existingConfirmed = await _firestore
        .collection('repayments')
        .where('status', isEqualTo: 'confirmed')
        .get();

    await _firestore.runTransaction((transaction) async {
      final repaymentSnap = await transaction.get(repaymentRef);
      if (!repaymentSnap.exists) {
        throw FirebaseAuthException(
          code: 'repayment-missing',
          message: 'The repayment no longer exists.',
        );
      }

      final repaymentData = repaymentSnap.data()!;
      final status = (repaymentData['status'] as String?) ?? 'pending';
      if (status == 'confirmed') {
        return;
      }

      final repaymentOwnerId = (repaymentData['ownerId'] as String?) ?? '';
      if (repaymentOwnerId != owner.uid) {
        throw FirebaseAuthException(
          code: 'not-authorized',
          message: 'Only the linked owner can confirm this repayment.',
        );
      }

      final riderUid = (repaymentData['riderUid'] as String?) ?? '';
      final riderRef = _firestore.collection('users').doc(riderUid);
      final contractRef = riderRef.collection('contracts').doc('current');
      final riderSnap = await transaction.get(riderRef);
      final contractSnap = await transaction.get(contractRef);
      final riderData = riderSnap.data() ?? <String, dynamic>{};
      final contractData = contractSnap.data() ?? <String, dynamic>{};

      final amountPaid = _readAmount(repaymentData['amountPaid']) ?? 0;
      final totalLoan = _readAmount(riderData['totalLoan']) ?? 0;
      final currentTotalConfirmed =
          _readAmount(contractData['totalConfirmedPaid']) ??
              _readAmount(riderData['totalPaid']) ??
              0;
      final newTotalConfirmed = currentTotalConfirmed + amountPaid;
      final newBalance = math.max(totalLoan - newTotalConfirmed, 0).toDouble();

      final confirmedRecords = existingConfirmed.docs
          .where((doc) => (doc.data()['riderUid'] as String?) == riderUid)
          .map((doc) => RepaymentRecord.fromDoc(doc))
          .toList();
      final currentRecord = RepaymentRecord(
        id: repaymentSnap.id,
        riderUid: riderUid,
        ownerId: repaymentOwnerId,
        riderName: (repaymentData['riderName'] as String?) ?? 'Rider',
        amountPaid: amountPaid,
        dailyTarget: _readAmount(repaymentData['dailyTarget']) ?? 0,
        carryOverAmount: _readAmount(repaymentData['carryOverAmount']) ?? 0,
        totalDue: _readAmount(repaymentData['totalDue']) ?? 0,
        remainingAmount: _readAmount(repaymentData['remainingAmount']) ?? 0,
        colorMark: (repaymentData['colorMark'] as String?) ?? 'red',
        status: 'confirmed',
        dueDate: _readDate(repaymentData['dueDate']) ?? DateTime.now(),
        createdAt: _readDate(repaymentData['createdAt']) ?? DateTime.now(),
        confirmedAt: DateTime.now(),
      );
      confirmedRecords.add(currentRecord);

      final consistencyScore = _calculateConsistencyScore(
        contractStart: _readDate(riderData['contractStartDate']) ??
            _readDate(riderData['createdAt']) ??
            DateTime.now(),
        dailyTarget: _readAmount(riderData['dailyRepayment']) ?? 0,
        confirmedRecords: confirmedRecords,
      );

      transaction.update(repaymentRef, {
        'status': 'confirmed',
        'confirmedAt': FieldValue.serverTimestamp(),
      });

      transaction.set(contractRef, {
        'riderUid': riderUid,
        'ownerId': repaymentOwnerId,
        'totalConfirmedPaid': newTotalConfirmed,
        'totalLoanBalance': newBalance,
        'consistencyScore': consistencyScore,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      transaction.set(riderRef, {
        'totalPaid': newTotalConfirmed,
        'totalLoanBalance': newBalance,
        'consistencyScore': consistencyScore,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
    await SystemLogService.instance.log(
      action: 'confirm_repayment',
      what: 'Owner confirmed repayment',
      where: 'PaymentService.confirmReceipt',
      metadata: {'repaymentId': repaymentId, 'ownerId': owner.uid},
    );
  }

  String evaluateColorMark({
    required double amountPaid,
    required double comparisonTarget,
  }) {
    if (comparisonTarget <= 0) {
      return 'green';
    }
    if (amountPaid >= comparisonTarget) {
      return 'green';
    }
    if (amountPaid >= comparisonTarget * 0.5) {
      return 'yellow';
    }
    return 'red';
  }
}

double _calculateConsistencyScore({
  required DateTime contractStart,
  required double dailyTarget,
  required List<RepaymentRecord> confirmedRecords,
}) {
  if (dailyTarget <= 0) {
    return 0;
  }
  final today = _startOfDay(DateTime.now());
  final elapsedDays =
      math.max(today.difference(_startOfDay(contractStart)).inDays + 1, 1);
  final grouped = <String, double>{};
  for (final record in confirmedRecords) {
    final key = _startOfDay(record.dueDate).toIso8601String();
    grouped.update(key, (value) => value + record.amountPaid, ifAbsent: () => record.amountPaid);
  }
  final paidDays = grouped.values.where((amount) => amount >= dailyTarget).length;
  return ((paidDays / elapsedDays) * 100).clamp(0, 100).toDouble();
}

double? _readAmount(dynamic value) {
  if (value == null) {
    return null;
  }
  if (value is num) {
    return value.toDouble();
  }
  if (value is String) {
    final cleaned = value.replaceAll(RegExp(r'[^0-9.-]'), '');
    if (cleaned.isEmpty || cleaned == '-' || cleaned == '.') {
      return null;
    }
    return double.tryParse(cleaned);
  }
  return null;
}

DateTime? _readDate(dynamic value) {
  if (value == null) {
    return null;
  }
  if (value is Timestamp) {
    return value.toDate();
  }
  if (value is DateTime) {
    return value;
  }
  if (value is String && value.trim().isNotEmpty) {
    return DateTime.tryParse(value.trim());
  }
  return null;
}

DateTime _startOfDay(DateTime value) {
  return DateTime(value.year, value.month, value.day);
}

bool _isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}
