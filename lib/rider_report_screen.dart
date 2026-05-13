import 'dart:math' as math;

import 'package:boda/services/payment_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class RiderReportScreen extends StatelessWidget {
  const RiderReportScreen({
    super.key,
    required this.riderName,
    this.riderUid,
  });

  final String riderName;
  final String? riderUid;

  @override
  Widget build(BuildContext context) {
    final targetRiderUid = riderUid ?? FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFEAF6FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFEAF6FF),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Rider Report',
          style: TextStyle(
            color: Color(0xFF4DA8DA),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: targetRiderUid == null
            ? const _ReportShell(
                child: _StateCard(
                  title: 'Rider not found',
                  message: 'We could not identify which rider report to open.',
                  icon: Icons.person_off_outlined,
                ),
              )
            : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(targetRiderUid)
                    .snapshots(),
                builder: (context, riderSnapshot) {
                  if (!riderSnapshot.hasData) {
                    return const _ReportShell(
                      child: _StateCard(
                        title: 'Loading report',
                        message: 'Preparing rider profile and repayment insights.',
                        icon: Icons.hourglass_top_rounded,
                      ),
                    );
                  }

                  return StreamBuilder<List<RepaymentRecord>>(
                    stream: PaymentService().riderRepayments(targetRiderUid),
                    builder: (context, repaymentSnapshot) {
                      final history =
                          repaymentSnapshot.data ?? const <RepaymentRecord>[];

                      return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: FirebaseFirestore.instance
                            .collection('users')
                            .doc(targetRiderUid)
                            .collection('incomeRecords')
                            .orderBy('incomeDate', descending: true)
                            .snapshots(),
                        builder: (context, incomeSnapshot) {
                          final incomeDocs = incomeSnapshot.data?.docs ?? const [];
                          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                            stream: FirebaseFirestore.instance
                                .collection('users')
                                .doc(targetRiderUid)
                                .collection('expenses')
                                .orderBy('createdAt', descending: true)
                                .snapshots(),
                            builder: (context, expenseSnapshot) {
                              final expenseDocs =
                                  expenseSnapshot.data?.docs ?? const [];
                              final data = _RiderReportData.fromSources(
                                riderUid: targetRiderUid,
                                riderData: riderSnapshot.data?.data() ?? const {},
                                history: history,
                                incomeDocs: incomeDocs,
                                expenseDocs: expenseDocs,
                                fallbackRiderName: riderName,
                              );

                              return _ReportShell(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _ReportHero(data: data),
                                    const SizedBox(height: 20),
                                    _MetricsGrid(data: data),
                                    const SizedBox(height: 20),
                                    _SectionCard(
                                      title: 'Repayment Performance',
                                      subtitle:
                                          'A practical view of progress, consistency, and daily discipline.',
                                      child: Wrap(
                                        spacing: 16,
                                        runSpacing: 16,
                                        children: [
                                          _MiniMetricCard(
                                            label: 'Total Loan',
                                            value: data.totalLoanLabel,
                                            hint: 'Recorded contract amount',
                                            accent: const Color(0xFF4DA8DA),
                                          ),
                                          _MiniMetricCard(
                                            label: 'Total Paid',
                                            value: data.totalPaidLabel,
                                            hint: 'Confirmed repayment total',
                                            accent: const Color(0xFF2F9E6D),
                                          ),
                                          _MiniMetricCard(
                                            label: 'Balance Left',
                                            value: data.balanceLabel,
                                            hint: 'Remaining loan balance',
                                            accent: const Color(0xFFD64541),
                                          ),
                                          _MiniMetricCard(
                                            label: 'Daily Target',
                                            value: data.dailyTargetLabel,
                                            hint: 'Expected payment per day',
                                            accent: const Color(0xFFF4B942),
                                          ),
                                          _MiniMetricCard(
                                            label: 'Consistency',
                                            value: data.consistencyLabel,
                                            hint:
                                                '${data.paidDays} paid days out of ${data.elapsedDays}',
                                            accent: const Color(0xFF24516A),
                                          ),
                                          _MiniMetricCard(
                                            label: 'Progress',
                                            value: data.progressLabel,
                                            hint: data.progressHint,
                                            accent: const Color(0xFF7CBA6B),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    _SectionCard(
                                      title: 'Financial Snapshot',
                                      subtitle:
                                          'A short summary of today and this week to help spot pressure early.',
                                      child: Wrap(
                                        spacing: 16,
                                        runSpacing: 16,
                                        children: [
                                          _MiniMetricCard(
                                            label: 'Daily Income',
                                            value: data.recordedIncomeLabel,
                                            hint: data.recordedIncomeHint,
                                            accent: const Color(0xFF4DA8DA),
                                          ),
                                          _MiniMetricCard(
                                            label: 'Today Expenses',
                                            value: data.todayExpensesLabel,
                                            hint: 'Expenses logged today',
                                            accent: const Color(0xFFD64541),
                                          ),
                                          _MiniMetricCard(
                                            label: 'Weekly Expenses',
                                            value: data.weeklyExpensesLabel,
                                            hint: 'Last 7 days of expenses',
                                            accent: const Color(0xFFF4B942),
                                          ),
                                          _MiniMetricCard(
                                            label: 'Net Today',
                                            value: data.netTodayLabel,
                                            hint: data.netTodayHint,
                                            accent: const Color(0xFF2F9E6D),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    _SectionCard(
                                      title: 'Risk & Support Insight',
                                      subtitle:
                                          'These quick notes help the rider and owner understand what needs attention next.',
                                      child: Column(
                                        children: [
                                          _InsightTile(
                                            icon: Icons.shield_outlined,
                                            title: 'Risk Level',
                                            description: data.riskSummary,
                                          ),
                                          const SizedBox(height: 12),
                                          _InsightTile(
                                            icon: Icons.account_balance_wallet_outlined,
                                            title: 'Loan Eligibility',
                                            description: data.loanEligibilitySummary,
                                          ),
                                          const SizedBox(height: 12),
                                          _InsightTile(
                                            icon: Icons.event_note_outlined,
                                            title: 'Next Step',
                                            description: data.nextStepSummary,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    _SectionCard(
                                      title: 'Recent Payment Activity',
                                      subtitle:
                                          'The most recent submissions appear first so the rider can review what has already been paid.',
                                      child: data.history.isEmpty
                                          ? const Text(
                                              'No repayment activity yet.',
                                              style: TextStyle(
                                                color: Color(0xFF5C8EAD),
                                                fontSize: 14,
                                              ),
                                            )
                                          : ListView.separated(
                                              shrinkWrap: true,
                                              physics:
                                                  const NeverScrollableScrollPhysics(),
                                              itemCount: data.history.length,
                                              separatorBuilder: (_, __) =>
                                                  const SizedBox(height: 12),
                                              itemBuilder: (context, index) {
                                                return _PaymentHistoryTile(
                                                  record: data.history[index],
                                                );
                                              },
                                            ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
                  );
                },
              ),
      ),
    );
  }
}

class _RiderReportData {
  _RiderReportData({
    required this.riderName,
    required this.ownerName,
    required this.accountStatus,
    required this.totalLoan,
    required this.totalPaid,
    required this.balance,
    required this.dailyTarget,
    required this.recordedIncome,
    required this.todayExpenses,
    required this.weeklyExpenses,
    required this.paidDays,
    required this.elapsedDays,
    required this.consistencyScore,
    required this.progressPercent,
    required this.pendingCount,
    required this.confirmedCount,
    required this.nextPaymentDue,
    required this.phoneNumber,
    required this.bikeNumber,
    required this.joinDate,
    required this.history,
  });

  final String riderName;
  final String ownerName;
  final String accountStatus;
  final double? totalLoan;
  final double? totalPaid;
  final double? balance;
  final double? dailyTarget;
  final double? recordedIncome;
  final double todayExpenses;
  final double weeklyExpenses;
  final int paidDays;
  final int elapsedDays;
  final double? consistencyScore;
  final double? progressPercent;
  final int pendingCount;
  final int confirmedCount;
  final DateTime? nextPaymentDue;
  final String phoneNumber;
  final String bikeNumber;
  final DateTime? joinDate;
  final List<RepaymentRecord> history;

  factory _RiderReportData.fromSources({
    required String riderUid,
    required Map<String, dynamic> riderData,
    required List<RepaymentRecord> history,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> incomeDocs,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> expenseDocs,
    required String fallbackRiderName,
  }) {
    final riderName = ((riderData['displayName'] as String?) ??
            (riderData['name'] as String?) ??
            fallbackRiderName)
        .trim();
    final ownerName = ((riderData['ownerName'] as String?) ??
            (riderData['businessName'] as String?) ??
            'Owner not recorded')
        .trim();
    final totalLoan = _readAmount(
      riderData,
      const ['totalLoan', 'contractValue', 'totalContractValue'],
    );
    final directTotalPaid = _readAmount(
      riderData,
      const ['totalPaid', 'amountPaid', 'repaidAmount'],
    );
    final confirmedPayments = history.where((record) => record.status == 'confirmed').toList();
    final pendingPayments = history.where((record) => record.status == 'pending').toList();
    final confirmedTotal = confirmedPayments.fold<double>(
      0,
      (sum, record) => sum + record.amountPaid,
    );
    final totalPaid = directTotalPaid ?? (confirmedPayments.isEmpty ? null : confirmedTotal);
    final balance = totalLoan == null || totalPaid == null
        ? _readAmount(
            riderData,
            const ['currentBalance', 'outstandingBalance', 'balanceOutstanding'],
          )
        : math.max(totalLoan - totalPaid, 0).toDouble();
    final dailyTarget = _readAmount(
      riderData,
      const ['dailyRepayment', 'installmentAmount', 'nextPaymentAmount'],
    );
    final fallbackIncome = _readAmount(
      riderData,
      const ['estimatedIncome', 'dailyIncome', 'dailyIncomeEstimate'],
    );
    final joinDate = _readDate(
      riderData,
      const ['contractStartDate', 'createdAt'],
    );
    final nextPaymentDue = _readDate(
      riderData,
      const ['nextPaymentDue', 'dueDate', 'upcomingInstallmentDate'],
    );
    final phoneNumber = ((riderData['phoneNumber'] as String?) ??
            (riderData['phone'] as String?) ??
            '--')
        .trim();
    final bikeNumber = ((riderData['bikeNumber'] as String?) ??
            (riderData['plateNumber'] as String?) ??
            (riderData['registrationNumber'] as String?) ??
            '--')
        .trim();
    final accountStatus = ((riderData['accountStatus'] as String?) ?? 'pending').trim();

    final todayStart = _startOfDay(DateTime.now());
    final tomorrowStart = todayStart.add(const Duration(days: 1));
    final weekStart = todayStart.subtract(const Duration(days: 6));

    final riderIncomeEntries = incomeDocs
        .map((doc) => _IncomeEntry.fromMap(doc.data()))
        .where((entry) => entry.date != null && entry.amount != null)
        .toList();

    final riderExpenseEntries = expenseDocs
        .map((doc) => _ExpenseEntry.fromMap(doc.data()))
        .where((entry) => entry.date != null && entry.amount != null)
        .toList();

    final todayIncome = riderIncomeEntries
        .where((entry) => !entry.date!.isBefore(todayStart) && entry.date!.isBefore(tomorrowStart))
        .fold<double>(0, (sum, entry) => sum + entry.amount!);

    final todayExpenses = riderExpenseEntries
        .where((entry) => !entry.date!.isBefore(todayStart) && entry.date!.isBefore(tomorrowStart))
        .fold<double>(0, (sum, entry) => sum + entry.amount!);

    final weeklyExpenses = riderExpenseEntries
        .where((entry) => !entry.date!.isBefore(weekStart) && entry.date!.isBefore(tomorrowStart))
        .fold<double>(0, (sum, entry) => sum + entry.amount!);

    final effectiveStartDate = joinDate ?? todayStart;
    final elapsedDays = math.max(todayStart.difference(_startOfDay(effectiveStartDate)).inDays + 1, 1);
    final confirmedByDay = <String, double>{};
    for (final record in confirmedPayments) {
      final key = _startOfDay(record.dueDate).toIso8601String();
      confirmedByDay.update(
        key,
        (value) => value + record.amountPaid,
        ifAbsent: () => record.amountPaid,
      );
    }
    final paidDays = confirmedByDay.values.where((amount) {
      if (dailyTarget == null || dailyTarget <= 0) {
        return amount > 0;
      }
      return amount >= dailyTarget;
    }).length;
    final storedConsistency =
        _readAmount(riderData, const ['consistencyScore', 'repaymentConsistency']);
    final consistencyScore = storedConsistency ??
        ((dailyTarget == null || dailyTarget <= 0 || elapsedDays == 0)
            ? null
            : ((paidDays / elapsedDays) * 100).clamp(0, 100).toDouble());
    final progressPercent =
        totalLoan == null || totalLoan == 0 || totalPaid == null
            ? null
            : ((totalPaid / totalLoan) * 100).clamp(0, 100).toDouble();

    return _RiderReportData(
      riderName: riderName.isEmpty ? fallbackRiderName : riderName,
      ownerName: ownerName.isEmpty ? 'Owner not recorded' : ownerName,
      accountStatus: accountStatus,
      totalLoan: totalLoan,
      totalPaid: totalPaid,
      balance: balance,
      dailyTarget: dailyTarget,
      recordedIncome: todayIncome > 0 ? todayIncome : fallbackIncome,
      todayExpenses: todayExpenses,
      weeklyExpenses: weeklyExpenses,
      paidDays: paidDays,
      elapsedDays: elapsedDays,
      consistencyScore: consistencyScore,
      progressPercent: progressPercent,
      pendingCount: pendingPayments.length,
      confirmedCount: confirmedPayments.length,
      nextPaymentDue: nextPaymentDue,
      phoneNumber: phoneNumber.isEmpty ? '--' : phoneNumber,
      bikeNumber: bikeNumber.isEmpty ? '--' : bikeNumber,
      joinDate: joinDate,
      history: history.take(8).toList(),
    );
  }

  String get totalLoanLabel => _formatCurrency(totalLoan);
  String get totalPaidLabel => _formatCurrency(totalPaid);
  String get balanceLabel => _formatCurrency(balance);
  String get dailyTargetLabel => _formatCurrency(dailyTarget);
  String get recordedIncomeLabel => _formatCurrency(recordedIncome);
  String get todayExpensesLabel => _formatCurrency(todayExpenses);
  String get weeklyExpensesLabel => _formatCurrency(weeklyExpenses);
  String get netTodayLabel => _formatCurrency(netToday);
  String get recordedIncomeHint => recordedIncome == null
      ? 'Save daily income on the finance page to calculate live profit.'
      : 'Income recorded for today.';
  String get consistencyLabel =>
      consistencyScore == null ? '--' : '${consistencyScore!.round()}%';
  String get progressLabel =>
      progressPercent == null ? '--' : '${progressPercent!.round()}%';
  String get progressHint => progressPercent == null
      ? 'Progress will appear when loan and paid totals are available.'
      : '$totalPaidLabel paid from $totalLoanLabel';

  double? get netToday => recordedIncome == null
      ? null
      : recordedIncome! - todayExpenses - (dailyTarget ?? 0);

  String get netTodayHint => netToday == null
      ? 'Needs a saved daily income amount to calculate.'
      : 'Daily income minus today expenses and daily target.';

  String get statusLabel {
    final normalized = accountStatus.toLowerCase();
    if (normalized == 'active') {
      return 'Active';
    }
    if (normalized == 'disabled') {
      return 'Disabled';
    }
    if (normalized == 'deleted') {
      return 'Deleted';
    }
    return 'Pending';
  }

  String get riskSummary {
    if (consistencyScore == null) {
      return 'Not enough repayment history yet to score rider risk confidently.';
    }
    if (consistencyScore! >= 90) {
      return 'Low risk. Repayment discipline is strong and the rider is keeping up well.';
    }
    if (consistencyScore! >= 75) {
      return 'Medium risk. The rider is mostly on track but still needs steady daily payments.';
    }
    return 'High risk. Repayment consistency is low and this account may need follow-up support.';
  }

  String get loanEligibilitySummary {
    if (consistencyScore == null) {
      return 'Eligibility is waiting for enough repayment data.';
    }
    if (consistencyScore! >= 90) {
      return 'The rider looks strong enough for small support products if the owner approves.';
    }
    return 'The rider should improve consistency before qualifying for added loan support.';
  }

  String get nextStepSummary {
    if (pendingCount > 0) {
      return '$pendingCount payment submission${pendingCount == 1 ? '' : 's'} still await confirmation.';
    }
    if (balance != null && balance! <= 0) {
      return 'Loan is effectively cleared based on current repayment totals.';
    }
    if (nextPaymentDue != null) {
      return 'Next repayment is scheduled for ${_formatDate(nextPaymentDue!)}.';
    }
    return 'Keep recording payments and expenses to improve the report quality.';
  }
}

class _ExpenseEntry {
  const _ExpenseEntry({
    required this.amount,
    required this.date,
  });

  final double? amount;
  final DateTime? date;

  factory _ExpenseEntry.fromMap(Map<String, dynamic> data) {
    return _ExpenseEntry(
      amount: _readSingleAmount(data['amount']) ??
          _readSingleAmount(data['cost']) ??
          _readSingleAmount(data['expenseAmount']),
      date: _readSingleDate(data['createdAt']) ??
          _readSingleDate(data['date']) ??
          _readSingleDate(data['expenseDate']),
    );
  }
}

class _IncomeEntry {
  const _IncomeEntry({
    required this.amount,
    required this.date,
  });

  final double? amount;
  final DateTime? date;

  factory _IncomeEntry.fromMap(Map<String, dynamic> data) {
    return _IncomeEntry(
      amount: _readSingleAmount(data['amount']) ??
          _readSingleAmount(data['incomeAmount']) ??
          _readSingleAmount(data['total']),
      date: _readSingleDate(data['incomeDate']) ??
          _readSingleDate(data['date']) ??
          _readSingleDate(data['createdAt']),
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
    final screenWidth = MediaQuery.of(context).size.width;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: screenWidth >= 1400 ? 1120 : 940,
          ),
          child: child,
        ),
      ),
    );
  }
}

class _ReportHero extends StatelessWidget {
  const _ReportHero({
    required this.data,
  });

  final _RiderReportData data;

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
            data.riderName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'A practical report covering repayment progress, finances, and current account health.',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _HeroPill(label: 'Status: ${data.statusLabel}'),
              _HeroPill(label: 'Owner: ${data.ownerName}'),
              _HeroPill(label: 'Phone: ${data.phoneNumber}'),
              _HeroPill(label: 'Bike: ${data.bikeNumber}'),
              _HeroPill(
                label: data.joinDate == null
                    ? 'Joined: --'
                    : 'Joined: ${_formatDate(data.joinDate!)}',
              ),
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

class _MetricsGrid extends StatelessWidget {
  const _MetricsGrid({
    required this.data,
  });

  final _RiderReportData data;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        _SummaryCard(
          title: 'Loan Progress',
          value: data.progressLabel,
          subtitle: data.progressHint,
          icon: Icons.pie_chart_outline,
          accent: const Color(0xFF2F9E6D),
        ),
        _SummaryCard(
          title: 'Consistency',
          value: data.consistencyLabel,
          subtitle: '${data.paidDays} successful repayment days recorded',
          icon: Icons.track_changes_outlined,
          accent: const Color(0xFFF4B942),
        ),
        _SummaryCard(
          title: 'Pending Payments',
          value: '${data.pendingCount}',
          subtitle: 'Submissions waiting for confirmation',
          icon: Icons.hourglass_top_outlined,
          accent: const Color(0xFFD64541),
        ),
        _SummaryCard(
          title: 'Confirmed Payments',
          value: '${data.confirmedCount}',
          subtitle: 'Repayments already verified',
          icon: Icons.verified_outlined,
          accent: const Color(0xFF4DA8DA),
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
      width: 220,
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

class _PaymentHistoryTile extends StatelessWidget {
  const _PaymentHistoryTile({
    required this.record,
  });

  final RepaymentRecord record;

  @override
  Widget build(BuildContext context) {
    final color = _colorForMark(record.colorMark);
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
            height: 110,
            decoration: BoxDecoration(
              color: color,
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
                    '${_formatCurrency(record.amountPaid)} TZS',
                    style: const TextStyle(
                      color: Color(0xFF24516A),
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Status: ${record.status}',
                    style: const TextStyle(
                      color: Color(0xFF5C8EAD),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Submitted ${_formatDateTime(record.createdAt)} | Due ${_formatDate(record.dueDate)}',
                    style: const TextStyle(
                      color: Color(0xFF5C8EAD),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Total Due ${_formatCurrency(record.totalDue)} TZS | Remaining ${_formatCurrency(record.remainingAmount)} TZS',
                    style: const TextStyle(
                      color: Color(0xFF5C8EAD),
                      fontSize: 13,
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
    final value = _readSingleAmount(data[key]);
    if (value != null) {
      return value;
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

DateTime? _readDate(Map<String, dynamic> data, List<String> keys) {
  for (final key in keys) {
    final value = _readSingleDate(data[key]);
    if (value != null) {
      return value;
    }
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

Color _colorForMark(String mark) {
  switch (mark) {
    case 'green':
      return const Color(0xFF2F9E6D);
    case 'yellow':
      return const Color(0xFFF4B942);
    default:
      return const Color(0xFFD64541);
  }
}
