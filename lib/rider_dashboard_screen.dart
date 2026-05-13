import 'package:boda/ai_assistant_screen.dart';
import 'dart:math' as math;

import 'package:boda/rider_dashboard_details_screen.dart';
import 'package:boda/rider_finance_screen.dart';
import 'package:boda/rider_loan_screen.dart';
import 'package:boda/rider_payment_history_screen.dart';
import 'package:boda/rider_payments_screen.dart';
import 'package:boda/rider_profile_screen.dart';
import 'package:boda/rider_report_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class RiderDashboardScreen extends StatelessWidget {
  const RiderDashboardScreen({
    super.key,
    required this.riderName,
    this.riderUid,
  });

  final String riderName;
  final String? riderUid;

  @override
  Widget build(BuildContext context) {
    final authUser = FirebaseAuth.instance.currentUser;
    final targetRiderUid = riderUid ?? authUser?.uid;
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth >= 980;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F9FF),
        elevation: 0,
        centerTitle: true,
        title: Text(
          '$riderName Dashboard',
          style: const TextStyle(
            color: Color(0xFF2F80ED),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: targetRiderUid == null
            ? _DashboardFrame(
                isWide: isWide,
                riderName: riderName,
                heroNotice:
                    'We could not identify the rider account for this dashboard yet.',
                content: const _MissingRiderState(),
              )
            : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(targetRiderUid)
                    .snapshots(),
                builder: (context, riderSnapshot) {
                  if (riderSnapshot.hasError) {
                    return _DashboardFrame(
                      isWide: isWide,
                      riderName: riderName,
                      heroNotice:
                          'We could not load rider financial data right now.',
                      content: _LoadStateCard(
                        icon: Icons.error_outline,
                        title: 'Dashboard unavailable',
                        message:
                            'The rider data could not be loaded from the database.',
                      ),
                    );
                  }

                  if (!riderSnapshot.hasData) {
                    return _DashboardFrame(
                      isWide: isWide,
                      riderName: riderName,
                      heroNotice:
                          'We are preparing the latest rider financial data.',
                      content: const _LoadStateCard(
                        icon: Icons.hourglass_top_rounded,
                        title: 'Loading dashboard',
                        message: 'Checking rider profile, payments, and expenses.',
                      ),
                    );
                  }

                  final riderDoc = riderSnapshot.data!;

                  if (!riderDoc.exists) {
                    return _DashboardFrame(
                      isWide: isWide,
                      riderName: riderName,
                      heroNotice:
                          'The rider account exists in the app flow, but no profile document was found yet.',
                      content: const _LoadStateCard(
                        icon: Icons.person_search_outlined,
                        title: 'No rider record yet',
                        message:
                            'The dashboard cards stay ready here and will fill in as soon as the rider document is saved.',
                      ),
                    );
                  }

                  return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('repayments')
                        .where('riderUid', isEqualTo: targetRiderUid)
                        .snapshots(),
                    builder: (context, paymentsSnapshot) {
                      final paymentDocs = paymentsSnapshot.data?.docs ?? const [];

                      return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: riderDoc.reference
                            .collection('incomeRecords')
                            .snapshots(),
                        builder: (context, incomeSnapshot) {
                          final incomeDocs = incomeSnapshot.data?.docs ?? const [];

                          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                            stream: riderDoc.reference
                                .collection('expenses')
                                .snapshots(),
                            builder: (context, expensesSnapshot) {
                              final expenseDocs =
                                  expensesSnapshot.data?.docs ?? const [];
                              final dashboardData = RiderDashboardData.fromSources(
                                riderDoc: riderDoc,
                                paymentDocs: paymentDocs,
                                incomeDocs: incomeDocs,
                                expenseDocs: expenseDocs,
                                fallbackRiderName: riderName,
                              );

                              return _DashboardFrame(
                                isWide: isWide,
                                riderName: riderName,
                                heroNotice: '',
                                content: _DashboardContent(
                                  riderName: riderName,
                                  riderUid: targetRiderUid,
                                  isWide: isWide,
                                  data: dashboardData,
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

class _DashboardFrame extends StatelessWidget {
  const _DashboardFrame({
    required this.isWide,
    required this.riderName,
    required this.heroNotice,
    required this.content,
  });

  final bool isWide;
  final String riderName;
  final String heroNotice;
  final Widget content;

  @override
  Widget build(BuildContext context) {
    final maxWidth = isWide ? 1200.0 : 980.0;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x142F80ED),
                  blurRadius: 28,
                  offset: Offset(0, 14),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Text(
                    '$riderName Dashboard',
                    style: const TextStyle(
                      color: Color(0xFF2F80ED),
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Center(
                  child: heroNotice.trim().isEmpty
                      ? const SizedBox.shrink()
                      : Text(
                          heroNotice,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFF5C8EAD),
                            fontSize: 15,
                            height: 1.5,
                          ),
                        ),
                ),
                const SizedBox(height: 24),
                content,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.riderName,
    required this.riderUid,
    required this.isWide,
    required this.data,
  });

  final String riderName;
  final String riderUid;
  final bool isWide;
  final RiderDashboardData data;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DashboardMenu(
          riderName: riderName,
          riderUid: riderUid,
          data: data,
        ),
      ],
    );
  }
}

class _DashboardMenu extends StatelessWidget {
  const _DashboardMenu({
    required this.riderName,
    required this.riderUid,
    required this.data,
  });

  final String riderName;
  final String riderUid;
  final RiderDashboardData data;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final columns = screenWidth >= 1200 ? 3 : 2;

    return GridView.count(
      crossAxisCount: columns,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.4,
      children: [
            _DashboardMenuTile(
              icon: Icons.dashboard_outlined,
              label: 'Dashboard',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => RiderDashboardDetailsScreen(
                      riderName: riderName,
                      data: data,
                    ),
                  ),
                );
              },
            ),
            _DashboardMenuTile(
              icon: Icons.person_outline,
              label: 'Profile',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => RiderProfileScreen(
                      riderName: riderName,
                      riderUid: riderUid,
                    ),
                  ),
                );
              },
            ),
            _DashboardMenuTile(
              icon: Icons.payments_outlined,
              label: 'Payments',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => RiderPaymentsScreen(
                      riderName: riderName,
                      riderUid: riderUid,
                    ),
                  ),
                );
              },
            ),
            _DashboardMenuTile(
              icon: Icons.history_outlined,
              label: 'Payment History',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) =>
                        RiderPaymentHistoryScreen(
                      riderName: riderName,
                      riderUid: riderUid,
                    ),
                  ),
                );
              },
            ),
            _DashboardMenuTile(
              icon: Icons.assessment_outlined,
              label: 'Report',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => RiderReportScreen(
                      riderName: riderName,
                      riderUid: riderUid,
                    ),
                  ),
                );
              },
            ),
            _DashboardMenuTile(
              icon: Icons.receipt_long_outlined,
              label: 'Finance',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => RiderFinanceScreen(
                      riderName: riderName,
                      riderUid: riderUid,
                    ),
                  ),
                );
              },
            ),
            _DashboardMenuTile(
              icon: Icons.account_balance_wallet_outlined,
              label: 'Loan',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => RiderLoanScreen(
                      riderName: riderName,
                      riderUid: riderUid,
                    ),
                  ),
                );
              },
            ),
            _DashboardMenuTile(
              icon: Icons.auto_awesome_rounded,
              label: 'AI Copilot',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => const AiAssistantScreen(),
                  ),
                );
              },
            ),
            _DashboardMenuTile(
              icon: Icons.logout_outlined,
              label: 'Log Out',
              onTap: () async {
                await FirebaseAuth.instance.signOut();
                if (!context.mounted) {
                  return;
                }
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
            ),
      ],
    );
  }
}

class _DashboardMenuTile extends StatelessWidget {
  const _DashboardMenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFEEF6FF),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: const Color(0xFFDCEBFF),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0x4014B8A6)),
                ),
                child: Icon(
                  icon,
                  color: const Color(0xFF2F80ED),
                  size: 28,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFF14B8A6),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF1F2937),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardHero extends StatelessWidget {
  const _DashboardHero({
    required this.riderName,
    required this.heroNotice,
  });

  final String riderName;
  final String heroNotice;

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
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x335DADE2),
            blurRadius: 28,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked = constraints.maxWidth < 700;

          final intro = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.two_wheeler,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Welcome back, $riderName',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Your dashboard now focuses on repayment progress, current obligations, recent transactions, and private financial visibility.',
                style: TextStyle(
                  color: Color(0xFFEAF6FF),
                  fontSize: 16,
                  height: 1.6,
                ),
              ),
            ],
          );

          final sideCard = Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Financial Health Snapshot',
                  style: TextStyle(
                    color: Color(0xFF4DA8DA),
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  heroNotice,
                  style: const TextStyle(
                    color: Color(0xFF5C8EAD),
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          );

          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                intro,
                const SizedBox(height: 20),
                sideCard,
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 3, child: intro),
              const SizedBox(width: 20),
              Expanded(flex: 2, child: sideCard),
            ],
          );
        },
      ),
    );
  }
}

class _RepaymentSnapshotSection extends StatelessWidget {
  const _RepaymentSnapshotSection({
    required this.data,
  });

  final RiderDashboardData data;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Repayment Progress',
      subtitle:
          'This section stays at the top so the rider immediately sees ownership momentum.',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked = constraints.maxWidth < 760;
          final progressCard = _ConsistencyGauge(data: data);
          final detailsCard = _ProgressBreakdown(data: data);

          if (stacked) {
            return Column(
              children: [
                progressCard,
                const SizedBox(height: 16),
                detailsCard,
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: progressCard),
              const SizedBox(width: 16),
              Expanded(flex: 2, child: detailsCard),
            ],
          );
        },
      ),
    );
  }
}

class _ConsistencyGauge extends StatelessWidget {
  const _ConsistencyGauge({
    required this.data,
  });

  final RiderDashboardData data;

  @override
  Widget build(BuildContext context) {
    final score = data.consistencyScore;
    final hasScore = score != null;
    final progress = ((score ?? 0) / 100).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF5FBFF),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          SizedBox(
            width: 150,
            height: 150,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 150,
                  height: 150,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 12,
                    backgroundColor: const Color(0xFFD8EEF9),
                    color: _scoreColor(score),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      hasScore ? '${score!.round()}%' : '--',
                      style: const TextStyle(
                        color: Color(0xFF24516A),
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      hasScore ? 'Consistency Score' : 'Waiting for payments',
                      style: const TextStyle(
                        color: Color(0xFF6EBBE5),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            hasScore
                ? '${data.paidDays} paid day${data.paidDays == 1 ? '' : 's'} out of ${data.elapsedContractDays} elapsed day${data.elapsedContractDays == 1 ? '' : 's'}.'
                : 'Payment-day records will appear here once installments start syncing to the database.',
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

class _ProgressBreakdown extends StatelessWidget {
  const _ProgressBreakdown({
    required this.data,
  });

  final RiderDashboardData data;

  @override
  Widget build(BuildContext context) {
    final progress = data.repaymentProgressPercent;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF5FBFF),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ownership Progress',
            style: TextStyle(
              color: Color(0xFF24516A),
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          LinearProgressIndicator(
            value: progress == null ? 0 : progress / 100,
            minHeight: 12,
            borderRadius: BorderRadius.circular(999),
            backgroundColor: const Color(0xFFD8EEF9),
            color: const Color(0xFF2F9E6D),
          ),
          const SizedBox(height: 12),
          Text(
            data.totalPaid != null && data.totalContractValue != null
                ? '${data.totalPaidLabel} of ${data.totalContractLabel} paid'
                : 'Total paid and contract value will be displayed here when those database values exist.',
            style: const TextStyle(
              color: Color(0xFF5C8EAD),
              fontSize: 14,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),
          _TwoColumnWrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              _MiniMetricCard(
                label: 'Repayment Progress',
                value: progress == null ? '--' : '${progress.round()}%',
                hint: progress == null ? 'Awaiting repayment data' : 'Total paid vs contract value',
              ),
              _MiniMetricCard(
                label: 'Ownership Countdown',
                value: data.ownershipCountdownLabel,
                hint: data.ownershipCountdownHint,
              ),
              _MiniMetricCard(
                label: 'Contract Window',
                value: data.contractDurationLabel,
                hint: 'Duration from rider contract data',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusSummarySection extends StatelessWidget {
  const _StatusSummarySection({
    required this.data,
  });

  final RiderDashboardData data;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Immediate Action Data',
      subtitle: 'This answers the rider question: what do I owe right now?',
      child: _TwoColumnWrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          _SummaryInfoCard(
            title: 'Current Balance',
            value: data.currentBalanceLabel,
            subtitle: data.currentBalanceHint,
            icon: Icons.account_balance_wallet_outlined,
          ),
          _SummaryInfoCard(
            title: 'Next Payment Due',
            value: data.nextPaymentDueLabel,
            subtitle: data.nextPaymentDueHint,
            icon: Icons.event_available_outlined,
          ),
          _SummaryInfoCard(
            title: 'Installment Amount',
            value: data.nextPaymentAmountLabel,
            subtitle: data.nextPaymentAmountHint,
            icon: Icons.payments_outlined,
          ),
          _SummaryInfoCard(
            title: 'Account Status',
            value: data.accountStatusLabel,
            subtitle: data.accountStatusHint,
            icon: Icons.verified_user_outlined,
            accent: _statusAccent(data.accountStatusRaw),
          ),
        ],
      ),
    );
  }
}

class _TransactionHistorySection extends StatelessWidget {
  const _TransactionHistorySection({
    required this.data,
  });

  final RiderDashboardData data;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Recent Transaction History',
      subtitle:
          'Owner-confirmed repayment records appear here, with the newest activity first.',
      child: Column(
        children: [
          if (data.latestPaymentLabel != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF5FBFF),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.receipt_long_outlined,
                    color: Color(0xFF4DA8DA),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Latest Payment',
                          style: TextStyle(
                            color: Color(0xFF7AAFCB),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          data.latestPaymentLabel!,
                          style: const TextStyle(
                            color: Color(0xFF24516A),
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            const _PlaceholderStrip(
              title: 'Latest Payment',
              message:
                  'The most recent confirmed payment amount and timestamp will appear here.',
            ),
          const SizedBox(height: 16),
          if (data.transactions.isEmpty)
            const _PlaceholderStrip(
              title: 'No transactions yet',
              message:
                  'The last 3 to 5 repayment interactions will appear in this list as soon as payment records are saved.',
            )
          else
            Column(
              children: data.transactions
                  .map((transaction) => _TransactionTile(transaction: transaction))
                  .toList(),
            ),
        ],
      ),
    );
  }
}

class _CreditAndPrivateSection extends StatelessWidget {
  const _CreditAndPrivateSection({
    required this.data,
  });

  final RiderDashboardData data;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _SectionCard(
          title: 'Credit & Loan Eligibility',
          subtitle:
              'A rider with stronger repayment consistency can unlock small working-capital support.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _BadgeCard(
                    label: 'Risk Level',
                    value: data.riskLevelLabel,
                    background: _riskBackground(data.riskLevelLabel),
                    foreground: _riskForeground(data.riskLevelLabel),
                  ),
                  _BadgeCard(
                    label: 'Loan Availability',
                    value: data.loanAvailabilityLabel,
                    background: const Color(0xFFE8F9F0),
                    foreground: const Color(0xFF2F9E6D),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _SectionCard(
          title: 'Private Financial Summary',
          subtitle:
              'This section is reserved for the rider and stays visible even before private financial records are available.',
          child: _TwoColumnWrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _SummaryInfoCard(
                title: 'Daily Net Profit',
                value: data.dailyNetProfitLabel,
                subtitle: data.dailyNetProfitHint,
                icon: Icons.trending_up_outlined,
              ),
              _SummaryInfoCard(
                title: 'Weekly Expense Total',
                value: data.weeklyExpenseTotalLabel,
                subtitle: data.weeklyExpenseTotalHint,
                icon: Icons.receipt_outlined,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.riderName,
    required this.riderUid,
  });

  final String riderName;
  final String riderUid;

  @override
  Widget build(BuildContext context) {
    final actions = [
      _ActionConfig(
        title: 'Profile',
        description: 'Open your rider profile and account identity details.',
        icon: Icons.person_outline,
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) => RiderProfileScreen(
                riderName: riderName,
                riderUid: riderUid,
              ),
            ),
          );
        },
      ),
      _ActionConfig(
        title: 'Payments',
        description: 'Review current payments and repayment activity.',
        icon: Icons.payments_outlined,
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) => RiderPaymentsScreen(
                riderName: riderName,
                riderUid: riderUid,
              ),
            ),
          );
        },
      ),
      _ActionConfig(
        title: 'Payment History',
        description: 'Check previous payments and transaction records.',
        icon: Icons.history_outlined,
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) =>
                  RiderPaymentHistoryScreen(
                riderName: riderName,
                riderUid: riderUid,
              ),
            ),
          );
        },
      ),
      _ActionConfig(
        title: 'Report',
        description: 'Open your rider report and progress summary.',
        icon: Icons.assessment_outlined,
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) => RiderReportScreen(
                riderName: riderName,
                riderUid: riderUid,
              ),
            ),
          );
        },
      ),
      _ActionConfig(
        title: 'Finance',
        description: 'Record daily income and store expense entries.',
        icon: Icons.receipt_long_outlined,
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) => RiderFinanceScreen(
                riderName: riderName,
                riderUid: riderUid,
              ),
            ),
          );
        },
      ),
      _ActionConfig(
        title: 'Loan',
        description: 'Review loan status and financing progress.',
        icon: Icons.account_balance_wallet_outlined,
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) => RiderLoanScreen(
                riderName: riderName,
                riderUid: riderUid,
              ),
            ),
          );
        },
      ),
      _ActionConfig(
        title: 'Log Out',
        description: 'Sign out of the rider workspace safely.',
        icon: Icons.logout_outlined,
        onTap: () async {
          await FirebaseAuth.instance.signOut();
          if (!context.mounted) {
            return;
          }
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
      ),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F5DADE2),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Quick Actions',
            style: TextStyle(
              color: Color(0xFF4DA8DA),
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Profile, loan, and payment pages stay one tap away for rider $riderUid.',
            style: const TextStyle(
              color: Color(0xFF6EBBE5),
              fontSize: 15,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth = constraints.maxWidth < 700
                  ? constraints.maxWidth
                  : (constraints.maxWidth - 16) / 2;

              return Wrap(
                spacing: 16,
                runSpacing: 16,
                children: actions
                    .map(
                      (action) => SizedBox(
                        width: itemWidth,
                        child: _ActionCard(config: action),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ActionConfig {
  const _ActionConfig({
    required this.title,
    required this.description,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final VoidCallback onTap;
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.config,
  });

  final _ActionConfig config;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF5FBFF),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: config.onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  config.icon,
                  color: const Color(0xFF4DA8DA),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      config.title,
                      style: const TextStyle(
                        color: Color(0xFF24516A),
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      config.description,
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
        ),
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
            color: Color(0x1F5DADE2),
            blurRadius: 24,
            offset: Offset(0, 12),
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

class _SummaryInfoCard extends StatelessWidget {
  const _SummaryInfoCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    this.accent = const Color(0xFF4DA8DA),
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
        color: const Color(0xFFF5FBFF),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white,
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
              fontSize: 20,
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
  });

  final String label;
  final String value;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF7AAFCB),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF24516A),
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hint,
            style: const TextStyle(
              color: Color(0xFF5C8EAD),
              fontSize: 13,
              height: 1.4,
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

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({
    required this.label,
    required this.value,
    required this.background,
    required this.foreground,
  });

  final String label;
  final String value;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: foreground.withOpacity(0.82),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: foreground,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({
    required this.transaction,
  });

  final RiderTransaction transaction;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF5FBFF),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            transaction.icon,
            color: transaction.color,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.amountLabel,
                  style: const TextStyle(
                    color: Color(0xFF24516A),
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  transaction.dateLabel,
                  style: const TextStyle(
                    color: Color(0xFF5C8EAD),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  transaction.statusLabel,
                  style: TextStyle(
                    color: transaction.color,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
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

class _PlaceholderStrip extends StatelessWidget {
  const _PlaceholderStrip({
    required this.title,
    required this.message,
  });

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF5FBFF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD8EEF9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF24516A),
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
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

class _MissingRiderState extends StatelessWidget {
  const _MissingRiderState();

  @override
  Widget build(BuildContext context) {
    return const _LoadStateCard(
      icon: Icons.person_off_outlined,
      title: 'Rider account missing',
      message:
          'The dashboard layout is ready, but it needs a rider id before it can read profile, payment, and expense records.',
    );
  }
}

class _LoadStateCard extends StatelessWidget {
  const _LoadStateCard({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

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
            color: Color(0x1F5DADE2),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size: 52,
            color: const Color(0xFF4DA8DA),
          ),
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

class RiderDashboardData {
  RiderDashboardData({
    required this.displayName,
    required this.totalPaid,
    required this.totalContractValue,
    required this.currentBalance,
    required this.consistencyScore,
    required this.paidDays,
    required this.elapsedContractDays,
    required this.accountStatusRaw,
    required this.accountStatusLabel,
    required this.accountStatusHint,
    required this.nextPaymentDue,
    required this.nextPaymentAmount,
    required this.ownershipCountdownLabel,
    required this.ownershipCountdownHint,
    required this.contractDurationLabel,
    required this.transactions,
    required this.latestPaymentLabel,
    required this.riskLevelLabel,
    required this.loanAvailabilityLabel,
    required this.dailyNetProfit,
    required this.dailyNetProfitHint,
    required this.weeklyExpenseTotal,
  });

  final String displayName;
  final double? totalPaid;
  final double? totalContractValue;
  final double? currentBalance;
  final double? consistencyScore;
  final int paidDays;
  final int elapsedContractDays;
  final String accountStatusRaw;
  final String accountStatusLabel;
  final String accountStatusHint;
  final DateTime? nextPaymentDue;
  final double? nextPaymentAmount;
  final String ownershipCountdownLabel;
  final String ownershipCountdownHint;
  final String contractDurationLabel;
  final List<RiderTransaction> transactions;
  final String? latestPaymentLabel;
  final String riskLevelLabel;
  final String loanAvailabilityLabel;
  final double? dailyNetProfit;
  final String dailyNetProfitHint;
  final double? weeklyExpenseTotal;

  factory RiderDashboardData.fromSources({
    required DocumentSnapshot<Map<String, dynamic>> riderDoc,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> paymentDocs,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> incomeDocs,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> expenseDocs,
    required String fallbackRiderName,
  }) {
    final data = riderDoc.data() ?? <String, dynamic>{};
    final createdAt = _readDate(data, const ['contractStartDate', 'createdAt']);
    final totalContractValue =
        _readAmount(data, const ['totalLoan', 'contractValue', 'totalContractValue']);
    final dailyRepayment =
        _readAmount(data, const ['dailyRepayment', 'installmentAmount', 'nextPaymentAmount']);
    final directTotalPaid =
        _readAmount(data, const ['totalPaid', 'amountPaid', 'repaidAmount', 'totalConfirmedPaid']);
    final directBalance = _readAmount(
      data,
      const ['currentBalance', 'outstandingBalance', 'balanceOutstanding', 'totalLoanBalance'],
    );
    final nextPaymentDue =
        _readDate(data, const ['nextPaymentDue', 'dueDate', 'upcomingInstallmentDate']);
    final directNextPaymentAmount =
        _readAmount(data, const ['nextPaymentAmount', 'dailyRepayment', 'weeklyRepayment']);
    final estimatedIncome = _readAmount(
      data,
      const ['estimatedIncome', 'dailyIncome', 'dailyIncomeEstimate'],
    );
    final directWeeklyExpenseTotal =
        _readAmount(data, const ['weeklyExpenseTotal', 'privateWeeklyExpenseTotal']);

    final paymentEntries = paymentDocs
        .map((doc) => _PaymentEntry.fromMap(doc.data()))
        .where((entry) => entry.date != null || entry.amount != null)
        .toList()
      ..sort((a, b) => (b.date ?? DateTime.fromMillisecondsSinceEpoch(0))
          .compareTo(a.date ?? DateTime.fromMillisecondsSinceEpoch(0)));

    final incomeEntries = incomeDocs
        .map((doc) => _IncomeEntry.fromMap(doc.data()))
        .where((entry) => entry.date != null || entry.amount != null)
        .toList()
      ..sort((a, b) => (b.date ?? DateTime.fromMillisecondsSinceEpoch(0))
          .compareTo(a.date ?? DateTime.fromMillisecondsSinceEpoch(0)));

    final expenseEntries = expenseDocs
        .map((doc) => _ExpenseEntry.fromMap(doc.data()))
        .where((entry) => entry.date != null || entry.amount != null)
        .toList();

    final totalPaid = directTotalPaid ??
        (paymentEntries.isEmpty
            ? null
            : paymentEntries.fold<double>(0, (sum, entry) => sum + (entry.amount ?? 0)));

    final currentBalance = directBalance ??
        (totalContractValue != null && totalPaid != null
            ? math.max(totalContractValue - totalPaid, 0).toDouble()
            : null);

    final contractDays = _parseContractDays(data['contractDuration']);
    final effectiveStartDate = createdAt;
    final elapsedContractDays = effectiveStartDate == null
        ? 0
        : math.max(
            DateTime.now().difference(_startOfDay(effectiveStartDate)).inDays + 1,
            1,
          );
    final boundedElapsedDays = contractDays == null
        ? elapsedContractDays
        : elapsedContractDays.clamp(1, contractDays) as int;

    final paidDays = paymentEntries.where((entry) {
      final amount = entry.amount;
      if (entry.isPaidDay(dailyRepayment)) {
        return true;
      }
      return amount != null && amount > 0 && (dailyRepayment == null || amount >= dailyRepayment);
    }).length;

    final directConsistencyScore =
        _readAmount(data, const ['consistencyScore', 'repaymentConsistency']);
    final consistencyScore = directConsistencyScore ??
        ((paymentEntries.isNotEmpty && boundedElapsedDays > 0)
            ? (paidDays / boundedElapsedDays) * 100
            : null);

    final accountStatusRaw = ((data['accountStatus'] as String?) ?? 'pending').trim();
    final accountStatusLabel = _statusText(accountStatusRaw);
    final accountStatusHint = switch (accountStatusRaw.toLowerCase()) {
      'active' => 'Account is active and visible to the rider.',
      'disabled' => 'Account access is currently disabled by the owner.',
      'deleted' => 'Account was removed from active rider access.',
      _ => 'Status is waiting for the next database sync.',
    };

    final contractEndDate = _readDate(data, const ['contractEndDate']) ??
        (effectiveStartDate != null && contractDays != null
            ? _startOfDay(effectiveStartDate).add(Duration(days: contractDays))
            : null);

    final ownershipCountdownLabel = contractEndDate == null
        ? '--'
        : _countdownLabel(contractEndDate);
    final ownershipCountdownHint = contractEndDate == null
        ? 'Contract end date will appear here when stored.'
        : 'Countdown based on the recorded contract window.';

    final contractDurationLabel = (data['contractDuration'] as String?)?.trim().isNotEmpty == true
        ? (data['contractDuration'] as String).trim()
        : '--';

    final transactions = paymentEntries.take(5).map((entry) {
      return RiderTransaction(
        amountLabel: _formatCurrency(entry.amount),
        dateLabel: entry.date == null ? 'Date pending' : _formatDateTime(entry.date!),
        statusLabel: entry.statusLabel(dailyRepayment),
        color: entry.statusColor(dailyRepayment),
        icon: entry.statusIcon(dailyRepayment),
      );
    }).toList();

    final latestPaymentLabel = paymentEntries.isEmpty
        ? null
        : '${_formatCurrency(paymentEntries.first.amount)} on ${paymentEntries.first.date == null ? 'date pending' : _formatDateTime(paymentEntries.first.date!)}';

    final riskLevelLabel = consistencyScore == null
        ? 'Awaiting data'
        : consistencyScore >= 90
            ? 'Low Risk'
            : consistencyScore >= 75
                ? 'Medium Risk'
                : 'High Risk';

    final repaymentProgressPercent =
        totalContractValue != null && totalContractValue > 0 && totalPaid != null
            ? ((totalPaid / totalContractValue) * 100).clamp(0, 100).toDouble()
            : null;
    final hasFinishedAllPayments =
        currentBalance != null && currentBalance <= 0 && totalPaid != null && totalPaid > 0;
    final hasReachedEligibilityProgress =
        repaymentProgressPercent != null && repaymentProgressPercent >= 60;

    final loanAvailabilityLabel =
        hasFinishedAllPayments || hasReachedEligibilityProgress
            ? 'Eligible for loan application'
            : consistencyScore == null && repaymentProgressPercent == null
                ? 'Waiting for eligibility data'
                : 'Not eligible yet';

    final weeklyExpenseTotal = directWeeklyExpenseTotal ??
        _sumExpensesInRange(
          expenseEntries,
          startInclusive: _startOfDay(DateTime.now()).subtract(const Duration(days: 6)),
          endExclusive: _startOfDay(DateTime.now()).add(const Duration(days: 1)),
        );

    final todayExpenses = _sumExpensesInRange(
      expenseEntries,
      startInclusive: _startOfDay(DateTime.now()),
      endExclusive: _startOfDay(DateTime.now()).add(const Duration(days: 1)),
    );

    final recordedTodayIncome = _sumIncomeInRange(
      incomeEntries,
      startInclusive: _startOfDay(DateTime.now()),
      endExclusive: _startOfDay(DateTime.now()).add(const Duration(days: 1)),
    );
    final effectiveIncome = recordedTodayIncome > 0 ? recordedTodayIncome : estimatedIncome;

    final dailyNetProfit = effectiveIncome != null && dailyRepayment != null
        ? effectiveIncome - dailyRepayment - todayExpenses
        : null;

    return RiderDashboardData(
      displayName: ((data['displayName'] as String?) ?? fallbackRiderName).trim(),
      totalPaid: totalPaid,
      totalContractValue: totalContractValue,
      currentBalance: currentBalance,
      consistencyScore: consistencyScore == null
          ? null
          : consistencyScore.clamp(0, 100).toDouble(),
      paidDays: paidDays,
      elapsedContractDays: boundedElapsedDays,
      accountStatusRaw: accountStatusRaw,
      accountStatusLabel: accountStatusLabel,
      accountStatusHint: accountStatusHint,
      nextPaymentDue: nextPaymentDue,
      nextPaymentAmount: directNextPaymentAmount,
      ownershipCountdownLabel: ownershipCountdownLabel,
      ownershipCountdownHint: ownershipCountdownHint,
      contractDurationLabel: contractDurationLabel,
      transactions: transactions,
      latestPaymentLabel: latestPaymentLabel,
      riskLevelLabel: riskLevelLabel,
      loanAvailabilityLabel: loanAvailabilityLabel,
      dailyNetProfit: dailyNetProfit,
      dailyNetProfitHint: dailyNetProfit == null
          ? 'Daily net profit needs saved income plus private expense records.'
          : 'Recorded income minus repayment and today private expenses.',
      weeklyExpenseTotal: weeklyExpenseTotal > 0 ? weeklyExpenseTotal : directWeeklyExpenseTotal,
    );
  }

  double? get repaymentProgressPercent {
    if (totalPaid == null || totalContractValue == null || totalContractValue == 0) {
      return null;
    }
    return ((totalPaid! / totalContractValue!) * 100).clamp(0, 100).toDouble();
  }

  String get totalPaidLabel => _formatCurrency(totalPaid);

  String get totalContractLabel => _formatCurrency(totalContractValue);

  String get currentBalanceLabel => _formatCurrency(currentBalance);

  String get currentBalanceHint => currentBalance == null
      ? 'Outstanding balance will show here when contract totals or payment totals exist.'
      : 'Remaining amount still outstanding on the contract.';

  String get nextPaymentDueLabel =>
      nextPaymentDue == null ? '--' : _formatDate(nextPaymentDue!);

  String get nextPaymentDueHint => nextPaymentDue == null
      ? 'Next due date will appear here when it is saved in the rider account.'
      : 'Upcoming installment date from the rider record.';

  String get nextPaymentAmountLabel => _formatCurrency(nextPaymentAmount);

  String get nextPaymentAmountHint => nextPaymentAmount == null
      ? 'Installment amount will display here when repayment terms are stored.'
      : 'Expected amount for the next installment.';

  String get dailyNetProfitLabel => _formatCurrency(dailyNetProfit);

  String get weeklyExpenseTotalLabel => _formatCurrency(weeklyExpenseTotal);

  String get weeklyExpenseTotalHint => weeklyExpenseTotal == null
      ? 'Weekly private expenses will appear here when expense logs exist.'
      : 'Fuel, maintenance, food, and other private expenses over the last 7 days.';
}

class RiderTransaction {
  const RiderTransaction({
    required this.amountLabel,
    required this.dateLabel,
    required this.statusLabel,
    required this.color,
    required this.icon,
  });

  final String amountLabel;
  final String dateLabel;
  final String statusLabel;
  final Color color;
  final IconData icon;
}

class _PaymentEntry {
  const _PaymentEntry({
    required this.amount,
    required this.date,
    required this.status,
  });

  final double? amount;
  final DateTime? date;
  final String status;

  factory _PaymentEntry.fromMap(Map<String, dynamic> data) {
    return _PaymentEntry(
      amount: _readAmount(data, const ['amount', 'paymentAmount', 'paidAmount', 'amountPaid']),
      date: _readDate(
        data,
        const ['confirmedAt', 'createdAt', 'paidAt', 'paymentDate', 'date', 'dueDate'],
      ),
      status: ((data['status'] as String?) ?? '').trim(),
    );
  }

  bool isPaidDay(double? targetAmount) {
    final normalized = status.toLowerCase();
    if (normalized == 'paid' || normalized == 'full' || normalized == 'complete') {
      return true;
    }
    final amountValue = amount;
    return amountValue != null && targetAmount != null && amountValue >= targetAmount;
  }

  String statusLabel(double? targetAmount) {
    final normalized = status.toLowerCase();
    if (normalized == 'missed' || normalized == 'failed') {
      return 'Missed payment';
    }
    if (normalized == 'partial') {
      return 'Partial payment';
    }
    if (isPaidDay(targetAmount)) {
      return 'Fully paid for the day';
    }
    if ((amount ?? 0) > 0) {
      return 'Partial payment';
    }
    return 'Payment pending';
  }

  Color statusColor(double? targetAmount) {
    final label = statusLabel(targetAmount);
    if (label == 'Fully paid for the day') {
      return const Color(0xFF2F9E6D);
    }
    if (label == 'Partial payment') {
      return const Color(0xFFF39C12);
    }
    return const Color(0xFFD64541);
  }

  IconData statusIcon(double? targetAmount) {
    final label = statusLabel(targetAmount);
    if (label == 'Fully paid for the day') {
      return Icons.check_circle;
    }
    if (label == 'Partial payment') {
      return Icons.warning_amber_rounded;
    }
    return Icons.cancel_outlined;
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
      amount: _readAmount(data, const ['amount', 'expenseAmount', 'total']),
      date: _readDate(data, const ['createdAt', 'expenseDate', 'date']),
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
      amount: _readAmount(data, const ['amount', 'incomeAmount', 'total']),
      date: _readDate(data, const ['incomeDate', 'date', 'createdAt']),
    );
  }
}

double _sumExpensesInRange(
  List<_ExpenseEntry> expenses, {
  required DateTime startInclusive,
  required DateTime endExclusive,
}) {
  return expenses.fold<double>(0, (sum, entry) {
    final date = entry.date;
    final amount = entry.amount;
    if (date == null || amount == null) {
      return sum;
    }
    if (!date.isBefore(startInclusive) && date.isBefore(endExclusive)) {
      return sum + amount;
    }
    return sum;
  });
}

double _sumIncomeInRange(
  List<_IncomeEntry> incomes, {
  required DateTime startInclusive,
  required DateTime endExclusive,
}) {
  return incomes.fold<double>(0, (sum, entry) {
    final date = entry.date;
    final amount = entry.amount;
    if (date == null || amount == null) {
      return sum;
    }
    if (!date.isBefore(startInclusive) && date.isBefore(endExclusive)) {
      return sum + amount;
    }
    return sum;
  });
}

double? _readAmount(Map<String, dynamic> data, List<String> keys) {
  for (final key in keys) {
    final value = data[key];
    final parsed = _parseAmount(value);
    if (parsed != null) {
      return parsed;
    }
  }
  return null;
}

double? _parseAmount(dynamic value) {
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
    final value = data[key];
    final parsed = _parseDate(value);
    if (parsed != null) {
      return parsed;
    }
  }
  return null;
}

DateTime? _parseDate(dynamic value) {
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

int? _parseContractDays(dynamic value) {
  if (value == null) {
    return null;
  }
  if (value is num) {
    return value.toInt();
  }
  if (value is! String) {
    return null;
  }

  final input = value.trim().toLowerCase();
  final match = RegExp(r'(\d+)').firstMatch(input);
  if (match == null) {
    return null;
  }

  final amount = int.tryParse(match.group(1)!);
  if (amount == null) {
    return null;
  }

  if (input.contains('month')) {
    return amount * 30;
  }
  if (input.contains('week')) {
    return amount * 7;
  }
  return amount;
}

DateTime _startOfDay(DateTime value) {
  return DateTime(value.year, value.month, value.day);
}

String _countdownLabel(DateTime contractEndDate) {
  final today = _startOfDay(DateTime.now());
  final end = _startOfDay(contractEndDate);
  final difference = end.difference(today).inDays;
  if (difference < 0) {
    return 'Completed';
  }
  final months = difference ~/ 30;
  if (months > 0) {
    return '$months month${months == 1 ? '' : 's'} left';
  }
  return '$difference day${difference == 1 ? '' : 's'} left';
}

String _statusText(String rawStatus) {
  switch (rawStatus.toLowerCase()) {
    case 'active':
      return 'Active';
    case 'disabled':
      return 'Pending Sync';
    case 'arrears':
      return 'In Arrears';
    case 'deleted':
      return 'Inactive';
    default:
      return 'Pending Sync';
  }
}

Color _scoreColor(double? score) {
  if (score == null) {
    return const Color(0xFF9FCFE8);
  }
  if (score >= 90) {
    return const Color(0xFF2F9E6D);
  }
  if (score >= 75) {
    return const Color(0xFFF39C12);
  }
  return const Color(0xFFD64541);
}

Color _statusAccent(String rawStatus) {
  switch (rawStatus.toLowerCase()) {
    case 'active':
      return const Color(0xFF2F9E6D);
    case 'arrears':
      return const Color(0xFFD64541);
    default:
      return const Color(0xFFF39C12);
  }
}

Color _riskBackground(String label) {
  switch (label) {
    case 'Low Risk':
      return const Color(0xFFE8F9F0);
    case 'Medium Risk':
      return const Color(0xFFFFF4E5);
    case 'High Risk':
      return const Color(0xFFFFECEB);
    default:
      return const Color(0xFFF1F7FB);
  }
}

Color _riskForeground(String label) {
  switch (label) {
    case 'Low Risk':
      return const Color(0xFF2F9E6D);
    case 'Medium Risk':
      return const Color(0xFFF39C12);
    case 'High Risk':
      return const Color(0xFFD64541);
    default:
      return const Color(0xFF5C8EAD);
  }
}

String _formatCurrency(double? amount) {
  if (amount == null) {
    return '--';
  }
  final whole = amount.round();
  final digits = whole.abs().toString();
  final chunks = <String>[];
  for (var index = digits.length; index > 0; index -= 3) {
    final start = math.max(0, index - 3);
    chunks.insert(0, digits.substring(start, index));
  }
  final body = chunks.join(',');
  return 'TZS ${whole < 0 ? '-' : ''}$body';
}

String _formatDate(DateTime value) {
  const monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${value.day} ${monthNames[value.month - 1]} ${value.year}';
}

String _formatDateTime(DateTime value) {
  final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
  final minute = value.minute.toString().padLeft(2, '0');
  final suffix = value.hour >= 12 ? 'PM' : 'AM';
  return '${_formatDate(value)} at $hour:$minute $suffix';
}
