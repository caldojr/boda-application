import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'report_file_saver.dart' as report_file_saver;
import 'services/business_service.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({
    super.key,
    required this.businessAccount,
  });

  final BusinessAccountRecord businessAccount;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  _OwnerReportRange _selectedRange = _OwnerReportRange.month;
  String? _busyDownloadKey;

  Future<void> _downloadGeneralReport(_OwnerReportData data) async {
    await _saveReportFile(
      fileName:
          '${_sanitizeFileName(widget.businessAccount.businessName)}-${_selectedRange.fileSlug}-general-report.csv',
      content: data.toGeneralReportCsv(
        businessName: widget.businessAccount.businessName,
      ),
      busyKey: 'general',
      successMessage: 'General report downloaded successfully.',
    );
  }

  Future<void> _downloadRiderReport(
    _OwnerReportData data,
    _OwnerRiderReportRow rider,
  ) async {
    await _saveReportFile(
      fileName:
          '${_sanitizeFileName(rider.name)}-${_selectedRange.fileSlug}-rider-report.csv',
      content: data.toRiderReportCsv(
        businessName: widget.businessAccount.businessName,
        rider: rider,
      ),
      busyKey: rider.uid,
      successMessage: 'Rider report for ${rider.name} downloaded successfully.',
    );
  }

  Future<void> _saveReportFile({
    required String fileName,
    required String content,
    required String busyKey,
    required String successMessage,
  }) async {
    setState(() {
      _busyDownloadKey = busyKey;
    });

    try {
      final savedPath = await report_file_saver.saveTextFile(
        suggestedFileName: fileName,
        content: content,
      );

      if (!mounted) {
        return;
      }

      if (savedPath == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Report download was cancelled.'),
          ),
        );
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$successMessage Saved to $savedPath'),
        ),
      );
    } on UnsupportedError catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${error.message ?? 'Downloads are not supported here.'}'),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save the report: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _busyDownloadKey = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ownerUid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFEAF6FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFEAF6FF),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Owner Reports',
          style: TextStyle(
            color: Color(0xFF4DA8DA),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: ownerUid == null
            ? const _ReportShell(
                child: _StateCard(
                  title: 'Owner not signed in',
                  message: 'You must be signed in to generate owner reports.',
                  icon: Icons.person_off_outlined,
                ),
              )
            : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .where('ownerId', isEqualTo: ownerUid)
                    .snapshots(),
                builder: (context, ridersSnapshot) {
                  if (ridersSnapshot.hasError) {
                    return const _ReportShell(
                      child: _StateCard(
                        title: 'Riders could not load',
                        message: 'We could not load the rider accounts for this report.',
                        icon: Icons.cloud_off_outlined,
                      ),
                    );
                  }

                  return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('repayments')
                        .where('ownerId', isEqualTo: ownerUid)
                        .snapshots(),
                    builder: (context, repaymentsSnapshot) {
                      if (repaymentsSnapshot.hasError) {
                        return const _ReportShell(
                          child: _StateCard(
                            title: 'Repayments could not load',
                            message: 'We could not load repayment history for this report.',
                            icon: Icons.payments_outlined,
                          ),
                        );
                      }

                      final isLoading =
                          ridersSnapshot.connectionState == ConnectionState.waiting ||
                              repaymentsSnapshot.connectionState ==
                                  ConnectionState.waiting;
                      if (isLoading &&
                          !ridersSnapshot.hasData &&
                          !repaymentsSnapshot.hasData) {
                        return const _ReportShell(
                          child: _StateCard(
                            title: 'Generating report',
                            message: 'Preparing rider and repayment data for the owner report.',
                            icon: Icons.hourglass_top_rounded,
                          ),
                        );
                      }

                      final riderDocs = ridersSnapshot.data?.docs ?? const [];
                      final repaymentDocs = repaymentsSnapshot.data?.docs ?? const [];
                      final data = _OwnerReportData.fromSources(
                        businessAccount: widget.businessAccount,
                        riderDocs: riderDocs,
                        repaymentDocs: repaymentDocs,
                        range: _selectedRange,
                      );

                      return _ReportShell(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _ReportHero(
                              businessName: widget.businessAccount.businessName,
                              selectedRange: _selectedRange,
                              onRangeChanged: (value) {
                                setState(() {
                                  _selectedRange = value;
                                });
                              },
                              isDownloadingGeneral: _busyDownloadKey == 'general',
                              onDownloadGeneral: () => _downloadGeneralReport(data),
                            ),
                            const SizedBox(height: 20),
                            _SummaryGrid(data: data),
                            const SizedBox(height: 20),
                            _SectionCard(
                              title: 'General Business Report',
                              subtitle:
                                  'This section summarizes the owner portfolio, payment movement, and rider status for the selected reporting range.',
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 16,
                                    runSpacing: 16,
                                    children: [
                                      _MiniMetricCard(
                                        label: 'Submitted Payments',
                                        value: '${data.rangeSubmittedCount}',
                                        hint:
                                            '${data.rangeSubmittedAmountLabel} TZS submitted in this period',
                                        accent: const Color(0xFF4DA8DA),
                                      ),
                                      _MiniMetricCard(
                                        label: 'Confirmed Payments',
                                        value: '${data.rangeConfirmedCount}',
                                        hint:
                                            '${data.rangeConfirmedAmountLabel} TZS confirmed in this period',
                                        accent: const Color(0xFF2F9E6D),
                                      ),
                                      _MiniMetricCard(
                                        label: 'Pending Payments',
                                        value: '${data.rangePendingCount}',
                                        hint:
                                            '${data.rangePendingAmountLabel} TZS still pending',
                                        accent: const Color(0xFFF4B942),
                                      ),
                                      _MiniMetricCard(
                                        label: 'Disabled Riders',
                                        value: '${data.disabledRiders}',
                                        hint: 'Rider accounts currently disabled',
                                        accent: const Color(0xFFD64541),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),
                                  _InsightPanel(
                                    title: 'Owner Insight',
                                    items: [
                                      data.portfolioSummary,
                                      data.riskSummary,
                                      data.completionSummary,
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            _SectionCard(
                              title: 'Independent Rider Reports',
                              subtitle:
                                  'Each rider row shows current loan health and includes a direct download for an individual rider report.',
                              child: data.riders.isEmpty
                                  ? const Text(
                                      'No rider accounts are available for this owner yet.',
                                      style: TextStyle(
                                        color: Color(0xFF5C8EAD),
                                        fontSize: 14,
                                      ),
                                    )
                                  : Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${data.riders.length} riders included in this report window.',
                                          style: const TextStyle(
                                            color: Color(0xFF5C8EAD),
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        ListView.separated(
                                          shrinkWrap: true,
                                          physics:
                                              const NeverScrollableScrollPhysics(),
                                          itemCount: data.riders.length,
                                          separatorBuilder: (_, __) =>
                                              const SizedBox(height: 12),
                                          itemBuilder: (context, index) {
                                            final rider = data.riders[index];
                                            return _RiderReportTile(
                                              rider: rider,
                                              isDownloading:
                                                  _busyDownloadKey == rider.uid,
                                              rangeLabel: _selectedRange.label,
                                              onDownload: () =>
                                                  _downloadRiderReport(data, rider),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
      ),
    );
  }
}

enum _OwnerReportRange {
  today,
  week,
  month,
  all,
}

extension on _OwnerReportRange {
  String get label {
    switch (this) {
      case _OwnerReportRange.today:
        return 'Today';
      case _OwnerReportRange.week:
        return 'This Week';
      case _OwnerReportRange.month:
        return 'This Month';
      case _OwnerReportRange.all:
        return 'All Time';
    }
  }

  String get fileSlug {
    switch (this) {
      case _OwnerReportRange.today:
        return 'today';
      case _OwnerReportRange.week:
        return 'this-week';
      case _OwnerReportRange.month:
        return 'this-month';
      case _OwnerReportRange.all:
        return 'all-time';
    }
  }
}

class _OwnerReportData {
  _OwnerReportData({
    required this.generatedAt,
    required this.range,
    required this.riders,
    required this.totalRiders,
    required this.activeRiders,
    required this.disabledRiders,
    required this.totalLoaned,
    required this.totalRepaid,
    required this.outstandingBalance,
    required this.collectionRatePercent,
    required this.rangeSubmittedCount,
    required this.rangeConfirmedCount,
    required this.rangePendingCount,
    required this.rangeSubmittedAmount,
    required this.rangeConfirmedAmount,
    required this.rangePendingAmount,
    required this.portfolioSummary,
    required this.riskSummary,
    required this.completionSummary,
  });

  final DateTime generatedAt;
  final _OwnerReportRange range;
  final List<_OwnerRiderReportRow> riders;
  final int totalRiders;
  final int activeRiders;
  final int disabledRiders;
  final double totalLoaned;
  final double totalRepaid;
  final double outstandingBalance;
  final double? collectionRatePercent;
  final int rangeSubmittedCount;
  final int rangeConfirmedCount;
  final int rangePendingCount;
  final double rangeSubmittedAmount;
  final double rangeConfirmedAmount;
  final double rangePendingAmount;
  final String portfolioSummary;
  final String riskSummary;
  final String completionSummary;

  factory _OwnerReportData.fromSources({
    required BusinessAccountRecord businessAccount,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> riderDocs,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> repaymentDocs,
    required _OwnerReportRange range,
  }) {
    final generatedAt = DateTime.now();
    final rangeStart = _rangeStartFor(range, generatedAt);

    final riders = riderDocs
        .map((doc) => _OwnerRiderReportRow.fromDoc(doc))
        .where((rider) => rider.accountType == 'rider' || rider.accountType.isEmpty)
        .toList();
    final repayments = repaymentDocs
        .map(_OwnerRepaymentRecord.fromDoc)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final rangeRepayments = rangeStart == null
        ? repayments
        : repayments.where((record) => !record.effectiveDate.isBefore(rangeStart)).toList();
    final rangeConfirmed = rangeRepayments
        .where((record) => record.status == 'confirmed')
        .toList();
    final rangePending = rangeRepayments
        .where((record) => record.status == 'pending')
        .toList();

    final riderRows = riders.map((rider) {
      final riderRepayments = repayments.where((item) => item.riderUid == rider.uid).toList();
      final riderRangeRepayments =
          rangeRepayments.where((item) => item.riderUid == rider.uid).toList();
      final riderRangeConfirmed = riderRangeRepayments
          .where((item) => item.status == 'confirmed')
          .toList();

      return rider.copyWith(
        rangeSubmittedCount: riderRangeRepayments.length,
        rangeConfirmedCount: riderRangeConfirmed.length,
        rangeSubmittedAmount: riderRangeRepayments.fold<double>(
          0,
          (sum, item) => sum + item.amountPaid,
        ),
        rangeConfirmedAmount: riderRangeConfirmed.fold<double>(
          0,
          (sum, item) => sum + item.amountPaid,
        ),
        recentRepayments:
            (riderRangeRepayments.isEmpty ? riderRepayments : riderRangeRepayments)
                .take(8)
                .toList(),
      );
    }).toList()
      ..sort((a, b) {
        final balanceCompare = b.currentBalance.compareTo(a.currentBalance);
        if (balanceCompare != 0) {
          return balanceCompare;
        }
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });

    final totalLoaned = riderRows.fold<double>(0, (sum, rider) => sum + (rider.totalLoan ?? 0));
    final totalRepaid = riderRows.fold<double>(0, (sum, rider) => sum + (rider.totalPaid ?? 0));
    final outstandingBalance =
        riderRows.fold<double>(0, (sum, rider) => sum + rider.currentBalance);
    final collectionRatePercent = totalLoaned <= 0
        ? null
        : ((totalRepaid / totalLoaned) * 100).clamp(0, 100).toDouble();
    final activeRiders =
        riderRows.where((rider) => rider.accountStatus == 'active').length;
    final disabledRiders =
        riderRows.where((rider) => rider.accountStatus == 'disabled').length;
    final atRisk = riderRows.where((rider) => rider.isAtRisk).toList();
    final nearCompletion = riderRows.where((rider) => rider.isNearCompletion).toList();

    return _OwnerReportData(
      generatedAt: generatedAt,
      range: range,
      riders: riderRows,
      totalRiders: riderRows.length,
      activeRiders: activeRiders,
      disabledRiders: disabledRiders,
      totalLoaned: totalLoaned,
      totalRepaid: totalRepaid,
      outstandingBalance: outstandingBalance,
      collectionRatePercent: collectionRatePercent,
      rangeSubmittedCount: rangeRepayments.length,
      rangeConfirmedCount: rangeConfirmed.length,
      rangePendingCount: rangePending.length,
      rangeSubmittedAmount:
          rangeRepayments.fold<double>(0, (sum, item) => sum + item.amountPaid),
      rangeConfirmedAmount:
          rangeConfirmed.fold<double>(0, (sum, item) => sum + item.amountPaid),
      rangePendingAmount:
          rangePending.fold<double>(0, (sum, item) => sum + item.amountPaid),
      portfolioSummary:
          '${businessAccount.businessName} has $activeRiders active riders out of ${riderRows.length} total, with ${_formatCurrency(outstandingBalance)} TZS still outstanding.',
      riskSummary: atRisk.isEmpty
          ? 'No rider is currently flagged as high risk in this reporting period.'
          : '${atRisk.length} rider${atRisk.length == 1 ? '' : 's'} need follow-up, led by ${atRisk.take(3).map((rider) => rider.name).join(', ')}.',
      completionSummary: nearCompletion.isEmpty
          ? 'No rider is close to completing the current loan yet.'
          : '${nearCompletion.length} rider${nearCompletion.length == 1 ? '' : 's'} are near completion, including ${nearCompletion.take(3).map((rider) => rider.name).join(', ')}.',
    );
  }

  String get totalLoanedLabel => _formatCurrency(totalLoaned);
  String get totalRepaidLabel => _formatCurrency(totalRepaid);
  String get outstandingBalanceLabel => _formatCurrency(outstandingBalance);
  String get collectionRateLabel =>
      collectionRatePercent == null ? '--' : '${collectionRatePercent!.round()}%';
  String get rangeSubmittedAmountLabel => _formatCurrency(rangeSubmittedAmount);
  String get rangeConfirmedAmountLabel => _formatCurrency(rangeConfirmedAmount);
  String get rangePendingAmountLabel => _formatCurrency(rangePendingAmount);

  String toGeneralReportCsv({
    required String businessName,
  }) {
    final rows = <List<String>>[
      ['Owner Report', businessName],
      ['Generated At', _formatDateTime(generatedAt)],
      ['Range', range.label],
      [''],
      ['Summary'],
      ['Total Riders', '$totalRiders'],
      ['Active Riders', '$activeRiders'],
      ['Disabled Riders', '$disabledRiders'],
      ['Total Loaned (TZS)', totalLoaned.toStringAsFixed(0)],
      ['Total Repaid (TZS)', totalRepaid.toStringAsFixed(0)],
      ['Outstanding Balance (TZS)', outstandingBalance.toStringAsFixed(0)],
      ['Collection Rate', collectionRateLabel],
      ['Submitted Payments', '$rangeSubmittedCount'],
      ['Submitted Amount (TZS)', rangeSubmittedAmount.toStringAsFixed(0)],
      ['Confirmed Payments', '$rangeConfirmedCount'],
      ['Confirmed Amount (TZS)', rangeConfirmedAmount.toStringAsFixed(0)],
      ['Pending Payments', '$rangePendingCount'],
      ['Pending Amount (TZS)', rangePendingAmount.toStringAsFixed(0)],
      [''],
      ['Rider Breakdown'],
      [
        'Rider Name',
        'Status',
        'Total Loan',
        'Total Repaid',
        'Balance',
        'Progress %',
        'Consistency %',
        'Submitted Count',
        'Confirmed Count',
        'Submitted Amount',
        'Confirmed Amount',
      ],
      ...riders.map((rider) => [
            rider.name,
            rider.accountStatus,
            _csvNumber(rider.totalLoan),
            _csvNumber(rider.totalPaid),
            rider.currentBalance.toStringAsFixed(0),
            _csvNumber(rider.progressPercent),
            _csvNumber(rider.consistencyScore),
            '${rider.rangeSubmittedCount}',
            '${rider.rangeConfirmedCount}',
            rider.rangeSubmittedAmount.toStringAsFixed(0),
            rider.rangeConfirmedAmount.toStringAsFixed(0),
          ]),
    ];

    return _toCsv(rows);
  }

  String toRiderReportCsv({
    required String businessName,
    required _OwnerRiderReportRow rider,
  }) {
    final rows = <List<String>>[
      ['Independent Rider Report', rider.name],
      ['Business', businessName],
      ['Generated At', _formatDateTime(generatedAt)],
      ['Range', range.label],
      [''],
      ['Rider Summary'],
      ['Rider UID', rider.uid],
      ['Email', rider.email],
      ['Phone', rider.phone],
      ['Status', rider.accountStatus],
      ['Plate Number', rider.plateNumber],
      ['Total Loan (TZS)', _csvNumber(rider.totalLoan)],
      ['Total Repaid (TZS)', _csvNumber(rider.totalPaid)],
      ['Balance Left (TZS)', rider.currentBalance.toStringAsFixed(0)],
      ['Progress %', _csvNumber(rider.progressPercent)],
      ['Consistency %', _csvNumber(rider.consistencyScore)],
      ['Submitted Payments', '${rider.rangeSubmittedCount}'],
      ['Confirmed Payments', '${rider.rangeConfirmedCount}'],
      ['Submitted Amount (TZS)', rider.rangeSubmittedAmount.toStringAsFixed(0)],
      ['Confirmed Amount (TZS)', rider.rangeConfirmedAmount.toStringAsFixed(0)],
      [''],
      ['Recent Repayment History'],
      ['Date', 'Status', 'Amount (TZS)'],
      ...rider.recentRepayments.map((payment) => [
            _formatDateTime(payment.effectiveDate),
            payment.status,
            payment.amountPaid.toStringAsFixed(0),
          ]),
    ];

    return _toCsv(rows);
  }
}

class _OwnerRiderReportRow {
  const _OwnerRiderReportRow({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.plateNumber,
    required this.accountType,
    required this.accountStatus,
    required this.totalLoan,
    required this.totalPaid,
    required this.totalLoanBalance,
    required this.consistencyScore,
    this.rangeSubmittedCount = 0,
    this.rangeConfirmedCount = 0,
    this.rangeSubmittedAmount = 0,
    this.rangeConfirmedAmount = 0,
    this.recentRepayments = const [],
  });

  final String uid;
  final String name;
  final String email;
  final String phone;
  final String plateNumber;
  final String accountType;
  final String accountStatus;
  final double? totalLoan;
  final double? totalPaid;
  final double? totalLoanBalance;
  final double? consistencyScore;
  final int rangeSubmittedCount;
  final int rangeConfirmedCount;
  final double rangeSubmittedAmount;
  final double rangeConfirmedAmount;
  final List<_OwnerRepaymentRecord> recentRepayments;

  factory _OwnerRiderReportRow.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    return _OwnerRiderReportRow(
      uid: doc.id,
      name: ((data['displayName'] as String?) ?? (data['name'] as String?) ?? 'Rider')
          .trim(),
      email: ((data['email'] as String?) ?? '--').trim(),
      phone: ((data['phone'] as String?) ?? '--').trim(),
      plateNumber: ((data['plateNumber'] as String?) ?? '--').trim(),
      accountType: ((data['accountType'] as String?) ?? '').trim().toLowerCase(),
      accountStatus:
          ((data['accountStatus'] as String?) ?? 'active').trim().toLowerCase(),
      totalLoan: _readAmount(
        data,
        const ['totalLoan', 'contractValue', 'totalContractValue'],
      ),
      totalPaid: _readAmount(
        data,
        const ['totalPaid', 'amountPaid', 'repaidAmount', 'totalConfirmedPaid'],
      ),
      totalLoanBalance: _readAmount(
        data,
        const ['totalLoanBalance', 'currentBalance', 'outstandingBalance', 'balanceOutstanding'],
      ),
      consistencyScore: _readAmount(
        data,
        const ['consistencyScore', 'lifetimeConsistencyScore', 'repaymentConsistency'],
      ),
    );
  }

  _OwnerRiderReportRow copyWith({
    int? rangeSubmittedCount,
    int? rangeConfirmedCount,
    double? rangeSubmittedAmount,
    double? rangeConfirmedAmount,
    List<_OwnerRepaymentRecord>? recentRepayments,
  }) {
    return _OwnerRiderReportRow(
      uid: uid,
      name: name,
      email: email,
      phone: phone,
      plateNumber: plateNumber,
      accountType: accountType,
      accountStatus: accountStatus,
      totalLoan: totalLoan,
      totalPaid: totalPaid,
      totalLoanBalance: totalLoanBalance,
      consistencyScore: consistencyScore,
      rangeSubmittedCount: rangeSubmittedCount ?? this.rangeSubmittedCount,
      rangeConfirmedCount: rangeConfirmedCount ?? this.rangeConfirmedCount,
      rangeSubmittedAmount: rangeSubmittedAmount ?? this.rangeSubmittedAmount,
      rangeConfirmedAmount: rangeConfirmedAmount ?? this.rangeConfirmedAmount,
      recentRepayments: recentRepayments ?? this.recentRepayments,
    );
  }

  double get currentBalance {
    if (totalLoanBalance != null) {
      return math.max(totalLoanBalance!, 0).toDouble();
    }
    if (totalLoan != null && totalPaid != null) {
      return math.max(totalLoan! - totalPaid!, 0).toDouble();
    }
    return 0;
  }

  double? get progressPercent {
    if (totalLoan == null || totalLoan == 0 || totalPaid == null) {
      return null;
    }
    return ((totalPaid! / totalLoan!) * 100).clamp(0, 100).toDouble();
  }

  bool get isAtRisk {
    final score = consistencyScore;
    return accountStatus == 'active' && currentBalance > 0 && (score == null || score < 75);
  }

  bool get isNearCompletion {
    final progress = progressPercent;
    return progress != null && progress >= 80;
  }
}

class _OwnerRepaymentRecord {
  const _OwnerRepaymentRecord({
    required this.riderUid,
    required this.riderName,
    required this.amountPaid,
    required this.status,
    required this.createdAt,
    required this.confirmedAt,
  });

  final String riderUid;
  final String riderName;
  final double amountPaid;
  final String status;
  final DateTime createdAt;
  final DateTime? confirmedAt;

  factory _OwnerRepaymentRecord.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    return _OwnerRepaymentRecord(
      riderUid: ((data['riderId'] as String?) ??
              (data['riderUid'] as String?) ??
              (data['userId'] as String?) ??
              '')
          .trim(),
      riderName: ((data['riderName'] as String?) ?? 'Rider').trim(),
      amountPaid: _readSingleAmount(data['amountPaid']) ?? 0,
      status: ((data['status'] as String?) ?? 'pending').trim().toLowerCase(),
      createdAt: _readSingleDate(data['createdAt']) ?? DateTime.now(),
      confirmedAt: _readSingleDate(data['confirmedAt']),
    );
  }

  DateTime get effectiveDate => confirmedAt ?? createdAt;
}

class _ReportHero extends StatelessWidget {
  const _ReportHero({
    required this.businessName,
    required this.selectedRange,
    required this.onRangeChanged,
    required this.isDownloadingGeneral,
    required this.onDownloadGeneral,
  });

  final String businessName;
  final _OwnerReportRange selectedRange;
  final ValueChanged<_OwnerReportRange> onRangeChanged;
  final bool isDownloadingGeneral;
  final Future<void> Function() onDownloadGeneral;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF7CC8F3),
            Color(0xFF4DA8DA),
          ],
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$businessName Reports',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Generate a general business report or download an independent rider report using the live rider and repayment data already in the system.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 220,
                child: DropdownButtonFormField<_OwnerReportRange>(
                  value: selectedRange,
                  dropdownColor: Colors.white,
                  decoration: InputDecoration(
                    labelText: 'Report Range',
                    labelStyle: const TextStyle(color: Colors.white),
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.18),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  items: _OwnerReportRange.values
                      .map(
                        (range) => DropdownMenuItem(
                          value: range,
                          child: Text(range.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      onRangeChanged(value);
                    }
                  },
                ),
              ),
              FilledButton.icon(
                onPressed: isDownloadingGeneral ? null : () async => onDownloadGeneral(),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF2A6F97),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                ),
                icon: Icon(
                  isDownloadingGeneral
                      ? Icons.hourglass_top_rounded
                      : Icons.download_outlined,
                ),
                label: Text(
                  isDownloadingGeneral
                      ? 'Saving Report...'
                      : 'Download General Report',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({
    required this.data,
  });

  final _OwnerReportData data;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        _SummaryCard(
          title: 'Total Riders',
          value: '${data.totalRiders}',
          subtitle: '${data.activeRiders} active riders in the portfolio',
          icon: Icons.group_outlined,
          accent: const Color(0xFF4DA8DA),
        ),
        _SummaryCard(
          title: 'Total Loaned',
          value: '${data.totalLoanedLabel} TZS',
          subtitle: 'Combined value issued across all riders',
          icon: Icons.request_quote_outlined,
          accent: const Color(0xFF2F9E6D),
        ),
        _SummaryCard(
          title: 'Total Repaid',
          value: '${data.totalRepaidLabel} TZS',
          subtitle: 'Recorded amount recovered so far',
          icon: Icons.payments_outlined,
          accent: const Color(0xFFF4B942),
        ),
        _SummaryCard(
          title: 'Outstanding Balance',
          value: '${data.outstandingBalanceLabel} TZS',
          subtitle: 'Current unpaid balance across riders',
          icon: Icons.account_balance_wallet_outlined,
          accent: const Color(0xFFD64541),
        ),
        _SummaryCard(
          title: 'Collection Rate',
          value: data.collectionRateLabel,
          subtitle: 'Overall repayment progress across the business',
          icon: Icons.pie_chart_outline,
          accent: const Color(0xFF24516A),
        ),
      ],
    );
  }
}

class _RiderReportTile extends StatelessWidget {
  const _RiderReportTile({
    required this.rider,
    required this.isDownloading,
    required this.rangeLabel,
    required this.onDownload,
  });

  final _OwnerRiderReportRow rider;
  final bool isDownloading;
  final String rangeLabel;
  final Future<void> Function() onDownload;

  @override
  Widget build(BuildContext context) {
    final accent = switch (rider.accountStatus) {
      'disabled' => const Color(0xFFF4B942),
      'deleted' => const Color(0xFFD64541),
      _ => rider.isAtRisk ? const Color(0xFFD64541) : const Color(0xFF2F9E6D),
    };

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FCFF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD7ECFA)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  rider.name,
                  style: const TextStyle(
                    color: Color(0xFF24516A),
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: accent.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${rider.accountStatus.toUpperCase()} | ${rider.progressPercent?.round() ?? 0}% COMPLETE',
                    style: TextStyle(
                      color: accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (rider.isAtRisk)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD64541).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'FOLLOW UP',
                      style: TextStyle(
                        color: Color(0xFFD64541),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Email: ${rider.email} | Phone: ${rider.phone} | Plate: ${rider.plateNumber}',
              style: const TextStyle(
                color: Color(0xFF5C8EAD),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 14,
              runSpacing: 10,
              children: [
                _MetricChip(label: 'Loan', value: '${_formatCurrency(rider.totalLoan ?? 0)} TZS'),
                _MetricChip(label: 'Repaid', value: '${_formatCurrency(rider.totalPaid ?? 0)} TZS'),
                _MetricChip(label: 'Balance', value: '${_formatCurrency(rider.currentBalance)} TZS'),
                _MetricChip(
                  label: 'Consistency',
                  value: rider.consistencyScore == null
                      ? '--'
                      : '${rider.consistencyScore!.round()}%',
                ),
                _MetricChip(
                  label: '$rangeLabel Submitted',
                  value:
                      '${rider.rangeSubmittedCount} | ${_formatCurrency(rider.rangeSubmittedAmount)} TZS',
                ),
                _MetricChip(
                  label: '$rangeLabel Confirmed',
                  value:
                      '${rider.rangeConfirmedCount} | ${_formatCurrency(rider.rangeConfirmedAmount)} TZS',
                ),
              ],
            ),
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                onPressed: isDownloading ? null : () async => onDownload(),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF4DA8DA),
                  foregroundColor: Colors.white,
                ),
                icon: Icon(
                  isDownloading
                      ? Icons.hourglass_top_rounded
                      : Icons.download_outlined,
                ),
                label: Text(
                  isDownloading
                      ? 'Saving Rider Report...'
                      : 'Download Rider Report',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD7ECFA)),
      ),
      child: Text(
        '$label: $value',
        style: const TextStyle(
          color: Color(0xFF24516A),
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _InsightPanel extends StatelessWidget {
  const _InsightPanel({
    required this.title,
    required this.items,
  });

  final String title;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FCFF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFD7ECFA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF24516A),
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          for (final item in items) ...[
            Text(
              item,
              style: const TextStyle(
                color: Color(0xFF5C8EAD),
                fontSize: 14,
                height: 1.5,
              ),
            ),
            if (item != items.last) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _ReportShell extends StatelessWidget {
  const _ReportShell({
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 980;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isWide ? 1160 : 940),
          child: child,
        ),
      ),
    );
  }
}

class _StateCard extends StatelessWidget {
  const _StateCard({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 52, color: const Color(0xFF4DA8DA)),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF24516A),
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF5C8EAD),
              fontSize: 15,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A5DADE2),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF4DA8DA),
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: const TextStyle(
              color: Color(0xFF6EBBE5),
              fontSize: 15,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.accent,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 250,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A5DADE2),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFF5FBFF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: accent),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF7AAFCB),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF24516A),
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: const TextStyle(
              color: Color(0xFF5C8EAD),
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniMetricCard extends StatelessWidget {
  const _MiniMetricCard({
    required this.label,
    required this.value,
    required this.hint,
    required this.accent,
  });

  final String label;
  final String value;
  final String hint;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FCFF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFD7ECFA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF7AAFCB),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF24516A),
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hint,
            style: const TextStyle(
              color: Color(0xFF5C8EAD),
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

double? _readAmount(Map<String, dynamic> data, List<String> keys) {
  for (final key in keys) {
    final parsed = _readSingleAmount(data[key]);
    if (parsed != null) {
      return parsed;
    }
  }
  return null;
}

double? _readSingleAmount(dynamic value) {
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

DateTime? _readSingleDate(dynamic value) {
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

DateTime? _rangeStartFor(_OwnerReportRange range, DateTime now) {
  switch (range) {
    case _OwnerReportRange.today:
      return DateTime(now.year, now.month, now.day);
    case _OwnerReportRange.week:
      return DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: now.weekday - 1));
    case _OwnerReportRange.month:
      return DateTime(now.year, now.month);
    case _OwnerReportRange.all:
      return null;
  }
}

String _formatCurrency(double? value) {
  if (value == null) {
    return '--';
  }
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

String _formatDate(DateTime value) {
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '${value.year}-$month-$day';
}

String _formatDateTime(DateTime value) {
  final hour = value.hour.toString().padLeft(2, '0');
  final minute = value.minute.toString().padLeft(2, '0');
  return '${_formatDate(value)} $hour:$minute';
}

String _sanitizeFileName(String value) {
  final cleaned = value
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'-+'), '-')
      .replaceAll(RegExp(r'^-|-$'), '');
  return cleaned.isEmpty ? 'report' : cleaned;
}

String _csvNumber(double? value) {
  if (value == null) {
    return '';
  }
  return value.toStringAsFixed(0);
}

String _toCsv(List<List<String>> rows) {
  return rows
      .map(
        (row) => row
            .map((cell) => '"${cell.replaceAll('"', '""')}"')
            .join(','),
      )
      .join('\n');
}
