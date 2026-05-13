import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEAF6FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFEAF6FF),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Admin Dashboard',
          style: TextStyle(
            color: Color(0xFF4DA8DA),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('users').snapshots(),
          builder: (context, usersSnapshot) {
            if (usersSnapshot.hasError) {
              return const _AdminShell(
                child: _AdminStateCard(
                  title: 'Users could not load',
                  message: 'The dashboard could not read user records from Firestore.',
                  icon: Icons.cloud_off_outlined,
                ),
              );
            }

            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance.collection('repayments').snapshots(),
              builder: (context, repaymentsSnapshot) {
                if (repaymentsSnapshot.hasError) {
                  return const _AdminShell(
                    child: _AdminStateCard(
                      title: 'Repayments could not load',
                      message:
                          'The dashboard could not read repayment records from Firestore.',
                      icon: Icons.payments_outlined,
                    ),
                  );
                }

                final isLoading = usersSnapshot.connectionState == ConnectionState.waiting ||
                    repaymentsSnapshot.connectionState == ConnectionState.waiting;
                if (isLoading &&
                    !usersSnapshot.hasData &&
                    !repaymentsSnapshot.hasData) {
                  return const _AdminShell(
                    child: _AdminStateCard(
                      title: 'Loading live system data',
                      message:
                          'Account counts, repayment totals, and recent activity will appear in a moment.',
                      icon: Icons.hourglass_top_outlined,
                    ),
                  );
                }

                final userDocs =
                    usersSnapshot.data?.docs ?? const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
                final repaymentDocs = repaymentsSnapshot.data?.docs ??
                    const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
                final data = _AdminDashboardData.fromSources(
                  userDocs: userDocs,
                  repaymentDocs: repaymentDocs,
                );

                return _AdminShell(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Hero(data: data),
                      const SizedBox(height: 20),
                      _SummaryGrid(data: data),
                      const SizedBox(height: 20),
                      _SectionCard(
                        title: 'Platform Health',
                        subtitle:
                            'Live account totals, repayment flow, and portfolio status across the whole system.',
                        child: _TwoColumnWrap(
                          spacing: 16,
                          runSpacing: 16,
                          children: [
                            _MiniMetricCard(
                              label: 'Total Accounts',
                              value: '${data.totalAccounts}',
                              hint: 'All admin, owner, and rider accounts',
                              accent: const Color(0xFF4DA8DA),
                            ),
                            _MiniMetricCard(
                              label: 'Owners',
                              value: '${data.totalOwners}',
                              hint: 'Registered owner accounts',
                              accent: const Color(0xFF2F9E6D),
                            ),
                            _MiniMetricCard(
                              label: 'Riders',
                              value: '${data.totalRiders}',
                              hint: 'Registered rider accounts',
                              accent: const Color(0xFFF4B942),
                            ),
                            _MiniMetricCard(
                              label: 'Admins',
                              value: '${data.totalAdmins}',
                              hint: 'Platform control accounts',
                              accent: const Color(0xFFD64541),
                            ),
                            _MiniMetricCard(
                              label: 'Active Accounts',
                              value: '${data.activeAccounts}',
                              hint: 'Accounts marked active',
                              accent: const Color(0xFF4DA8DA),
                            ),
                            _MiniMetricCard(
                              label: 'Disabled Accounts',
                              value: '${data.disabledAccounts}',
                              hint: 'Accounts currently disabled',
                              accent: const Color(0xFFF4B942),
                            ),
                            _MiniMetricCard(
                              label: 'Deleted Accounts',
                              value: '${data.deletedAccounts}',
                              hint: 'Accounts marked deleted',
                              accent: const Color(0xFFD64541),
                            ),
                            _MiniMetricCard(
                              label: 'Outstanding Balance',
                              value: '${data.outstandingBalanceLabel} TZS',
                              hint: 'Loan value still unpaid by riders',
                              accent: const Color(0xFF2F9E6D),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      _SectionCard(
                        title: 'Risk & Alerts',
                        subtitle:
                            'These live notes point to the areas that may need admin attention next.',
                        child: Column(
                          children: [
                            _InsightTile(
                              icon: Icons.warning_amber_rounded,
                              title: 'Pending Approvals',
                              description: data.pendingApprovalSummary,
                            ),
                            const SizedBox(height: 12),
                            _InsightTile(
                              icon: Icons.account_balance_wallet_outlined,
                              title: 'Collection Pressure',
                              description: data.collectionSummary,
                            ),
                            const SizedBox(height: 12),
                            _InsightTile(
                              icon: Icons.manage_accounts_outlined,
                              title: 'Account Supervision',
                              description: data.accountSummary,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      _SectionCard(
                        title: 'Today Across the Platform',
                        subtitle:
                            'A quick snapshot of the activity that has happened today from live repayment records.',
                        child: _TwoColumnWrap(
                          spacing: 16,
                          runSpacing: 16,
                          children: [
                            _MiniMetricCard(
                              label: 'Submitted Today',
                              value: '${data.submittedTodayCount}',
                              hint: 'Repayments created today',
                              accent: const Color(0xFF4DA8DA),
                            ),
                            _MiniMetricCard(
                              label: 'Confirmed Today',
                              value: '${data.confirmedTodayCount}',
                              hint: 'Repayments confirmed today',
                              accent: const Color(0xFF2F9E6D),
                            ),
                            _MiniMetricCard(
                              label: 'Submitted Value',
                              value: '${data.submittedTodayAmountLabel} TZS',
                              hint: 'Value submitted into the system today',
                              accent: const Color(0xFFF4B942),
                            ),
                            _MiniMetricCard(
                              label: 'Collected Today',
                              value: '${data.confirmedTodayAmountLabel} TZS',
                              hint: 'Confirmed value collected today',
                              accent: const Color(0xFFD64541),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      _SectionCard(
                        title: 'Recent Platform Activity',
                        subtitle:
                            'The latest account and repayment events across the whole app appear here for quick platform review.',
                        child: data.recentActivities.isEmpty
                            ? const Text(
                                'No platform activity has been recorded yet.',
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
                                  return _ActivityTile(activity: data.recentActivities[index]);
                                },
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

class _AdminDashboardData {
  _AdminDashboardData({
    required this.totalAccounts,
    required this.totalOwners,
    required this.totalRiders,
    required this.totalAdmins,
    required this.activeAccounts,
    required this.disabledAccounts,
    required this.deletedAccounts,
    required this.pendingRepayments,
    required this.confirmedRepayments,
    required this.totalLoanValue,
    required this.totalRecovered,
    required this.totalSubmittedAmount,
    required this.pendingAmount,
    required this.confirmedAmount,
    required this.outstandingBalance,
    required this.submittedTodayCount,
    required this.confirmedTodayCount,
    required this.submittedTodayAmount,
    required this.confirmedTodayAmount,
    required this.pendingApprovalSummary,
    required this.collectionSummary,
    required this.accountSummary,
    required this.recentActivities,
  });

  final int totalAccounts;
  final int totalOwners;
  final int totalRiders;
  final int totalAdmins;
  final int activeAccounts;
  final int disabledAccounts;
  final int deletedAccounts;
  final int pendingRepayments;
  final int confirmedRepayments;
  final double totalLoanValue;
  final double totalRecovered;
  final double totalSubmittedAmount;
  final double pendingAmount;
  final double confirmedAmount;
  final double outstandingBalance;
  final int submittedTodayCount;
  final int confirmedTodayCount;
  final double submittedTodayAmount;
  final double confirmedTodayAmount;
  final String pendingApprovalSummary;
  final String collectionSummary;
  final String accountSummary;
  final List<_AdminActivity> recentActivities;

  factory _AdminDashboardData.fromSources({
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> userDocs,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> repaymentDocs,
  }) {
    final users = userDocs.map((doc) => doc.data()).toList();
    final repayments = repaymentDocs
        .map((doc) => <String, dynamic>{
              ...doc.data(),
              '_docId': doc.id,
            })
        .toList();

    final riderUsers = users.where((data) => (data['accountType'] as String?) == 'rider').toList();
    final ownerUsers = users.where((data) => (data['accountType'] as String?) == 'owner').toList();
    final adminUsers = users.where((data) => (data['accountType'] as String?) == 'admin').toList();

    final activeAccounts =
        users.where((data) => ((data['accountStatus'] as String?) ?? 'active') == 'active').length;
    final disabledAccounts =
        users.where((data) => (data['accountStatus'] as String?) == 'disabled').length;
    final deletedAccounts =
        users.where((data) => (data['accountStatus'] as String?) == 'deleted').length;

    final pendingRepayments =
        repayments.where((data) => (data['status'] as String?) == 'pending').length;
    final confirmedRepayments =
        repayments.where((data) => (data['status'] as String?) == 'confirmed').length;

    final totalLoanValue = riderUsers.fold<double>(
      0,
      (sum, data) => sum + (_readAmount(data, const ['totalLoan', 'contractValue']) ?? 0),
    );
    final totalRecovered = riderUsers.fold<double>(
      0,
      (sum, data) =>
          sum + (_readAmount(data, const ['totalConfirmedPaid', 'totalPaid']) ?? 0),
    );

    final totalSubmittedAmount = repayments.fold<double>(
      0,
      (sum, data) => sum + (_readSingleAmount(data['amountPaid']) ?? 0),
    );
    final pendingAmount = repayments
        .where((data) => (data['status'] as String?) == 'pending')
        .fold<double>(0, (sum, data) => sum + (_readSingleAmount(data['amountPaid']) ?? 0));
    final confirmedAmount = repayments
        .where((data) => (data['status'] as String?) == 'confirmed')
        .fold<double>(0, (sum, data) => sum + (_readSingleAmount(data['amountPaid']) ?? 0));

    final outstandingBalance = math.max(totalLoanValue - totalRecovered, 0).toDouble();
    final today = _startOfDay(DateTime.now());

    final submittedTodayRecords = repayments.where((data) {
      final createdAt = _readSingleDate(data['createdAt']);
      return createdAt != null && _isSameDay(createdAt, today);
    }).toList();
    final confirmedTodayRecords = repayments.where((data) {
      final confirmedAt = _readSingleDate(data['confirmedAt']);
      return confirmedAt != null && _isSameDay(confirmedAt, today);
    }).toList();

    final submittedTodayAmount = submittedTodayRecords.fold<double>(
      0,
      (sum, data) => sum + (_readSingleAmount(data['amountPaid']) ?? 0),
    );
    final confirmedTodayAmount = confirmedTodayRecords.fold<double>(
      0,
      (sum, data) => sum + (_readSingleAmount(data['amountPaid']) ?? 0),
    );

    final recentActivities = <_AdminActivity>[
      ...repayments.map(_AdminActivity.fromRepayment),
      ...users.map(_AdminActivity.fromUser),
    ]..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    return _AdminDashboardData(
      totalAccounts: users.length,
      totalOwners: ownerUsers.length,
      totalRiders: riderUsers.length,
      totalAdmins: adminUsers.length,
      activeAccounts: activeAccounts,
      disabledAccounts: disabledAccounts,
      deletedAccounts: deletedAccounts,
      pendingRepayments: pendingRepayments,
      confirmedRepayments: confirmedRepayments,
      totalLoanValue: totalLoanValue,
      totalRecovered: totalRecovered,
      totalSubmittedAmount: totalSubmittedAmount,
      pendingAmount: pendingAmount,
      confirmedAmount: confirmedAmount,
      outstandingBalance: outstandingBalance,
      submittedTodayCount: submittedTodayRecords.length,
      confirmedTodayCount: confirmedTodayRecords.length,
      submittedTodayAmount: submittedTodayAmount,
      confirmedTodayAmount: confirmedTodayAmount,
      pendingApprovalSummary: pendingRepayments == 0
          ? 'No pending repayments are waiting for approval right now.'
          : '$pendingRepayments repayment submissions worth ${_formatCurrency(pendingAmount)} TZS are still waiting for owner confirmation.',
      collectionSummary: totalLoanValue <= 0
          ? 'No rider loan values have been recorded in the system yet.'
          : 'The platform has recovered ${_formatCurrency(totalRecovered)} TZS from ${_formatCurrency(totalLoanValue)} TZS, leaving ${_formatCurrency(outstandingBalance)} TZS outstanding.',
      accountSummary: disabledAccounts == 0 && deletedAccounts == 0
          ? 'All visible accounts are currently active.'
          : '$disabledAccounts disabled accounts and $deletedAccounts deleted accounts should be reviewed by admin.',
      recentActivities: recentActivities.take(8).toList(),
    );
  }

  String get totalLoanValueLabel => _formatCurrency(totalLoanValue);
  String get totalRecoveredLabel => _formatCurrency(totalRecovered);
  String get totalSubmittedAmountLabel => _formatCurrency(totalSubmittedAmount);
  String get pendingAmountLabel => _formatCurrency(pendingAmount);
  String get confirmedAmountLabel => _formatCurrency(confirmedAmount);
  String get outstandingBalanceLabel => _formatCurrency(outstandingBalance);
  String get submittedTodayAmountLabel => _formatCurrency(submittedTodayAmount);
  String get confirmedTodayAmountLabel => _formatCurrency(confirmedTodayAmount);
}

class _AdminActivity {
  const _AdminActivity({
    required this.color,
    required this.title,
    required this.subtitle,
    required this.timestamp,
  });

  final Color color;
  final String title;
  final String subtitle;
  final DateTime timestamp;

  factory _AdminActivity.fromRepayment(Map<String, dynamic> data) {
    final status = ((data['status'] as String?) ?? 'pending').trim();
    final amount = _readSingleAmount(data['amountPaid']) ?? 0;
    final riderName = (data['riderName'] as String?) ?? 'Rider';
    final createdAt = _readSingleDate(data['createdAt']) ?? DateTime.now();
    final ownerId = (data['ownerId'] as String?) ?? '--';
    final accent =
        status == 'confirmed' ? const Color(0xFF2F9E6D) : const Color(0xFFF4B942);
    return _AdminActivity(
      color: accent,
      title:
          '$riderName ${status == 'confirmed' ? 'confirmed' : 'submitted'} ${_formatCurrency(amount)} TZS',
      subtitle: 'Owner $ownerId | ${status.toUpperCase()} | ${_formatDateTime(createdAt)}',
      timestamp: createdAt,
    );
  }

  factory _AdminActivity.fromUser(Map<String, dynamic> data) {
    final accountType = ((data['accountType'] as String?) ?? 'user').trim();
    final accountStatus = ((data['accountStatus'] as String?) ?? 'active').trim();
    final createdAt = _readSingleDate(data['createdAt']) ?? DateTime.fromMillisecondsSinceEpoch(0);
    final displayName = ((data['displayName'] as String?) ??
            (data['name'] as String?) ??
            (data['businessName'] as String?) ??
            'User')
        .trim();
    final accent = switch (accountType) {
      'admin' => const Color(0xFFD64541),
      'owner' => const Color(0xFF4DA8DA),
      'rider' => const Color(0xFF2F9E6D),
      _ => const Color(0xFF5C8EAD),
    };
    return _AdminActivity(
      color: accent,
      title: '$displayName joined as ${accountType.toUpperCase()}',
      subtitle: 'Account status $accountStatus | ${_formatDateTime(createdAt)}',
      timestamp: createdAt,
    );
  }
}

class _AdminShell extends StatelessWidget {
  const _AdminShell({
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

class _AdminStateCard extends StatelessWidget {
  const _AdminStateCard({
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
      padding: const EdgeInsets.all(28),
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
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: const Color(0xFFF5FBFF),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(icon, color: const Color(0xFF4DA8DA)),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF24516A),
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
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

class _Hero extends StatelessWidget {
  const _Hero({
    required this.data,
  });

  final _AdminDashboardData data;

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
          const Text(
            'Platform Control Center',
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'A real-time view of accounts, collections, repayment flow, and portfolio recovery across the app.',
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
              _HeroPill(label: 'Accounts: ${data.totalAccounts}'),
              _HeroPill(label: 'Owners: ${data.totalOwners}'),
              _HeroPill(label: 'Riders: ${data.totalRiders}'),
              _HeroPill(label: 'Pending: ${data.pendingRepayments}'),
              _HeroPill(label: 'Recovered: ${data.totalRecoveredLabel} TZS'),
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

  final _AdminDashboardData data;

  @override
  Widget build(BuildContext context) {
    return _TwoColumnWrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        _SummaryCard(
          title: 'Pending Repayments',
          value: '${data.pendingRepayments}',
          subtitle: '${data.pendingAmountLabel} TZS waiting for approval',
          icon: Icons.hourglass_top_outlined,
          accent: const Color(0xFFD64541),
        ),
        _SummaryCard(
          title: 'Confirmed Repayments',
          value: '${data.confirmedRepayments}',
          subtitle: '${data.confirmedAmountLabel} TZS already approved',
          icon: Icons.verified_outlined,
          accent: const Color(0xFF2F9E6D),
        ),
        _SummaryCard(
          title: 'Platform Loan Value',
          value: '${data.totalLoanValueLabel} TZS',
          subtitle: 'Total recorded rider loan value',
          icon: Icons.request_quote_outlined,
          accent: const Color(0xFF4DA8DA),
        ),
        _SummaryCard(
          title: 'Recovered Amount',
          value: '${data.totalRecoveredLabel} TZS',
          subtitle: 'Confirmed repayments reflected on riders',
          icon: Icons.payments_outlined,
          accent: const Color(0xFFF4B942),
        ),
        _SummaryCard(
          title: 'Submitted Value',
          value: '${data.totalSubmittedAmountLabel} TZS',
          subtitle: 'All repayment submissions in Firestore',
          icon: Icons.receipt_long_outlined,
          accent: const Color(0xFF4DA8DA),
        ),
        _SummaryCard(
          title: 'Outstanding Balance',
          value: '${data.outstandingBalanceLabel} TZS',
          subtitle: 'Loan value still not recovered',
          icon: Icons.trending_down_outlined,
          accent: const Color(0xFFD64541),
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
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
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

  final _AdminActivity activity;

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

DateTime _startOfDay(DateTime value) => DateTime(value.year, value.month, value.day);

bool _isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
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
