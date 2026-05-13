import 'package:flutter/material.dart';

class RiderDashboardDetailsScreen extends StatelessWidget {
  const RiderDashboardDetailsScreen({
    super.key,
    required this.riderName,
    required this.data,
  });

  final String riderName;
  final dynamic data;

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 980;

    return Scaffold(
      backgroundColor: const Color(0xFFEAF6FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFEAF6FF),
        elevation: 0,
        centerTitle: true,
        title: Text(
          '$riderName Dashboard',
          style: const TextStyle(
            color: Color(0xFF4DA8DA),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: isWide ? 1180 : 920),
              child: Container(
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
                    Center(
                      child: Text(
                        '$riderName Financial Dashboard',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF4DA8DA),
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Center(
                      child: Text(
                        'Repayment progress, current obligations, transaction history, credit standing, and private financial summary for the rider.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF6EBBE5),
                          fontSize: 15,
                          height: 1.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    _StatsSection(data: data),
                    const SizedBox(height: 20),
                    _RiderHighlights(
                      riderName: riderName,
                      data: data,
                    ),
                    const SizedBox(height: 20),
                    _RepaymentSnapshotSection(data: data),
                    const SizedBox(height: 20),
                    _StatusSummarySection(data: data),
                    const SizedBox(height: 20),
                    isWide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 7,
                                child: _TransactionHistorySection(data: data),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                flex: 5,
                                child: _CreditAndPrivateSection(data: data),
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              _TransactionHistorySection(data: data),
                              const SizedBox(height: 20),
                              _CreditAndPrivateSection(data: data),
                            ],
                          ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatsSection extends StatelessWidget {
  const _StatsSection({
    required this.data,
  });

  final dynamic data;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        _StatCard(
          title: 'Repayment Status',
          value: data.accountStatusLabel as String,
          subtitle: data.currentBalance != null
              ? 'Outstanding balance ${data.currentBalanceLabel}'
              : 'Current balance will show here when repayment data exists',
          icon: Icons.task_alt_outlined,
          accent: _statusAccent(data.accountStatusRaw as String),
        ),
        _StatCard(
          title: 'Loan Progress',
          value: data.repaymentProgressPercent == null
              ? '--'
              : '${(data.repaymentProgressPercent as double).round()}%',
          subtitle: data.totalPaid != null && data.totalContractValue != null
              ? '${data.totalPaidLabel} of ${data.totalContractLabel} paid'
              : 'Loan progress will display once payment totals are available',
          icon: Icons.account_balance_wallet_outlined,
          accent: const Color(0xFF2F9E6D),
        ),
        _StatCard(
          title: 'Payment History',
          value: data.latestPaymentLabel == null ? 'Waiting' : 'Available',
          subtitle: (data.latestPaymentLabel as String?) ??
              'Recent confirmed transactions will appear here when they exist',
          icon: Icons.history_outlined,
          accent: const Color(0xFF4DA8DA),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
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
      width: 240,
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

class _RiderHighlights extends StatelessWidget {
  const _RiderHighlights({
    required this.riderName,
    required this.data,
  });

  final String riderName;
  final dynamic data;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFF5FBFF),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Rider Highlights',
            style: TextStyle(
              color: Color(0xFF4DA8DA),
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$riderName can use this space to keep track of important account updates, repayment reminders, and financial progress.',
            style: const TextStyle(
              color: Color(0xFF6EBBE5),
              fontSize: 15,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          _HighlightTile(
            title: 'Repayment Snapshot',
            description: data.repaymentProgressPercent == null
                ? 'The repayment progress section below is ready and will fill in when payment totals are saved.'
                : '${(data.repaymentProgressPercent as double).round()}% of the contract has been paid so far.',
            icon: Icons.pie_chart_outline,
          ),
          const SizedBox(height: 14),
          _HighlightTile(
            title: 'Next Payment Reminder',
            description: data.nextPaymentDue == null
                ? 'Next payment date and amount will be shown here as soon as the rider record contains them.'
                : '${data.nextPaymentDueLabel} for ${data.nextPaymentAmountLabel}.',
            icon: Icons.event_note_outlined,
          ),
          const SizedBox(height: 14),
          _HighlightTile(
            title: 'Loan Eligibility',
            description:
                '${data.riskLevelLabel} status. ${data.loanAvailabilityLabel}.',
            icon: Icons.account_balance_wallet_outlined,
          ),
        ],
      ),
    );
  }
}

class _HighlightTile extends StatelessWidget {
  const _HighlightTile({
    required this.title,
    required this.description,
    required this.icon,
  });

  final String title;
  final String description;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFF5FBFF),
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
                    fontWeight: FontWeight.w700,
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

class _RepaymentSnapshotSection extends StatelessWidget {
  const _RepaymentSnapshotSection({
    required this.data,
  });

  final dynamic data;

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

  final dynamic data;

  @override
  Widget build(BuildContext context) {
    final score = data.consistencyScore as double?;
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

  final dynamic data;

  @override
  Widget build(BuildContext context) {
    final progress = data.repaymentProgressPercent as double?;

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
                hint: progress == null
                    ? 'Awaiting repayment data'
                    : 'Total paid vs contract value',
              ),
              _MiniMetricCard(
                label: 'Ownership Countdown',
                value: data.ownershipCountdownLabel as String,
                hint: data.ownershipCountdownHint as String,
              ),
              _MiniMetricCard(
                label: 'Contract Window',
                value: data.contractDurationLabel as String,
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

  final dynamic data;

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
            value: data.currentBalanceLabel as String,
            subtitle: data.currentBalanceHint as String,
            icon: Icons.account_balance_wallet_outlined,
          ),
          _SummaryInfoCard(
            title: 'Next Payment Due',
            value: data.nextPaymentDueLabel as String,
            subtitle: data.nextPaymentDueHint as String,
            icon: Icons.event_available_outlined,
          ),
          _SummaryInfoCard(
            title: 'Installment Amount',
            value: data.nextPaymentAmountLabel as String,
            subtitle: data.nextPaymentAmountHint as String,
            icon: Icons.payments_outlined,
          ),
          _SummaryInfoCard(
            title: 'Account Status',
            value: data.accountStatusLabel as String,
            subtitle: data.accountStatusHint as String,
            icon: Icons.verified_user_outlined,
            accent: _statusAccent(data.accountStatusRaw as String),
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

  final dynamic data;

  @override
  Widget build(BuildContext context) {
    final transactions = (data.transactions as List).cast<dynamic>();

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
                          data.latestPaymentLabel as String,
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
          if (transactions.isEmpty)
            const _PlaceholderStrip(
              title: 'No transactions yet',
              message:
                  'The last 3 to 5 repayment interactions will appear in this list as soon as payment records are saved.',
            )
          else
            Column(
              children: transactions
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

  final dynamic data;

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
                    value: data.riskLevelLabel as String,
                    background: _riskBackground(data.riskLevelLabel as String),
                    foreground: _riskForeground(data.riskLevelLabel as String),
                  ),
                  _BadgeCard(
                    label: 'Loan Availability',
                    value: data.loanAvailabilityLabel as String,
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
                value: data.dailyNetProfitLabel as String,
                subtitle: data.dailyNetProfitHint as String,
                icon: Icons.trending_up_outlined,
              ),
              _SummaryInfoCard(
                title: 'Weekly Expense Total',
                value: data.weeklyExpenseTotalLabel as String,
                subtitle: data.weeklyExpenseTotalHint as String,
                icon: Icons.receipt_outlined,
              ),
            ],
          ),
        ),
      ],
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

  final dynamic transaction;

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
            transaction.icon as IconData,
            color: transaction.color as Color,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.amountLabel as String,
                  style: const TextStyle(
                    color: Color(0xFF24516A),
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  transaction.dateLabel as String,
                  style: const TextStyle(
                    color: Color(0xFF5C8EAD),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  transaction.statusLabel as String,
                  style: TextStyle(
                    color: transaction.color as Color,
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
