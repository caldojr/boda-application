import 'package:boda/services/payment_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({super.key});

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  final PaymentService _paymentService = PaymentService();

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
          'Payments',
          style: TextStyle(
            color: Color(0xFF4DA8DA),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: ownerUid == null
            ? const _PaymentsShell(
                child: _OwnerStateCard(
                  title: 'Owner not signed in',
                  message: 'You must be signed in to review payment approvals.',
                  icon: Icons.person_off_outlined,
                ),
              )
            : StreamBuilder<List<RepaymentRecord>>(
                stream: _paymentService.ownerPendingRepayments(ownerUid),
                builder: (context, pendingSnapshot) {
                  final pending = pendingSnapshot.data ?? const <RepaymentRecord>[];
                  return StreamBuilder<List<RepaymentRecord>>(
                    stream: _paymentService.ownerConfirmedRepayments(ownerUid),
                    builder: (context, confirmedSnapshot) {
                      final confirmed =
                          confirmedSnapshot.data ?? const <RepaymentRecord>[];

                      return _PaymentsShell(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _OwnerPaymentsHero(
                              pendingCount: pending.length,
                              confirmedCount: confirmed.length,
                            ),
                            const SizedBox(height: 20),
                            Column(
                              children: [
                                _PendingApprovalsCard(
                                  repayments: pending,
                                  onConfirm: (repaymentId) async {
                                    try {
                                      await _paymentService.confirmReceipt(
                                        repaymentId: repaymentId,
                                      );
                                      if (!context.mounted) {
                                        return;
                                      }
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Receipt confirmed successfully.',
                                          ),
                                        ),
                                      );
                                    } catch (error) {
                                      if (!context.mounted) {
                                        return;
                                      }
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Could not confirm payment: $error',
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                ),
                                const SizedBox(height: 20),
                                _OwnerHistoryCard(
                                  repayments: confirmed,
                                ),
                              ],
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

class _PaymentsShell extends StatelessWidget {
  const _PaymentsShell({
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
          constraints: BoxConstraints(maxWidth: isWide ? 1180 : 920),
          child: child,
        ),
      ),
    );
  }
}

class _OwnerPaymentsHero extends StatelessWidget {
  const _OwnerPaymentsHero({
    required this.pendingCount,
    required this.confirmedCount,
  });

  final int pendingCount;
  final int confirmedCount;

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
            'Owner Payment Manager',
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Review new repayment requests and confirm them quickly before balances are updated.',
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
              _OwnerHeroPill(label: 'Pending: $pendingCount'),
              _OwnerHeroPill(label: 'Confirmed: $confirmedCount'),
            ],
          ),
        ],
      ),
    );
  }
}

class _OwnerHeroPill extends StatelessWidget {
  const _OwnerHeroPill({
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

class _PendingApprovalsCard extends StatelessWidget {
  const _PendingApprovalsCard({
    required this.repayments,
    required this.onConfirm,
  });

  final List<RepaymentRecord> repayments;
  final Future<void> Function(String repaymentId) onConfirm;

  @override
  Widget build(BuildContext context) {
    return _OwnerSectionCard(
      title: 'Pending Approvals',
      subtitle:
          'Each pending payment appears directly below so you can confirm it right away.',
      child: repayments.isEmpty
          ? const Text(
              'No pending approvals right now.',
              style: TextStyle(
                color: Color(0xFF5C8EAD),
                fontSize: 14,
              ),
            )
          : ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: repayments.length,
              separatorBuilder: (_, __) => const SizedBox(height: 14),
              itemBuilder: (context, index) {
                final record = repayments[index];
                return _OwnerRepaymentItem(
                  record: record,
                  trailing: FilledButton.icon(
                    onPressed: () => onConfirm(record.id),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF2F9E6D),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.verified_outlined),
                    label: const Text('Confirm Receipt'),
                  ),
                );
              },
            ),
    );
  }
}

class _OwnerHistoryCard extends StatelessWidget {
  const _OwnerHistoryCard({
    required this.repayments,
  });

  final List<RepaymentRecord> repayments;

  @override
  Widget build(BuildContext context) {
    return _OwnerSectionCard(
      title: 'Confirmed Payment History',
      subtitle:
          'Recently confirmed payments appear here for quick review.',
      child: repayments.isEmpty
          ? const Text(
              'No confirmed payments yet.',
              style: TextStyle(
                color: Color(0xFF5C8EAD),
                fontSize: 14,
              ),
            )
          : ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: repayments.length,
              separatorBuilder: (_, __) => const SizedBox(height: 14),
              itemBuilder: (context, index) {
                return _OwnerRepaymentItem(
                  record: repayments[index],
                );
              },
            ),
    );
  }
}

class _OwnerRepaymentItem extends StatelessWidget {
  const _OwnerRepaymentItem({
    required this.record,
    this.trailing,
  });

  final RepaymentRecord record;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final color = _colorForMark(record.colorMark);
    final isNarrow = MediaQuery.of(context).size.width < 760;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD7ECFA)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 8,
            height: 120,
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
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${record.riderName} paid ${_formatCurrency(record.amountPaid)} TZS',
                              style: const TextStyle(
                                color: Color(0xFF24516A),
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Created ${_formatDateTime(record.createdAt)} | Due ${_formatDate(record.dueDate)}',
                              style: const TextStyle(
                                color: Color(0xFF5C8EAD),
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Status: ${record.status} | Total Due ${_formatCurrency(record.totalDue)} TZS | Remaining ${_formatCurrency(record.remainingAmount)} TZS',
                              style: const TextStyle(
                                color: Color(0xFF5C8EAD),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (trailing != null && !isNarrow) ...[
                        const SizedBox(width: 12),
                        trailing!,
                      ],
                    ],
                  ),
                  if (trailing != null && isNarrow) ...[
                    const SizedBox(height: 12),
                    trailing!,
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OwnerSectionCard extends StatelessWidget {
  const _OwnerSectionCard({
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

class _OwnerStateCard extends StatelessWidget {
  const _OwnerStateCard({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return _OwnerSectionCard(
      title: title,
      subtitle: message,
      child: Center(
        child: Icon(icon, size: 52, color: const Color(0xFF4DA8DA)),
      ),
    );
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
