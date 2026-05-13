import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'payment_service.dart';
import 'package:boda/services/system_log_service.dart';

class LoanAccessContext {
  const LoanAccessContext({
    required this.viewerUid,
    required this.viewerName,
    required this.viewerAccountType,
    required this.providerId,
    required this.providerName,
  });

  final String viewerUid;
  final String viewerName;
  final String viewerAccountType;
  final String providerId;
  final String providerName;

  bool get canManageOfficers => viewerAccountType == 'loan_provider';
}

class LoanProviderRecord {
  const LoanProviderRecord({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.phone,
    required this.accountStatus,
    required this.createdAt,
  });

  final String uid;
  final String displayName;
  final String email;
  final String phone;
  final String accountStatus;
  final DateTime? createdAt;

  factory LoanProviderRecord.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    return LoanProviderRecord(
      uid: doc.id,
      displayName: ((data['displayName'] as String?) ??
              (data['businessName'] as String?) ??
              'Loan Company')
          .trim(),
      email: ((data['email'] as String?) ?? '--').trim(),
      phone: ((data['phone'] as String?) ?? '--').trim(),
      accountStatus:
          ((data['accountStatus'] as String?) ?? 'active').trim().toLowerCase(),
      createdAt: _readDate(data['createdAt']),
    );
  }
}

class LoanOfficerRecord {
  const LoanOfficerRecord({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.phone,
    required this.jobTitle,
    required this.accountStatus,
    required this.providerId,
    required this.providerName,
    required this.createdAt,
  });

  final String uid;
  final String displayName;
  final String email;
  final String phone;
  final String jobTitle;
  final String accountStatus;
  final String providerId;
  final String providerName;
  final DateTime? createdAt;

  factory LoanOfficerRecord.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    return LoanOfficerRecord(
      uid: doc.id,
      displayName: ((data['displayName'] as String?) ?? 'Loan Officer').trim(),
      email: ((data['email'] as String?) ?? '--').trim(),
      phone: ((data['phone'] as String?) ?? '--').trim(),
      jobTitle: ((data['jobTitle'] as String?) ?? 'Loan Officer').trim(),
      accountStatus:
          ((data['accountStatus'] as String?) ?? 'active').trim().toLowerCase(),
      providerId: ((data['providerId'] as String?) ?? '').trim(),
      providerName: ((data['providerName'] as String?) ?? '').trim(),
      createdAt: _readDate(data['createdAt']),
    );
  }
}

class LoanApplicationRecord {
  const LoanApplicationRecord({
    required this.id,
    required this.providerId,
    required this.providerName,
    required this.riderUid,
    required this.riderName,
    required this.riderPhone,
    required this.ownerId,
    required this.ownerBusinessName,
    required this.requestedAmount,
    required this.approvedAmount,
    required this.purpose,
    required this.assignedOfficerId,
    required this.assignedOfficerName,
    required this.status,
    required this.approvedByOfficerId,
    required this.approvedByOfficerName,
    required this.rejectedByOfficerId,
    required this.rejectedByOfficerName,
    required this.rejectionReason,
    required this.loanDuration,
    required this.interestAmount,
    required this.totalPayableAmount,
    required this.createdAt,
    required this.confirmedAt,
    required this.disbursedAt,
    required this.decisionAt,
    required this.totalLoanRepaid,
    required this.remainingLoanBalance,
    required this.lastRepaymentAt,
    required this.riderSnapshot,
    required this.paymentSummary,
    required this.financeSummary,
    required this.aiAssessment,
  });

  final String id;
  final String providerId;
  final String providerName;
  final String riderUid;
  final String riderName;
  final String riderPhone;
  final String ownerId;
  final String ownerBusinessName;
  final double requestedAmount;
  final double approvedAmount;
  final String purpose;
  final String assignedOfficerId;
  final String assignedOfficerName;
  final String status;
  final String approvedByOfficerId;
  final String approvedByOfficerName;
  final String rejectedByOfficerId;
  final String rejectedByOfficerName;
  final String rejectionReason;
  final String loanDuration;
  final double interestAmount;
  final double totalPayableAmount;
  final DateTime? createdAt;
  final DateTime? confirmedAt;
  final DateTime? disbursedAt;
  final DateTime? decisionAt;
  final double totalLoanRepaid;
  final double remainingLoanBalance;
  final DateTime? lastRepaymentAt;
  final Map<String, dynamic> riderSnapshot;
  final Map<String, dynamic> paymentSummary;
  final Map<String, dynamic> financeSummary;
  final Map<String, dynamic> aiAssessment;

  factory LoanApplicationRecord.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    return LoanApplicationRecord(
      id: doc.id,
      providerId: ((data['providerId'] as String?) ?? '').trim(),
      providerName: ((data['providerName'] as String?) ?? '').trim(),
      riderUid: ((data['riderUid'] as String?) ?? '').trim(),
      riderName: ((data['riderName'] as String?) ?? 'Rider').trim(),
      riderPhone: ((data['riderPhone'] as String?) ?? '--').trim(),
      ownerId: ((data['ownerId'] as String?) ?? '').trim(),
      ownerBusinessName: ((data['ownerBusinessName'] as String?) ?? '--').trim(),
      requestedAmount: _readAmount(data['requestedAmount']) ?? 0,
      approvedAmount: _readAmount(data['approvedAmount']) ??
          (_readAmount(data['requestedAmount']) ?? 0),
      purpose: ((data['purpose'] as String?) ?? '').trim(),
      assignedOfficerId: ((data['assignedOfficerId'] as String?) ?? '').trim(),
      assignedOfficerName:
          ((data['assignedOfficerName'] as String?) ?? '--').trim(),
      status: _normalizeApplicationStatus(data['status']),
      approvedByOfficerId: ((data['approvedByOfficerId'] as String?) ?? '').trim(),
      approvedByOfficerName:
          ((data['approvedByOfficerName'] as String?) ?? '').trim(),
      rejectedByOfficerId: ((data['rejectedByOfficerId'] as String?) ?? '').trim(),
      rejectedByOfficerName:
          ((data['rejectedByOfficerName'] as String?) ?? '').trim(),
      rejectionReason: ((data['rejectionReason'] as String?) ?? '').trim(),
      loanDuration: ((data['loanDuration'] as String?) ?? '').trim(),
      interestAmount: _readAmount(data['interestAmount']) ?? 0,
      totalPayableAmount: _readAmount(data['totalPayableAmount']) ??
          ((_readAmount(data['requestedAmount']) ?? 0) +
              (_readAmount(data['interestAmount']) ?? 0)),
      createdAt: _readDate(data['createdAt']),
      confirmedAt: _readDate(data['confirmedAt']),
      disbursedAt: _readDate(data['disbursedAt']),
      decisionAt: _readDate(data['decisionAt']),
      totalLoanRepaid: _readAmount(data['totalLoanRepaid']) ?? 0,
      remainingLoanBalance: _readAmount(data['remainingLoanBalance']) ??
          (_readAmount(data['requestedAmount']) ?? 0),
      lastRepaymentAt: _readDate(data['lastRepaymentAt']),
      riderSnapshot:
          (data['riderSnapshot'] as Map<String, dynamic>?) ?? <String, dynamic>{},
      paymentSummary:
          (data['paymentSummary'] as Map<String, dynamic>?) ?? <String, dynamic>{},
      financeSummary:
          (data['financeSummary'] as Map<String, dynamic>?) ?? <String, dynamic>{},
      aiAssessment:
          (data['aiAssessment'] as Map<String, dynamic>?) ?? <String, dynamic>{},
    );
  }
}

class LoanAiAssessment {
  const LoanAiAssessment({
    required this.score,
    required this.riskLevel,
    required this.riskColor,
    required this.recommendedAmount,
    required this.approvalLikelihood,
    required this.summary,
    required this.decisionLabel,
    required this.reasons,
    required this.metrics,
  });

  final double score;
  final String riskLevel;
  final String riskColor;
  final double recommendedAmount;
  final String approvalLikelihood;
  final String summary;
  final String decisionLabel;
  final List<String> reasons;
  final Map<String, dynamic> metrics;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'score': score,
      'riskLevel': riskLevel,
      'riskColor': riskColor,
      'recommendedAmount': recommendedAmount,
      'approvalLikelihood': approvalLikelihood,
      'summary': summary,
      'decisionLabel': decisionLabel,
      'reasons': reasons,
      'metrics': metrics,
    };
  }

  factory LoanAiAssessment.fromMap(
    Map<String, dynamic> data, {
    required double requestedAmount,
  }) {
    final reasonsRaw = data['reasons'];
    final metricsRaw = data['metrics'];
    return LoanAiAssessment(
      score: _readAmount(data['score']) ?? 0,
      riskLevel: ((data['riskLevel'] as String?) ?? 'unknown').trim(),
      riskColor: ((data['riskColor'] as String?) ?? 'grey').trim(),
      recommendedAmount:
          _readAmount(data['recommendedAmount']) ?? requestedAmount,
      approvalLikelihood:
          ((data['approvalLikelihood'] as String?) ?? 'unknown').trim(),
      summary: ((data['summary'] as String?) ?? '').trim(),
      decisionLabel: ((data['decisionLabel'] as String?) ?? '').trim(),
      reasons: reasonsRaw is Iterable
          ? reasonsRaw.map((item) => '$item'.trim()).where((item) => item.isNotEmpty).toList()
          : const <String>[],
      metrics: metricsRaw is Map<String, dynamic>
          ? metricsRaw
          : metricsRaw is Map
              ? metricsRaw.map((key, value) => MapEntry('$key', value))
              : <String, dynamic>{},
    );
  }
}

class LoanRepaymentRecord {
  const LoanRepaymentRecord({
    required this.id,
    required this.applicationId,
    required this.providerId,
    required this.riderUid,
    required this.riderName,
    required this.amountPaid,
    required this.status,
    required this.approvedByOfficerId,
    required this.approvedByOfficerName,
    required this.approvedAt,
    required this.createdAt,
  });

  final String id;
  final String applicationId;
  final String providerId;
  final String riderUid;
  final String riderName;
  final double amountPaid;
  final String status;
  final String approvedByOfficerId;
  final String approvedByOfficerName;
  final DateTime? approvedAt;
  final DateTime? createdAt;

  factory LoanRepaymentRecord.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    return LoanRepaymentRecord(
      id: doc.id,
      applicationId: ((data['applicationId'] as String?) ?? '').trim(),
      providerId: ((data['providerId'] as String?) ?? '').trim(),
      riderUid: ((data['riderUid'] as String?) ?? '').trim(),
      riderName: ((data['riderName'] as String?) ?? 'Rider').trim(),
      amountPaid: _readAmount(data['amountPaid']) ?? 0,
      status: _normalizeLoanRepaymentStatus(data['status']),
      approvedByOfficerId:
          ((data['approvedByOfficerId'] as String?) ?? '').trim(),
      approvedByOfficerName:
          ((data['approvedByOfficerName'] as String?) ?? '').trim(),
      approvedAt: _readDate(data['approvedAt']),
      createdAt: _readDate(data['createdAt']),
    );
  }
}

class LoanChatMessageRecord {
  const LoanChatMessageRecord({
    required this.id,
    required this.senderUid,
    required this.senderName,
    required this.senderRole,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String senderUid;
  final String senderName;
  final String senderRole;
  final String text;
  final DateTime? createdAt;

  factory LoanChatMessageRecord.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    return LoanChatMessageRecord(
      id: doc.id,
      senderUid: ((data['senderUid'] as String?) ?? '').trim(),
      senderName: ((data['senderName'] as String?) ?? 'User').trim(),
      senderRole: ((data['senderRole'] as String?) ?? '').trim().toLowerCase(),
      text: ((data['text'] as String?) ?? '').trim(),
      createdAt: _readDate(data['createdAt']),
    );
  }
}

class LoanService {
  LoanService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  static LoanAiAssessment evaluateLoanApplication({
    required double requestedAmount,
    required Map<String, dynamic> riderSnapshot,
    required Map<String, dynamic> paymentSummary,
    required Map<String, dynamic> financeSummary,
  }) {
    final consistency = _readAmount(
          riderSnapshot['consistencyScore'],
        ) ??
        _readAmount(riderSnapshot['lifetimeConsistencyScore']) ??
        0;
    final verified = riderSnapshot['identityVerified'] == true;
    final experienceYears = _readAmount(riderSnapshot['experienceYears']) ?? 0;
    final completedContracts =
        _readAmount(riderSnapshot['completedContracts']) ?? 0;
    final confirmedCount = _readAmount(paymentSummary['confirmedCount']) ?? 0;
    final pendingCount = _readAmount(paymentSummary['pendingCount']) ?? 0;
    final totalConfirmedPaid =
        _readAmount(paymentSummary['totalConfirmedPaid']) ?? 0;
    final dailyTarget = _readAmount(paymentSummary['dailyTarget']) ?? 0;
    final remainingToday =
        _readAmount(paymentSummary['remainingAmountToday']) ?? 0;
    final netIncome = _readAmount(financeSummary['netRecordedIncome']) ?? 0;
    final currentLoanBalance =
        _readAmount(riderSnapshot['totalLoanBalance']) ??
            _readAmount(riderSnapshot['currentBalance']) ??
            0;
    final existingLoan = _readAmount(riderSnapshot['totalLoan']) ?? 0;
    final paymentColor =
        ((paymentSummary['paymentColorMark'] as String?) ?? '').trim().toLowerCase();

    var score = 45.0;
    score += (consistency.clamp(0, 100) * 0.28);
    score += math.min(experienceYears, 10) * 1.8;
    score += math.min(completedContracts, 8) * 1.8;
    score += math.min(confirmedCount, 24) * 0.8;
    score += verified ? 8 : -8;
    score += netIncome > 0 ? 10 : netIncome < 0 ? -12 : 0;
    score += requestedAmount <= math.max(totalConfirmedPaid * 0.35, 150000)
        ? 8
        : requestedAmount <= math.max(totalConfirmedPaid * 0.6, 250000)
            ? 2
            : -12;
    score -= math.min(pendingCount, 8) * 3.5;
    score -= remainingToday > 0 ? 6 : 0;
    score -= currentLoanBalance > 0 ? math.min(currentLoanBalance / 120000, 14) : 0;
    score -= existingLoan > 0 ? math.min(existingLoan / 180000, 10) : 0;
    if (paymentColor == 'red') {
      score -= 14;
    } else if (paymentColor == 'yellow') {
      score -= 7;
    } else if (paymentColor == 'green') {
      score += 4;
    }
    if (dailyTarget > 0 && netIncome > 0) {
      final affordabilityRatio = netIncome / dailyTarget;
      if (affordabilityRatio >= 20) {
        score += 8;
      } else if (affordabilityRatio >= 10) {
        score += 4;
      } else if (affordabilityRatio < 4) {
        score -= 8;
      }
    }
    score = score.clamp(0, 100).toDouble();

    double capFromPayments = totalConfirmedPaid * 0.55;
    double capFromIncome = netIncome > 0 ? netIncome * 0.7 : requestedAmount * 0.35;
    double capFromConsistency = requestedAmount;
    if (consistency < 55) {
      capFromConsistency = requestedAmount * 0.35;
    } else if (consistency < 70) {
      capFromConsistency = requestedAmount * 0.55;
    } else if (consistency < 85) {
      capFromConsistency = requestedAmount * 0.8;
    }
    final baseCap = <double>[
      requestedAmount,
      capFromPayments <= 0 ? requestedAmount * 0.4 : capFromPayments,
      capFromIncome <= 0 ? requestedAmount * 0.4 : capFromIncome,
      capFromConsistency,
    ].reduce((left, right) => math.min(left, right).toDouble());
    var recommendedAmount =
        math.max(0, baseCap - (currentLoanBalance * 0.2)).toDouble();
    if (score >= 80) {
      recommendedAmount = math.max(recommendedAmount, requestedAmount * 0.9);
    } else if (score >= 65) {
      recommendedAmount = math.min(recommendedAmount, requestedAmount * 0.85);
    } else if (score >= 50) {
      recommendedAmount = math.min(recommendedAmount, requestedAmount * 0.65);
    } else {
      recommendedAmount = math.min(recommendedAmount, requestedAmount * 0.4);
    }
    recommendedAmount = _roundToNearestThousands(
      recommendedAmount.clamp(0, requestedAmount).toDouble(),
    );

    late final String riskLevel;
    late final String riskColor;
    late final String approvalLikelihood;
    late final String decisionLabel;
    if (score >= 80) {
      riskLevel = 'low';
      riskColor = 'green';
      approvalLikelihood = 'high';
      decisionLabel = recommendedAmount >= requestedAmount
          ? 'Approve requested amount'
          : 'Approve with small reduction';
    } else if (score >= 65) {
      riskLevel = 'moderate';
      riskColor = 'amber';
      approvalLikelihood = 'good';
      decisionLabel = recommendedAmount >= requestedAmount * 0.85
          ? 'Approve with caution'
          : 'Reduce amount before approval';
    } else if (score >= 50) {
      riskLevel = 'elevated';
      riskColor = 'orange';
      approvalLikelihood = 'uncertain';
      decisionLabel = 'Reduce amount before approval';
    } else {
      riskLevel = 'high';
      riskColor = 'red';
      approvalLikelihood = 'low';
      decisionLabel = recommendedAmount <= 0
          ? 'Do not approve now'
          : 'Only consider a much smaller amount';
    }

    final reasons = <String>[
      if (consistency > 0)
        'Consistency score is ${consistency.round()}%.',
      if (verified)
        'Rider identity documents are verified.'
      else
        'Rider identity verification is missing.',
      if (pendingCount > 0)
        '${pendingCount.round()} payment${pendingCount.round() == 1 ? '' : 's'} are still pending.',
      if (netIncome > 0)
        'Recorded net income is ${_formatMoneyText(netIncome)} TZS.'
      else if (netIncome < 0)
        'Recorded expenses are higher than recorded income.',
      if (currentLoanBalance > 0)
        'Existing rider loan balance is ${_formatMoneyText(currentLoanBalance)} TZS.',
      if (requestedAmount > recommendedAmount && recommendedAmount > 0)
        'Requested amount looks high for the current rider profile.',
      if (recommendedAmount <= 0)
        'Current rider data does not support a safe loan amount right now.',
    ];

    final summary = recommendedAmount >= requestedAmount
        ? 'Current rider data supports the full requested loan amount.'
        : recommendedAmount > 0
            ? 'Current rider data suggests reducing the requested amount before disbursement.'
            : 'Current rider data suggests holding the application until the rider profile improves.';

    return LoanAiAssessment(
      score: score,
      riskLevel: riskLevel,
      riskColor: riskColor,
      recommendedAmount: recommendedAmount,
      approvalLikelihood: approvalLikelihood,
      summary: summary,
      decisionLabel: decisionLabel,
      reasons: reasons.take(4).toList(),
      metrics: <String, dynamic>{
        'consistencyScore': consistency,
        'netRecordedIncome': netIncome,
        'confirmedPaymentCount': confirmedCount,
        'pendingPaymentCount': pendingCount,
        'currentLoanBalance': currentLoanBalance,
        'dailyRepaymentTarget': dailyTarget,
        'remainingAmountToday': remainingToday,
      },
    );
  }

  Future<LoanAccessContext> loadCurrentContext() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'not-signed-in',
        message: 'You must be signed in to use the loan module.',
      );
    }

    final snapshot = await _firestore.collection('users').doc(user.uid).get();
    final data = snapshot.data() ?? <String, dynamic>{};
    final accountType =
        ((data['accountType'] as String?) ?? 'loan_provider').trim().toLowerCase();
    final viewerName = ((data['displayName'] as String?) ??
            (data['businessName'] as String?) ??
            user.email?.split('@').first ??
            'Loan User')
        .trim();

    if (accountType == 'loan_officer') {
      final providerId = ((data['providerId'] as String?) ?? '').trim();
      if (providerId.isEmpty) {
        throw FirebaseAuthException(
          code: 'missing-provider',
          message: 'This loan officer is not linked to a loan provider account.',
        );
      }
      final providerSnapshot =
          await _firestore.collection('users').doc(providerId).get();
      final providerData = providerSnapshot.data() ?? <String, dynamic>{};
      final providerName = ((data['providerName'] as String?) ??
              (providerData['displayName'] as String?) ??
              (providerData['businessName'] as String?) ??
              'Loan Provider')
          .trim();
      return LoanAccessContext(
        viewerUid: user.uid,
        viewerName: viewerName,
        viewerAccountType: accountType,
        providerId: providerId,
        providerName: providerName,
      );
    }

    final providerName = ((data['displayName'] as String?) ??
            (data['businessName'] as String?) ??
            viewerName)
        .trim();
    return LoanAccessContext(
      viewerUid: user.uid,
      viewerName: viewerName,
      viewerAccountType: accountType,
      providerId: user.uid,
      providerName: providerName,
    );
  }

  Stream<List<LoanProviderRecord>> providerStream() {
    return _firestore
        .collection('users')
        .where('accountType', isEqualTo: 'loan_provider')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(LoanProviderRecord.fromDoc)
              .where((provider) => provider.accountStatus != 'deleted')
              .toList()
            ..sort((a, b) => a.displayName
                .toLowerCase()
                .compareTo(b.displayName.toLowerCase())),
        );
  }

  Stream<List<LoanApplicationRecord>> applicationStream(String providerId) {
    return _firestore
        .collection('loanApplications')
        .where('providerId', isEqualTo: providerId)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(LoanApplicationRecord.fromDoc)
              .toList()
            ..sort((a, b) {
              final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
              final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
              return bDate.compareTo(aDate);
            }),
        );
  }

  Stream<List<LoanApplicationRecord>> riderApplicationStream(String riderUid) {
    return _firestore
        .collection('loanApplications')
        .where('riderUid', isEqualTo: riderUid)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(LoanApplicationRecord.fromDoc)
              .toList()
            ..sort((a, b) {
              final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
              final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
              return bDate.compareTo(aDate);
            }),
        );
  }

  Stream<List<LoanOfficerRecord>> officerStream(String providerId) {
    return _firestore
        .collection('users')
        .where('accountType', isEqualTo: 'loan_officer')
        .where('providerId', isEqualTo: providerId)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(LoanOfficerRecord.fromDoc)
              .toList()
            ..sort((a, b) => a.displayName
                .toLowerCase()
                .compareTo(b.displayName.toLowerCase())),
        );
  }

  Stream<List<LoanChatMessageRecord>> messageStream(String applicationId) {
    return _firestore
        .collection('loanApplications')
        .doc(applicationId)
        .collection('messages')
        .orderBy('createdAt')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map(LoanChatMessageRecord.fromDoc).toList(),
        );
  }

  Stream<List<LoanRepaymentRecord>> repaymentStream(
    String applicationId, {
    bool confirmedOnly = false,
  }) {
    return _firestore
        .collection('loanApplications')
        .doc(applicationId)
        .collection('repayments')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      final repayments =
          snapshot.docs.map(LoanRepaymentRecord.fromDoc).toList();
      if (confirmedOnly) {
        return repayments.where((item) => item.status == 'confirmed').toList();
      }
      return repayments;
    });
  }

  Stream<List<LoanRepaymentRecord>> providerRepaymentStream({
    required List<String> applicationIds,
    String? providerId,
    bool confirmedOnly = false,
  }) {
    final normalizedIds = applicationIds.where((item) => item.trim().isNotEmpty).toSet();
    final baseStream = normalizedIds.isEmpty && (providerId?.trim().isNotEmpty ?? false)
        ? _firestore
            .collectionGroup('repayments')
            .where('providerId', isEqualTo: providerId!.trim())
            .snapshots()
        : _firestore.collectionGroup('repayments').snapshots();

    return baseStream.map((snapshot) {
      final repayments = snapshot.docs
          .map(LoanRepaymentRecord.fromDoc)
          .where((item) {
            if (normalizedIds.isNotEmpty) {
              return normalizedIds.contains(item.applicationId);
            }
            if (providerId?.trim().isNotEmpty ?? false) {
              return item.providerId == providerId!.trim();
            }
            return true;
          })
          .where((item) => confirmedOnly ? item.status == 'confirmed' : true)
          .toList()
        ..sort((a, b) {
          final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return bDate.compareTo(aDate);
        });
      return repayments;
    });
  }

  Future<void> createLoanOfficer({
    required LoanAccessContext context,
    required String fullName,
    required String email,
    required String password,
    required String phone,
    required String jobTitle,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final secondaryAppName =
        'loan-officer-${DateTime.now().microsecondsSinceEpoch}';

    FirebaseApp? secondaryApp;
    try {
      secondaryApp = await Firebase.initializeApp(
        name: secondaryAppName,
        options: Firebase.app().options,
      );
      final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);
      final credential = await secondaryAuth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );

      final newUser = credential.user;
      if (newUser == null) {
        throw FirebaseAuthException(
          code: 'user-not-created',
          message: 'Firebase did not return a user for this loan officer.',
        );
      }

      await _firestore.collection('users').doc(newUser.uid).set({
        'accountType': 'loan_officer',
        'displayName': fullName.trim(),
        'email': normalizedEmail,
        'phone': phone.trim(),
        'jobTitle': jobTitle.trim(),
        'providerId': context.providerId,
        'providerName': context.providerName,
        'accountStatus': 'active',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await secondaryAuth.signOut();
      await SystemLogService.instance.log(
        action: 'create_loan_officer',
        what: 'Created loan officer account',
        where: 'LoanService.createLoanOfficer',
        metadata: {'officerUid': newUser.uid, 'email': normalizedEmail, 'providerId': context.providerId},
      );
    } finally {
      await secondaryApp?.delete();
    }
  }

  Future<void> setOfficerStatus({
    required String officerUid,
    required String status,
  }) async {
    await _firestore.collection('users').doc(officerUid).set({
      'accountStatus': status,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> createLoanApplication({
    required LoanAccessContext context,
    required String riderUid,
    required String riderName,
    required String riderPhone,
    required String ownerBusinessName,
    required String requestedAmount,
    required String purpose,
    String? assignedOfficerId,
    String? assignedOfficerName,
  }) async {
    final effectiveAssignedOfficerId = context.viewerAccountType == 'loan_officer'
        ? context.viewerUid
        : (assignedOfficerId ?? '').trim();
    final effectiveAssignedOfficerName = context.viewerAccountType == 'loan_officer'
        ? context.viewerName
        : (assignedOfficerName ?? '').trim();

    final riderProfile = await _loadRiderApplicationProfile(riderUid.trim());
    final requestedAmountValue = _readAmount(requestedAmount) ?? 0;
    final aiAssessment = evaluateLoanApplication(
      requestedAmount: requestedAmountValue,
      riderSnapshot: riderProfile.riderSnapshot,
      paymentSummary: riderProfile.paymentSummary,
      financeSummary: riderProfile.financeSummary,
    );

    await _firestore.collection('loanApplications').add({
      'providerId': context.providerId,
      'providerName': context.providerName,
      'riderUid': riderUid.trim(),
      'riderName': riderName.trim(),
      'riderPhone': riderPhone.trim(),
      'ownerId': '',
      'ownerBusinessName': ownerBusinessName.trim(),
      'requestedAmount': requestedAmountValue,
      'approvedAmount': requestedAmountValue,
      'purpose': purpose.trim(),
      'assignedOfficerId': effectiveAssignedOfficerId,
      'assignedOfficerName': effectiveAssignedOfficerName,
      'status': 'submitted',
      'approvedByOfficerId': '',
      'approvedByOfficerName': '',
      'rejectedByOfficerId': '',
      'rejectedByOfficerName': '',
      'rejectionReason': '',
      'loanDuration': '',
      'interestAmount': 0,
      'totalPayableAmount': requestedAmountValue,
      'createdAt': FieldValue.serverTimestamp(),
      'confirmedAt': null,
      'disbursedAt': null,
      'decisionAt': null,
      'totalLoanRepaid': 0,
      'remainingLoanBalance': requestedAmountValue,
      'lastRepaymentAt': null,
      'riderSnapshot': riderProfile.riderSnapshot,
      'paymentSummary': riderProfile.paymentSummary,
      'financeSummary': riderProfile.financeSummary,
      'aiAssessment': aiAssessment.toMap(),
    });
    await SystemLogService.instance.log(
      action: 'create_loan_application',
      what: 'Loan application created',
      where: 'LoanService.createLoanApplication',
      metadata: {'providerId': context.providerId, 'riderUid': riderUid, 'requestedAmount': requestedAmount},
    );
  }

  Future<void> createRiderLoanApplication({
    required String riderUid,
    required String providerId,
    required String requestedAmount,
    required String purpose,
  }) async {
    final riderSnapshot = await _firestore.collection('users').doc(riderUid).get();
    final riderData = riderSnapshot.data() ?? <String, dynamic>{};
    if (riderData.isEmpty) {
      throw FirebaseAuthException(
        code: 'missing-rider',
        message: 'We could not load the rider profile for this application.',
      );
    }

    final providerSnapshot =
        await _firestore.collection('users').doc(providerId).get();
    final providerData = providerSnapshot.data() ?? <String, dynamic>{};
    if (providerData.isEmpty) {
      throw FirebaseAuthException(
        code: 'missing-provider',
        message: 'The selected loan company could not be found.',
      );
    }

    final ownerId = ((riderData['ownerId'] as String?) ?? '').trim();
    Map<String, dynamic> ownerData = <String, dynamic>{};
    if (ownerId.isNotEmpty) {
      final ownerSnapshot = await _firestore.collection('users').doc(ownerId).get();
      ownerData = ownerSnapshot.data() ?? <String, dynamic>{};
    }

    final repaymentHistory =
        await PaymentService(firestore: _firestore, auth: _auth)
            .loadRiderPaymentSnapshot(riderUid);
    final incomesSnapshot = await _firestore
        .collection('users')
        .doc(riderUid)
        .collection('incomeRecords')
        .get();
    final expensesSnapshot = await _firestore
        .collection('users')
        .doc(riderUid)
        .collection('expenses')
        .get();

    final incomeDocs = incomesSnapshot.docs;
    final expenseDocs = expensesSnapshot.docs;
    final totalIncome = incomeDocs.fold<double>(
      0,
      (sum, doc) =>
          sum + (_readAmount(doc.data()['amount']) ?? _readAmount(doc.data()['incomeAmount']) ?? 0),
    );
    final totalExpenses = expenseDocs.fold<double>(
      0,
      (sum, doc) =>
          sum + (_readAmount(doc.data()['amount']) ?? _readAmount(doc.data()['expenseAmount']) ?? 0),
    );
    final confirmedPayments = repaymentHistory.history
        .where((record) => record.status == 'confirmed')
        .toList();
    final pendingPayments = repaymentHistory.history
        .where((record) => record.status != 'confirmed')
        .toList();
    final totalConfirmed = confirmedPayments.fold<double>(
      0,
      (sum, record) => sum + record.amountPaid,
    );

    final riderSnapshotData = <String, dynamic>{
      'displayName': riderData['displayName'],
      'name': riderData['name'],
      'email': riderData['email'],
      'phone': riderData['phone'],
      'ownerId': ownerId,
      'ownerBusinessName': ownerData['businessName'] ?? riderData['businessName'],
      'plateNumber': riderData['plateNumber'],
      'dailyRepayment': riderData['dailyRepayment'],
      'totalLoan': riderData['totalLoan'],
      'totalPaid': riderData['totalPaid'],
      'totalLoanBalance': riderData['totalLoanBalance'],
      'accountStatus': riderData['accountStatus'],
      'identityVerified': riderData['identityVerified'],
      'consistencyScore': riderData['consistencyScore'],
      'lifetimeConsistencyScore': riderData['lifetimeConsistencyScore'],
      'experienceYears': riderData['experienceYears'],
      'completedContracts': riderData['completedContracts'],
      'motorcycleModel': riderData['motorcycleModel'],
      'contractDuration': riderData['contractDuration'],
      'contractStartDate': riderData['contractStartDate'],
      'profilePictureUrl': riderData['profilePictureUrl'],
      'drivingLicenseUrl': riderData['drivingLicenseUrl'],
      'nidaUrl': riderData['nidaUrl'],
      'languagePreference': riderData['languagePreference'],
    }..removeWhere((key, value) => value == null);

    final paymentSummary = <String, dynamic>{
      'confirmedCount': confirmedPayments.length,
      'pendingCount': pendingPayments.length,
      'totalConfirmedPaid': totalConfirmed,
      'dailyTarget': repaymentHistory.dailyTarget,
      'carryOverAmount': repaymentHistory.carryOverAmount,
      'totalDueToday': repaymentHistory.totalDue,
      'remainingAmountToday': repaymentHistory.remainingAmount,
      'paymentColorMark': repaymentHistory.colorMark,
      'recentPayments': confirmedPayments.take(12).map((record) {
        return {
          'amountPaid': record.amountPaid,
          'status': record.status,
          'dueDate': Timestamp.fromDate(record.dueDate),
          'createdAt': Timestamp.fromDate(record.createdAt),
          'confirmedAt': record.confirmedAt == null
              ? null
              : Timestamp.fromDate(record.confirmedAt!),
          'remainingAmount': record.remainingAmount,
          'colorMark': record.colorMark,
        };
      }).toList(),
    };

    final financeSummary = <String, dynamic>{
      'incomeRecordCount': incomeDocs.length,
      'expenseRecordCount': expenseDocs.length,
      'totalIncome': totalIncome,
      'totalExpenses': totalExpenses,
      'netRecordedIncome': totalIncome - totalExpenses,
    };

    final riderName = ((riderData['displayName'] as String?) ??
            (riderData['name'] as String?) ??
            'Rider')
        .trim();
    final riderPhone = ((riderData['phone'] as String?) ?? '--').trim();
    final ownerBusinessName = ((ownerData['businessName'] as String?) ??
            (riderData['businessName'] as String?) ??
            '--')
        .trim();
    final providerName = ((providerData['displayName'] as String?) ??
            (providerData['businessName'] as String?) ??
            'Loan Company')
        .trim();

    final requestedAmountValue = _readAmount(requestedAmount) ?? 0;
    final aiAssessment = evaluateLoanApplication(
      requestedAmount: requestedAmountValue,
      riderSnapshot: riderSnapshotData,
      paymentSummary: paymentSummary,
      financeSummary: financeSummary,
    );

    final applicationRef = await _firestore.collection('loanApplications').add({
      'providerId': providerId,
      'providerName': providerName,
      'riderUid': riderUid,
      'riderName': riderName,
      'riderPhone': riderPhone,
      'ownerId': ownerId,
      'ownerBusinessName': ownerBusinessName,
      'requestedAmount': requestedAmountValue,
      'approvedAmount': requestedAmountValue,
      'purpose': purpose.trim(),
      'assignedOfficerId': '',
      'assignedOfficerName': '',
      'status': 'submitted',
      'approvedByOfficerId': '',
      'approvedByOfficerName': '',
      'rejectedByOfficerId': '',
      'rejectedByOfficerName': '',
      'rejectionReason': '',
      'loanDuration': '',
      'interestAmount': 0,
      'totalPayableAmount': requestedAmountValue,
      'createdAt': FieldValue.serverTimestamp(),
      'confirmedAt': null,
      'disbursedAt': null,
      'decisionAt': null,
      'totalLoanRepaid': 0,
      'remainingLoanBalance': requestedAmountValue,
      'lastRepaymentAt': null,
      'riderSnapshot': riderSnapshotData,
      'paymentSummary': paymentSummary,
      'financeSummary': financeSummary,
      'aiAssessment': aiAssessment.toMap(),
    });

    await applicationRef.collection('messages').add({
      'senderUid': riderUid,
      'senderName': riderName,
      'senderRole': 'rider',
      'text':
          'Loan application submitted. All available rider system details were attached automatically for review.',
      'createdAt': FieldValue.serverTimestamp(),
    });
    await SystemLogService.instance.log(
      action: 'create_rider_loan_application',
      what: 'Rider submitted loan application',
      where: 'LoanService.createRiderLoanApplication',
      metadata: {'applicationRef': applicationRef.id, 'riderUid': riderUid, 'providerId': providerId, 'requestedAmount': requestedAmount},
    );
  }

  Future<void> setApplicationStatus({
    required LoanAccessContext context,
    required LoanApplicationRecord application,
    required String status,
    String? rejectionReason,
    String? loanDuration,
    double? interestAmount,
    double? approvedAmount,
  }) async {
    final normalizedStatus = _normalizeApplicationStatus(status);
    final trimmedReason = (rejectionReason ?? '').trim();
    final trimmedDuration = (loanDuration ?? '').trim();
    final safeInterest = interestAmount ?? application.interestAmount;
    final safeApprovedAmount = approvedAmount ?? application.approvedAmount;
    if (normalizedStatus == 'rejected' && trimmedReason.isEmpty) {
      throw FirebaseAuthException(
        code: 'missing-rejection-reason',
        message: 'A rejection reason is required before rejecting this application.',
      );
    }
    if (normalizedStatus == 'disbursed' && trimmedDuration.isEmpty) {
      throw FirebaseAuthException(
        code: 'missing-loan-duration',
        message: 'Loan duration is required before disbursing this loan.',
      );
    }
    if (normalizedStatus == 'disbursed' && safeInterest < 0) {
      throw FirebaseAuthException(
        code: 'invalid-interest',
        message: 'Interest amount cannot be negative.',
      );
    }
    if (normalizedStatus == 'disbursed' && safeApprovedAmount <= 0) {
      throw FirebaseAuthException(
        code: 'invalid-approved-amount',
        message: 'Approved amount must be greater than zero before disbursement.',
      );
    }
    if (normalizedStatus == 'disbursed' &&
        safeApprovedAmount > application.requestedAmount) {
      throw FirebaseAuthException(
        code: 'approved-amount-too-high',
        message: 'Approved amount cannot be higher than the rider request.',
      );
    }

    final totalPayable = normalizedStatus == 'disbursed'
        ? safeApprovedAmount + safeInterest
        : application.totalPayableAmount > 0
            ? application.totalPayableAmount
            : application.approvedAmount + application.interestAmount;

    final update = <String, dynamic>{
      'status': normalizedStatus,
      'updatedAt': FieldValue.serverTimestamp(),
      if (application.assignedOfficerId.isEmpty &&
          context.viewerAccountType == 'loan_officer')
        'assignedOfficerId': context.viewerUid,
      if (application.assignedOfficerName.isEmpty &&
          context.viewerAccountType == 'loan_officer')
        'assignedOfficerName': context.viewerName,
      if (normalizedStatus == 'under_review')
        'reviewStartedAt': FieldValue.serverTimestamp(),
      if (normalizedStatus == 'approved')
        'confirmedAt': FieldValue.serverTimestamp(),
      if (normalizedStatus == 'approved' || normalizedStatus == 'rejected')
        'decisionAt': FieldValue.serverTimestamp(),
      if (normalizedStatus == 'disbursed')
        'disbursedAt': FieldValue.serverTimestamp(),
      if (normalizedStatus == 'disbursed') 'approvedAmount': safeApprovedAmount,
      if (normalizedStatus == 'disbursed') 'loanDuration': trimmedDuration,
      if (normalizedStatus == 'disbursed') 'interestAmount': safeInterest,
      if (normalizedStatus == 'disbursed') 'totalPayableAmount': totalPayable,
      if (normalizedStatus == 'disbursed')
        'remainingLoanBalance':
            math.max(totalPayable - application.totalLoanRepaid, 0).toDouble(),
      if (normalizedStatus == 'approved') 'approvedByOfficerId': context.viewerUid,
      if (normalizedStatus == 'approved')
        'approvedByOfficerName': context.viewerName,
      if (normalizedStatus == 'approved') 'rejectedByOfficerId': '',
      if (normalizedStatus == 'approved') 'rejectedByOfficerName': '',
      if (normalizedStatus == 'approved') 'rejectionReason': '',
      if (normalizedStatus == 'rejected') 'rejectedByOfficerId': context.viewerUid,
      if (normalizedStatus == 'rejected')
        'rejectedByOfficerName': context.viewerName,
      if (normalizedStatus == 'rejected') 'rejectionReason': trimmedReason,
    };

    await _firestore
        .collection('loanApplications')
        .doc(application.id)
        .set(update, SetOptions(merge: true));
    await SystemLogService.instance.log(
      action: 'update_application_status',
      what: 'Loan application status changed',
      where: 'LoanService.setApplicationStatus',
      metadata: {'applicationId': application.id, 'status': normalizedStatus, 'actorUid': context.viewerUid},
    );
  }

  Future<void> confirmApplication({
    required LoanAccessContext context,
    required LoanApplicationRecord application,
  }) async {
    await setApplicationStatus(
      context: context,
      application: application,
      status: 'approved',
    );
  }

  Future<void> markApplicationDisbursed({
    required LoanAccessContext context,
    required LoanApplicationRecord application,
  }) async {
    await setApplicationStatus(
      context: context,
      application: application,
      status: 'disbursed',
    );
  }

  Future<void> sendMessage({
    required String applicationId,
    required String senderUid,
    required String senderName,
    required String senderRole,
    required String text,
  }) async {
    final cleanText = text.trim();
    if (cleanText.isEmpty) {
      return;
    }
    await _firestore
        .collection('loanApplications')
        .doc(applicationId)
        .collection('messages')
        .add({
      'senderUid': senderUid,
      'senderName': senderName,
      'senderRole': senderRole.trim().toLowerCase(),
      'text': cleanText,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await SystemLogService.instance.log(
      action: 'loan_message',
      what: 'Message posted to loan application',
      where: 'LoanService.sendMessage',
      metadata: {'applicationId': applicationId, 'senderUid': senderUid},
    );
  }

  Future<void> submitLoanRepayment({
    required LoanApplicationRecord application,
    required String riderUid,
    required String riderName,
    required double amountPaid,
  }) async {
    if (amountPaid <= 0) {
      throw FirebaseAuthException(
        code: 'invalid-amount',
        message: 'Loan payment must be greater than zero.',
      );
    }
    final applicationRef =
        _firestore.collection('loanApplications').doc(application.id);
    final applicationSnap = await applicationRef.get();
    if (!applicationSnap.exists) {
      throw FirebaseAuthException(
        code: 'application-missing',
        message: 'This loan application no longer exists.',
      );
    }
    final currentData = applicationSnap.data() ?? <String, dynamic>{};
    final currentStatus = _normalizeApplicationStatus(currentData['status']);
    if (currentStatus != 'disbursed' && currentStatus != 'closed') {
      throw FirebaseAuthException(
        code: 'loan-not-disbursed',
        message: 'Loan payments can only be made after the loan is given out.',
      );
    }

    await applicationRef.collection('repayments').add({
      'applicationId': application.id,
      'providerId': application.providerId,
      'riderUid': riderUid,
      'riderName': riderName,
      'amountPaid': amountPaid,
      'status': 'pending',
      'approvedByOfficerId': '',
      'approvedByOfficerName': '',
      'approvedAt': null,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await SystemLogService.instance.log(
      action: 'submit_loan_repayment',
      what: 'Loan repayment submitted for approval',
      where: 'LoanService.submitLoanRepayment',
      metadata: {'applicationId': application.id, 'riderUid': riderUid, 'amountPaid': amountPaid},
    );
  }

  Future<void> approveLoanRepayment({
    required LoanAccessContext context,
    required LoanApplicationRecord application,
    required LoanRepaymentRecord repayment,
  }) async {
    final applicationRef =
        _firestore.collection('loanApplications').doc(application.id);
    final repaymentRef = applicationRef.collection('repayments').doc(repayment.id);

    await _firestore.runTransaction((transaction) async {
      final applicationSnap = await transaction.get(applicationRef);
      final repaymentSnap = await transaction.get(repaymentRef);
      if (!applicationSnap.exists || !repaymentSnap.exists) {
        throw FirebaseAuthException(
          code: 'repayment-missing',
          message: 'This loan payment record no longer exists.',
        );
      }

      final applicationData = applicationSnap.data() ?? <String, dynamic>{};
      final repaymentData = repaymentSnap.data() ?? <String, dynamic>{};
      final currentRepaymentStatus =
          _normalizeLoanRepaymentStatus(repaymentData['status']);
      if (currentRepaymentStatus == 'confirmed') {
        return;
      }

      final currentPaid = _readAmount(applicationData['totalLoanRepaid']) ?? 0;
      final totalPayable = _readAmount(applicationData['totalPayableAmount']) ??
          ((_readAmount(applicationData['approvedAmount']) ??
                  _readAmount(applicationData['requestedAmount']) ??
                  0) +
              (_readAmount(applicationData['interestAmount']) ?? 0));
      final approvedPaymentAmount = _readAmount(repaymentData['amountPaid']) ?? 0;
      final newPaid = currentPaid + approvedPaymentAmount;
      final remaining = math.max(totalPayable - newPaid, 0).toDouble();

      transaction.set(repaymentRef, {
        'status': 'confirmed',
        'approvedByOfficerId': context.viewerUid,
        'approvedByOfficerName': context.viewerName,
        'approvedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      transaction.set(applicationRef, {
        'totalLoanRepaid': newPaid,
        'remainingLoanBalance': remaining,
        'status': remaining <= 0 ? 'closed' : 'disbursed',
        'lastRepaymentAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });

    await SystemLogService.instance.log(
      action: 'approve_loan_repayment',
      what: 'Loan repayment approved',
      where: 'LoanService.approveLoanRepayment',
      metadata: {
        'applicationId': application.id,
        'repaymentId': repayment.id,
        'actorUid': context.viewerUid,
      },
    );
  }

  Future<_RiderApplicationProfile> _loadRiderApplicationProfile(
    String riderUid,
  ) async {
    if (riderUid.isEmpty) {
      return const _RiderApplicationProfile(
        riderSnapshot: <String, dynamic>{},
        paymentSummary: <String, dynamic>{},
        financeSummary: <String, dynamic>{},
      );
    }

    final riderSnapshot = await _firestore.collection('users').doc(riderUid).get();
    final riderData = riderSnapshot.data() ?? <String, dynamic>{};
    if (riderData.isEmpty) {
      return const _RiderApplicationProfile(
        riderSnapshot: <String, dynamic>{},
        paymentSummary: <String, dynamic>{},
        financeSummary: <String, dynamic>{},
      );
    }

    final repaymentHistory =
        await PaymentService(firestore: _firestore, auth: _auth)
            .loadRiderPaymentSnapshot(riderUid);
    final incomesSnapshot = await _firestore
        .collection('users')
        .doc(riderUid)
        .collection('incomeRecords')
        .get();
    final expensesSnapshot = await _firestore
        .collection('users')
        .doc(riderUid)
        .collection('expenses')
        .get();

    final incomeDocs = incomesSnapshot.docs;
    final expenseDocs = expensesSnapshot.docs;
    final totalIncome = incomeDocs.fold<double>(
      0,
      (sum, doc) =>
          sum + (_readAmount(doc.data()['amount']) ?? _readAmount(doc.data()['incomeAmount']) ?? 0),
    );
    final totalExpenses = expenseDocs.fold<double>(
      0,
      (sum, doc) =>
          sum + (_readAmount(doc.data()['amount']) ?? _readAmount(doc.data()['expenseAmount']) ?? 0),
    );
    final confirmedPayments = repaymentHistory.history
        .where((record) => record.status == 'confirmed')
        .toList();
    final pendingPayments = repaymentHistory.history
        .where((record) => record.status != 'confirmed')
        .toList();
    final totalConfirmed = confirmedPayments.fold<double>(
      0,
      (sum, record) => sum + record.amountPaid,
    );

    final riderSnapshotData = <String, dynamic>{
      'displayName': riderData['displayName'],
      'name': riderData['name'],
      'email': riderData['email'],
      'phone': riderData['phone'],
      'ownerId': riderData['ownerId'],
      'ownerBusinessName': riderData['businessName'],
      'plateNumber': riderData['plateNumber'],
      'dailyRepayment': riderData['dailyRepayment'],
      'totalLoan': riderData['totalLoan'],
      'totalPaid': riderData['totalPaid'],
      'totalLoanBalance': riderData['totalLoanBalance'],
      'accountStatus': riderData['accountStatus'],
      'identityVerified': riderData['identityVerified'],
      'consistencyScore': riderData['consistencyScore'],
      'lifetimeConsistencyScore': riderData['lifetimeConsistencyScore'],
      'experienceYears': riderData['experienceYears'],
      'completedContracts': riderData['completedContracts'],
      'motorcycleModel': riderData['motorcycleModel'],
      'contractDuration': riderData['contractDuration'],
      'contractStartDate': riderData['contractStartDate'],
      'profilePictureUrl': riderData['profilePictureUrl'],
      'drivingLicenseUrl': riderData['drivingLicenseUrl'],
      'nidaUrl': riderData['nidaUrl'],
      'languagePreference': riderData['languagePreference'],
    }..removeWhere((key, value) => value == null);

    final paymentSummary = <String, dynamic>{
      'confirmedCount': confirmedPayments.length,
      'pendingCount': pendingPayments.length,
      'totalConfirmedPaid': totalConfirmed,
      'dailyTarget': repaymentHistory.dailyTarget,
      'carryOverAmount': repaymentHistory.carryOverAmount,
      'totalDueToday': repaymentHistory.totalDue,
      'remainingAmountToday': repaymentHistory.remainingAmount,
      'paymentColorMark': repaymentHistory.colorMark,
    };

    final financeSummary = <String, dynamic>{
      'incomeRecordCount': incomeDocs.length,
      'expenseRecordCount': expenseDocs.length,
      'totalIncome': totalIncome,
      'totalExpenses': totalExpenses,
      'netRecordedIncome': totalIncome - totalExpenses,
    };

    return _RiderApplicationProfile(
      riderSnapshot: riderSnapshotData,
      paymentSummary: paymentSummary,
      financeSummary: financeSummary,
    );
  }
}

class _RiderApplicationProfile {
  const _RiderApplicationProfile({
    required this.riderSnapshot,
    required this.paymentSummary,
    required this.financeSummary,
  });

  final Map<String, dynamic> riderSnapshot;
  final Map<String, dynamic> paymentSummary;
  final Map<String, dynamic> financeSummary;
}

String _normalizeApplicationStatus(dynamic value) {
  final raw = (value as String? ?? 'submitted').trim().toLowerCase();
  switch (raw) {
    case 'pending':
    case 'processing':
      return 'submitted';
    case 'confirmed':
      return 'approved';
    case 'submitted':
    case 'under_review':
    case 'approved':
    case 'rejected':
    case 'disbursed':
    case 'closed':
      return raw;
    default:
      return 'submitted';
  }
}

String _normalizeLoanRepaymentStatus(dynamic value) {
  final raw = (value as String? ?? 'confirmed').trim().toLowerCase();
  switch (raw) {
    case 'pending':
    case 'confirmed':
    case 'rejected':
      return raw;
    default:
      return 'confirmed';
  }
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

double _roundToNearestThousands(double value) {
  if (value <= 0) {
    return 0;
  }
  return (value / 1000).roundToDouble() * 1000;
}

String _formatMoneyText(double value) {
  final rounded = value.round().toString();
  final chars = rounded.split('').reversed.toList();
  final buffer = StringBuffer();
  for (var i = 0; i < chars.length; i++) {
    if (i > 0 && i % 3 == 0) {
      buffer.write(',');
    }
    buffer.write(chars[i]);
  }
  return buffer.toString().split('').reversed.join();
}
