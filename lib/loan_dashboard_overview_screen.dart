import 'package:boda/ai_assistant_screen.dart';
import 'package:boda/loan_applications_screen.dart';
import 'package:boda/loan_officers_screen.dart';
import 'package:boda/services/loan_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class LoanDashboardOverviewScreen extends StatelessWidget {
  const LoanDashboardOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final loanService = LoanService();

    return Scaffold(
      backgroundColor: const Color(0xFFEAF6FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFEAF6FF),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Loan Dashboard',
          style: TextStyle(
            color: Color(0xFF4DA8DA),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: FutureBuilder<LoanAccessContext>(
          future: loanService.loadCurrentContext(),
          builder: (context, contextSnapshot) {
            if (contextSnapshot.hasError) {
              return _LoanShell(
                child: _StateCard(
                  title: 'Loan access unavailable',
                  message: '${contextSnapshot.error}',
                  icon: Icons.lock_outline,
                ),
              );
            }

            if (!contextSnapshot.hasData) {
              return const _LoanShell(
                child: _StateCard(
                  title: 'Loading loan workspace',
                  message: 'Preparing dashboard metrics for the loan team.',
                  icon: Icons.hourglass_top_rounded,
                ),
              );
            }

            final access = contextSnapshot.data!;
            return StreamBuilder<List<LoanApplicationRecord>>(
              stream: loanService.applicationStream(access.providerId),
              builder: (context, applicationSnapshot) {
                final applications =
                    applicationSnapshot.data ?? const <LoanApplicationRecord>[];
                return StreamBuilder<List<LoanOfficerRecord>>(
                  stream: loanService.officerStream(access.providerId),
                  builder: (context, officerSnapshot) {
                    final officers =
                        officerSnapshot.data ?? const <LoanOfficerRecord>[];
                    final metrics =
                        _LoanDashboardMetrics.fromData(applications, officers);

                    return _LoanShell(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _HeroSection(
                            access: access,
                            metrics: metrics,
                          ),
                          const SizedBox(height: 20),
                          _TwoColumnWrap(
                            spacing: 16,
                            runSpacing: 16,
                            children: [
                              _SummaryCard(
                                label: 'Applications',
                                value: '${metrics.totalApplications}',
                                hint: 'All recorded rider loan applications',
                                accent: const Color(0xFF4DA8DA),
                              ),
                              _SummaryCard(
                                label: 'Submitted',
                                value: '${metrics.submittedApplications}',
                                hint: 'Applications waiting for officer review',
                                accent: const Color(0xFF4DA8DA),
                              ),
                              _SummaryCard(
                                label: 'Under Review',
                                value: '${metrics.underReviewApplications}',
                                hint: 'Applications currently being assessed',
                                accent: const Color(0xFFF4B942),
                              ),
                              _SummaryCard(
                                label: 'Approved',
                                value: '${metrics.approvedApplications}',
                                hint: 'Approved but not yet marked as given out',
                                accent: const Color(0xFF2F9E6D),
                              ),
                              _SummaryCard(
                                label: 'Rejected',
                                value: '${metrics.rejectedApplications}',
                                hint: 'Applications declined after review',
                                accent: const Color(0xFFD64541),
                              ),
                              _SummaryCard(
                                label: 'Loans Given Out',
                                value: '${metrics.disbursedApplications}',
                                hint: 'Applications already marked as given out',
                                accent: const Color(0xFF24516A),
                              ),
                              _SummaryCard(
                                label: 'Loan Value',
                                value: '${metrics.totalRequestedLabel} TZS',
                                hint: 'Total requested value across applications',
                                accent: const Color(0xFF24516A),
                              ),
                              _SummaryCard(
                                label: 'Recovered',
                                value: '${metrics.totalRecoveredLabel} TZS',
                                hint: 'Total loan repayments collected so far',
                                accent: const Color(0xFF2F9E6D),
                              ),
                              _SummaryCard(
                                label: 'Outstanding',
                                value: '${metrics.totalOutstandingLabel} TZS',
                                hint: 'Remaining loan balance across disbursed loans',
                                accent: const Color(0xFFD64541),
                              ),
                              _SummaryCard(
                                label: 'Active Loans',
                                value: '${metrics.activeLoans}',
                                hint: 'Disbursed loans that still have a balance',
                                accent: const Color(0xFFF4B942),
                              ),
                              _SummaryCard(
                                label: 'Loan Officers',
                                value: '${metrics.totalOfficers}',
                                hint: 'Officers linked to this loan provider',
                                accent: const Color(0xFF6B8E23),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          _SectionCard(
                            title: 'Quick Actions',
                            subtitle:
                                'Move quickly into operations or staff management from the dashboard.',
                            child: Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                FilledButton.icon(
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (context) =>
                                            const LoanApplicationsScreen(),
                                      ),
                                    );
                                  },
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFF4DA8DA),
                                    foregroundColor: Colors.white,
                                  ),
                                  icon: const Icon(Icons.assignment_outlined),
                                  label: const Text('Open Applications'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (context) =>
                                            const LoanOfficersScreen(),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.badge_outlined),
                                  label: const Text('Manage Loan Officers'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (context) =>
                                            const AiAssistantScreen(),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.auto_awesome_rounded),
                                  label: const Text('Open AI Copilot'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () async {
                                    await FirebaseAuth.instance.signOut();
                                    if (!context.mounted) {
                                      return;
                                    }
                                    Navigator.of(context)
                                        .popUntil((route) => route.isFirst);
                                  },
                                  icon: const Icon(Icons.logout_outlined),
                                  label: const Text('Log Out'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          _SectionCard(
                            title: 'Recent Loan Activity',
                            subtitle:
                                'The latest rider loan applications appear here so the team can review what changed most recently.',
                            child: applications.isEmpty
                                ? const Text(
                                    'No loan applications have been recorded yet.',
                                    style: TextStyle(
                                      color: Color(0xFF5C8EAD),
                                      fontSize: 14,
                                    ),
                                  )
                                : ListView.separated(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    itemCount: applications.take(6).length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(height: 12),
                                    itemBuilder: (context, index) {
                                      final application = applications[index];
                                      return _ActivityTile(
                                        title:
                                            '${application.riderName} requested ${_formatCurrency(application.requestedAmount)} TZS',
                                        subtitle:
                                            '${application.ownerBusinessName} | ${application.status.toUpperCase()} | ${_formatDateTime(application.createdAt)}',
                                        accent:
                                            _statusAccent(application.status),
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
        ),
      ),
    );
  }
}

class _LoanDashboardMetrics {
  const _LoanDashboardMetrics({
    required this.totalApplications,
    required this.submittedApplications,
    required this.underReviewApplications,
    required this.approvedApplications,
    required this.rejectedApplications,
    required this.disbursedApplications,
    required this.totalRequested,
    required this.totalRecovered,
    required this.totalOutstanding,
    required this.activeLoans,
    required this.totalOfficers,
  });

  final int totalApplications;
  final int submittedApplications;
  final int underReviewApplications;
  final int approvedApplications;
  final int rejectedApplications;
  final int disbursedApplications;
  final double totalRequested;
  final double totalRecovered;
  final double totalOutstanding;
  final int activeLoans;
  final int totalOfficers;

  factory _LoanDashboardMetrics.fromData(
    List<LoanApplicationRecord> applications,
    List<LoanOfficerRecord> officers,
  ) {
    return _LoanDashboardMetrics(
      totalApplications: applications.length,
      submittedApplications:
          applications.where((item) => item.status == 'submitted').length,
      underReviewApplications:
          applications.where((item) => item.status == 'under_review').length,
      approvedApplications:
          applications.where((item) => item.status == 'approved').length,
      rejectedApplications:
          applications.where((item) => item.status == 'rejected').length,
      disbursedApplications:
          applications.where((item) => item.status == 'disbursed').length,
      totalRequested:
          applications.fold<double>(0, (sum, item) => sum + item.requestedAmount),
      totalRecovered:
          applications.fold<double>(0, (sum, item) => sum + item.totalLoanRepaid),
      totalOutstanding: applications
          .where((item) => item.status == 'disbursed')
          .fold<double>(0, (sum, item) => sum + item.remainingLoanBalance),
      activeLoans: applications
          .where((item) =>
              item.status == 'disbursed' && item.remainingLoanBalance > 0)
          .length,
      totalOfficers: officers.length,
    );
  }

  String get totalRequestedLabel => _formatCurrency(totalRequested);
  String get totalRecoveredLabel => _formatCurrency(totalRecovered);
  String get totalOutstandingLabel => _formatCurrency(totalOutstanding);
}

class _HeroSection extends StatelessWidget {
  const _HeroSection({
    required this.access,
    required this.metrics,
  });

  final LoanAccessContext access;
  final _LoanDashboardMetrics metrics;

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
            access.providerName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Signed in as ${access.viewerName}. This dashboard tracks rider loan applications, confirmations, disbursements, and the officers handling them.',
            style: const TextStyle(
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
              _HeroPill(label: 'Submitted: ${metrics.submittedApplications}'),
              _HeroPill(label: 'Under Review: ${metrics.underReviewApplications}'),
              _HeroPill(label: 'Approved: ${metrics.approvedApplications}'),
              _HeroPill(label: 'Given Out: ${metrics.disbursedApplications}'),
              _HeroPill(label: 'Recovered: ${metrics.totalRecoveredLabel} TZS'),
              _HeroPill(label: 'Officers: ${metrics.totalOfficers}'),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.label});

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

class _LoanShell extends StatelessWidget {
  const _LoanShell({required this.child});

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
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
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

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({
    required this.title,
    required this.subtitle,
    required this.accent,
  });

  final String title;
  final String subtitle;
  final Color accent;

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
              color: accent,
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
                    title,
                    style: const TextStyle(
                      color: Color(0xFF24516A),
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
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
      padding: const EdgeInsets.all(28),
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
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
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

Color _statusAccent(String status) {
  switch (status) {
    case 'approved':
      return const Color(0xFF2F9E6D);
    case 'rejected':
      return const Color(0xFFD64541);
    case 'disbursed':
      return const Color(0xFF24516A);
    default:
      return const Color(0xFFF4B942);
  }
}

String _formatCurrency(double value) {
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

String _formatDateTime(DateTime? value) {
  if (value == null) {
    return '--';
  }
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  final hour = value.hour.toString().padLeft(2, '0');
  final minute = value.minute.toString().padLeft(2, '0');
  return '${value.year}-$month-$day $hour:$minute';
}
