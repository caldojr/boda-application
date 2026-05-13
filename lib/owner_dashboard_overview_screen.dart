import 'dart:math' as math;

import 'package:boda/payments_screen.dart';
import 'package:boda/report_screen.dart';
import 'package:boda/users_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'services/business_service.dart';

class OwnerDashboardOverviewScreen extends StatelessWidget {
  const OwnerDashboardOverviewScreen({
    super.key,
    required this.businessAccount,
  });

  final BusinessAccountRecord businessAccount;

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
          'Owner Dashboard',
          style: TextStyle(
            color: Color(0xFF4DA8DA),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: ownerUid == null
            ? const _OverviewShell(
                child: _StateCard(
                  title: 'Owner not signed in',
                  message: 'You must be signed in to view the business dashboard.',
                  icon: Icons.person_off_outlined,
                ),
              )
            : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .where('ownerId', isEqualTo: ownerUid)
                    .snapshots(),
                builder: (context, ridersSnapshot) {
                  final riderDocs = ridersSnapshot.data?.docs ?? const [];

                  return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('repayments')
                        .where('ownerId', isEqualTo: ownerUid)
                        .snapshots(),
                    builder: (context, repaymentsSnapshot) {
                      final repaymentDocs = repaymentsSnapshot.data?.docs ?? const [];
                      final data = _OwnerDashboardData.fromSources(
                        businessAccount: businessAccount,
                        riderDocs: riderDocs,
                        repaymentDocs: repaymentDocs,
                      );

                      return _OverviewShell(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _HeroSection(data: data),
                            const SizedBox(height: 20),
                            _SummaryGrid(data: data),
                            const SizedBox(height: 20),
                            _SectionCard(
                              title: 'Payment Control',
                              subtitle:
                                  'These numbers tell you what needs attention today before cash flow starts drifting.',
                              child: _TwoColumnWrap(
                                spacing: 16,
                                runSpacing: 16,
                                children: [
                                  _MiniMetricCard(
                                    label: 'Pending Approvals',
                                    value: '${data.pendingApprovals}',
                                    hint: 'Rider submissions waiting for confirmation',
                                    accent: const Color(0xFFD64541),
                                  ),
                                  _MiniMetricCard(
                                    label: 'Confirmed Today',
                                    value: '${data.confirmedTodayCount}',
                                    hint: 'Payments confirmed today',
                                    accent: const Color(0xFF2F9E6D),
                                  ),
                                  _MiniMetricCard(
                                    label: 'Collected Today',
                                    value: '${data.collectedTodayLabel} TZS',
                                    hint: 'Confirmed value collected today',
                                    accent: const Color(0xFF4DA8DA),
                                  ),
                                  _MiniMetricCard(
                                    label: 'Overdue Riders',
                                    value: '${data.overdueRiderCount}',
                                    hint: 'Riders with outstanding loan pressure',
                                    accent: const Color(0xFFF4B942),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            _SectionCard(
                              title: 'Rider Health',
                              subtitle:
                                  'Use this section to spot strong performers, weak performers, and riders who may need support.',
                              child: Column(
                                children: [
                                  _InsightTile(
                                    icon: Icons.star_outline,
                                    title: 'Best Performing Riders',
                                    description: data.topPerformersSummary,
                                  ),
                                  const SizedBox(height: 12),
                                  _InsightTile(
                                    icon: Icons.warning_amber_rounded,
                                    title: 'Riders At Risk',
                                    description: data.riskRidersSummary,
                                  ),
                                  const SizedBox(height: 12),
                                  _InsightTile(
                                    icon: Icons.flag_outlined,
                                    title: 'Near Completion',
                                    description: data.nearCompletionSummary,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            _SectionCard(
                              title: 'Recent Activity',
                              subtitle:
                                  'The latest repayment actions appear here so the owner can quickly review business movement.',
                              child: data.recentActivities.isEmpty
                                  ? const Text(
                                      'No recent owner activity yet.',
                                      style: TextStyle(
                                        color: Color(0xFF5C8EAD),
                                        fontSize: 14,
                                      ),
                                    )
                                  : ListView.separated(
                                      shrinkWrap: true,
                                      physics: const NeverScrollableScrollPhysics(),
                                      itemCount: data.recentActivities.length,
                                      separatorBuilder: (_, __) =>
                                          const SizedBox(height: 12),
                                      itemBuilder: (context, index) {
                                        final activity = data.recentActivities[index];
                                        return _ActivityTile(activity: activity);
                                      },
                                    ),
                            ),
                            const SizedBox(height: 20),
                            _SectionCard(
                              title: 'Quick Actions',
                              subtitle:
                                  'Jump directly to the areas where the owner usually takes action next.',
                              child: Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children: [
                                  FilledButton.icon(
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (context) => const PaymentsScreen(),
                                        ),
                                      );
                                    },
                                    style: FilledButton.styleFrom(
                                      backgroundColor: const Color(0xFF4DA8DA),
                                      foregroundColor: Colors.white,
                                    ),
                                    icon: const Icon(Icons.approval_outlined),
                                    label: const Text('Approve Payments'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (context) => const UsersScreen(),
                                        ),
                                      );
                                    },
                                    icon: const Icon(Icons.group_outlined),
                                    label: const Text('Open Riders'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (context) => ReportScreen(
                                            businessAccount: businessAccount,
                                          ),
                                        ),
                                      );
                                    },
                                    icon: const Icon(Icons.assessment_outlined),
                                    label: const Text('Open Reports'),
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

class _OwnerDashboardData {
  _OwnerDashboardData({
    required this.businessName,
    required this.totalRiders,
    required this.activeRiders,
    required this.pendingApprovals,
    required this.collectedToday,
    required this.outstandingBalance,
    required this.atRiskRiders,
    required this.confirmedTodayCount,
    required this.overdueRiderCount,
    required this.totalLoaned,
    required this.totalRepaid,
    required this.collectionRatePercent,
    required this.topPerformersSummary,
    required this.riskRidersSummary,
    required this.nearCompletionSummary,
    required this.recentActivities,
  });

  final String businessName;
  final int totalRiders;
  final int activeRiders;
  final int pendingApprovals;
  final double collectedToday;
  final double outstandingBalance;
  final int atRiskRiders;
  final int confirmedTodayCount;
  final int overdueRiderCount;
  final double totalLoaned;
  final double totalRepaid;
  final double? collectionRatePercent;
  final String topPerformersSummary;
  final String riskRidersSummary;
  final String nearCompletionSummary;
  final List<_OwnerActivity> recentActivities;

  factory _OwnerDashboardData.fromSources({
    required BusinessAccountRecord businessAccount,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> riderDocs,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> repaymentDocs,
  }) {
    final riders = riderDocs
        .map((doc) => _OwnerRiderRecord.fromDoc(doc))
        .where((rider) => rider.accountType == 'rider' || rider.accountType.isEmpty)
        .toList();
    final repayments = repaymentDocs.map(_OwnerRepaymentRecord.fromDoc).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final today = _startOfDay(DateTime.now());
    final tomorrow = today.add(const Duration(days: 1));

    final activeRiders = riders.where((rider) => rider.accountStatus == 'active').length;
    final pendingApprovals = repayments.where((item) => item.status == 'pending').length;
    final confirmedToday = repayments.where((item) {
      if (item.status != 'confirmed') {
        return false;
      }
      final date = item.confirmedAt ?? item.createdAt;
      return !date.isBefore(today) && date.isBefore(tomorrow);
    }).toList();
    final collectedToday =
        confirmedToday.fold<double>(0, (sum, item) => sum + item.amountPaid);

    final totalLoaned = riders.fold<double>(0, (sum, rider) => sum + (rider.totalLoan ?? 0));
    final totalRepaid = riders.fold<double>(0, (sum, rider) => sum + (rider.totalPaid ?? 0));
    final outstandingBalance = riders.fold<double>(
      0,
      (sum, rider) => sum + rider.currentBalance,
    );
    final collectionRatePercent = totalLoaned <= 0
        ? null
        : ((totalRepaid / totalLoaned) * 100).clamp(0, 100).toDouble();

    final atRisk = riders.where((rider) {
      final score = rider.consistencyScore;
      return rider.accountStatus == 'active' && score != null && score < 75;
    }).toList()
      ..sort((a, b) => (a.consistencyScore ?? 100).compareTo(b.consistencyScore ?? 100));

    final nearCompletion = riders.where((rider) {
      if (rider.totalLoan == null || rider.totalLoan == 0) {
        return false;
      }
      final progress = rider.progressPercent;
      return progress != null && progress >= 80;
    }).toList()
      ..sort((a, b) => (b.progressPercent ?? 0).compareTo(a.progressPercent ?? 0));

    final topPerformers = riders.where((rider) {
      final score = rider.consistencyScore;
      return rider.accountStatus == 'active' && score != null && score >= 90;
    }).toList()
      ..sort((a, b) => (b.consistencyScore ?? 0).compareTo(a.consistencyScore ?? 0));

    final overdueRiderCount = riders.where((rider) {
      return rider.currentBalance > 0 &&
          rider.accountStatus == 'active' &&
          (rider.consistencyScore == null || rider.consistencyScore! < 75);
    }).length;

    final recentActivities = repayments.take(6).map((repayment) {
      final statusText = repayment.status == 'confirmed' ? 'confirmed' : 'submitted';
      return _OwnerActivity(
        color: repayment.status == 'confirmed'
            ? const Color(0xFF2F9E6D)
            : const Color(0xFFF4B942),
        title:
            '${repayment.riderName} $statusText ${_formatCurrency(repayment.amountPaid)} TZS',
        subtitle:
            '${_formatDateTime(repayment.createdAt)} | ${repayment.status.toUpperCase()}',
      );
    }).toList();

    return _OwnerDashboardData(
      businessName: businessAccount.businessName,
      totalRiders: riders.length,
      activeRiders: activeRiders,
      pendingApprovals: pendingApprovals,
      collectedToday: collectedToday,
      outstandingBalance: outstandingBalance,
      atRiskRiders: atRisk.length,
      confirmedTodayCount: confirmedToday.length,
      overdueRiderCount: overdueRiderCount,
      totalLoaned: totalLoaned,
      totalRepaid: totalRepaid,
      collectionRatePercent: collectionRatePercent,
      topPerformersSummary: topPerformers.isEmpty
          ? 'No rider has reached strong consistency yet.'
          : topPerformers
              .take(3)
              .map((rider) =>
                  '${rider.name} (${rider.consistencyScore?.round() ?? 0}% consistency)')
              .join(', '),
      riskRidersSummary: atRisk.isEmpty
          ? 'No active rider is currently flagged as high risk.'
          : atRisk
              .take(3)
              .map((rider) =>
                  '${rider.name} (${rider.consistencyScore?.round() ?? 0}% consistency)')
              .join(', '),
      nearCompletionSummary: nearCompletion.isEmpty
          ? 'No rider is close to completing the current loan yet.'
          : nearCompletion
              .take(3)
              .map((rider) =>
                  '${rider.name} (${rider.progressPercent?.round() ?? 0}% complete)')
              .join(', '),
      recentActivities: recentActivities,
    );
  }

  String get collectedTodayLabel => _formatCurrency(collectedToday);
  String get outstandingBalanceLabel => _formatCurrency(outstandingBalance);
  String get totalLoanedLabel => _formatCurrency(totalLoaned);
  String get totalRepaidLabel => _formatCurrency(totalRepaid);
  String get collectionRateLabel =>
      collectionRatePercent == null ? '--' : '${collectionRatePercent!.round()}%';
}

class _OwnerRiderRecord {
  const _OwnerRiderRecord({
    required this.name,
    required this.accountType,
    required this.accountStatus,
    required this.totalLoan,
    required this.totalPaid,
    required this.totalLoanBalance,
    required this.consistencyScore,
  });

  final String name;
  final String accountType;
  final String accountStatus;
  final double? totalLoan;
  final double? totalPaid;
  final double? totalLoanBalance;
  final double? consistencyScore;

  factory _OwnerRiderRecord.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    return _OwnerRiderRecord(
      name: ((data['displayName'] as String?) ?? (data['name'] as String?) ?? 'Rider').trim(),
      accountType: ((data['accountType'] as String?) ?? '').trim(),
      accountStatus: ((data['accountStatus'] as String?) ?? 'active').trim(),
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
}

class _OwnerRepaymentRecord {
  const _OwnerRepaymentRecord({
    required this.riderName,
    required this.amountPaid,
    required this.status,
    required this.createdAt,
    required this.confirmedAt,
  });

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
      riderName: (data['riderName'] as String?) ?? 'Rider',
      amountPaid: _readSingleAmount(data['amountPaid']) ?? 0,
      status: ((data['status'] as String?) ?? 'pending').trim(),
      createdAt: _readSingleDate(data['createdAt']) ?? DateTime.now(),
      confirmedAt: _readSingleDate(data['confirmedAt']),
    );
  }
}

class _OwnerActivity {
  const _OwnerActivity({
    required this.color,
    required this.title,
    required this.subtitle,
  });

  final Color color;
  final String title;
  final String subtitle;
}

class _OverviewShell extends StatelessWidget {
  const _OverviewShell({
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

class _HeroSection extends StatelessWidget {
  const _HeroSection({
    required this.data,
  });

  final _OwnerDashboardData data;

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
            data.businessName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'A live business snapshot showing riders, approvals, collections, and the accounts that need follow-up first.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _HeroPill(label: 'Total Riders: ${data.totalRiders}'),
              _HeroPill(label: 'Active Riders: ${data.activeRiders}'),
              _HeroPill(label: 'Pending: ${data.pendingApprovals}'),
              _HeroPill(label: 'At Risk: ${data.atRiskRiders}'),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({
    required this.label,
  });

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.18),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({
    required this.data,
  });

  final _OwnerDashboardData data;

  @override
  Widget build(BuildContext context) {
    return _TwoColumnWrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        _SummaryCard(
          title: 'Collected Today',
          value: '${data.collectedTodayLabel} TZS',
          subtitle: 'Confirmed repayments collected today',
          icon: Icons.payments_outlined,
          accent: const Color(0xFF2F9E6D),
        ),
        _SummaryCard(
          title: 'Outstanding Balance',
          value: '${data.outstandingBalanceLabel} TZS',
          subtitle: 'Remaining portfolio balance across riders',
          icon: Icons.account_balance_wallet_outlined,
          accent: const Color(0xFFD64541),
        ),
        _SummaryCard(
          title: 'Total Loaned',
          value: '${data.totalLoanedLabel} TZS',
          subtitle: 'Combined loan value issued to riders',
          icon: Icons.request_quote_outlined,
          accent: const Color(0xFF4DA8DA),
        ),
        _SummaryCard(
          title: 'Collection Rate',
          value: data.collectionRateLabel,
          subtitle: '${data.totalRepaidLabel} TZS recovered so far',
          icon: Icons.pie_chart_outline,
          accent: const Color(0xFFF4B942),
          progress: data.collectionRatePercent,
        ),
      ],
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
    this.progress,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final parts = value.split(' ');
    final mainValue = parts.isNotEmpty ? parts.first : value;
    final unit = parts.length > 1 ? parts.sublist(1).join(' ') : '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F24516A),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [accent.withOpacity(0.95), accent.withOpacity(0.7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withOpacity(0.18),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(icon, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF7AAFCB),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                mainValue,
                style: TextStyle(
                  color: const Color(0xFF123B4B),
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.4,
                ),
              ),
              if (unit.isNotEmpty) ...[
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    unit,
                    style: const TextStyle(
                      color: Color(0xFF5C8EAD),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            subtitle,
            style: const TextStyle(
              color: Color(0xFF5C8EAD),
              fontSize: 13,
              height: 1.4,
            ),
          ),
          if (progress != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: (progress! / 100).clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: const Color(0xFFF1F7FB),
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              progress == null ? '--' : '${progress!.round()}% collected',
              style: const TextStyle(
                color: Color(0xFF7AAFCB),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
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
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F123B4B),
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
        border: Border.all(color: const Color(0xFFF1F7FB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF7AAFCB),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          
          
          
          
          
          
          
          const SizedBox(height: 2),
          
          
          
          
          
          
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

class _TwoColumnWrap extends StatelessWidget {
  const _TwoColumnWrap({
    required this.children,
    this.spacing = 16,
    this.runSpacing = 16,
  });

  final List<Widget> children;
  final double spacing;
  final double runSpacing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final useTwoColumns = constraints.maxWidth >= 720;
        final itemWidth = useTwoColumns
            ? (constraints.maxWidth - spacing) / 2
            : constraints.maxWidth;
        return Wrap(
          spacing: spacing,
          runSpacing: runSpacing,
          children: children
              .map((child) => SizedBox(width: itemWidth, child: child))
              .toList(),
        );
      },
    );
  }
}

class _InsightTile extends StatelessWidget {
  const _InsightTile({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: const Color(0xFF4DA8DA)),
          ),
          const SizedBox(width: 14),
          Expanded(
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
                const SizedBox(height: 6),
                Text(
                  description,
                  style: const TextStyle(
                    color: Color(0xFF5C8EAD),
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({
    required this.activity,
  });

  final _OwnerActivity activity;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FCFF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD7ECFA)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 8,
            height: 84,
            decoration: BoxDecoration(
              color: activity.color,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                bottomLeft: Radius.circular(18),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    activity.title,
                    style: const TextStyle(
                      color: Color(0xFF24516A),
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    activity.subtitle,
                    style: const TextStyle(
                      color: Color(0xFF5C8EAD),
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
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

DateTime _startOfDay(DateTime value) {
  return DateTime(value.year, value.month, value.day);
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
