import 'package:boda/services/payment_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class RiderPaymentsScreen extends StatefulWidget {
  const RiderPaymentsScreen({
    super.key,
    required this.riderName,
    this.riderUid,
  });

  final String riderName;
  final String? riderUid;

  @override
  State<RiderPaymentsScreen> createState() => _RiderPaymentsScreenState();
}

class _RiderPaymentsScreenState extends State<RiderPaymentsScreen> {
  final PaymentService _paymentService = PaymentService();
  final TextEditingController _amountController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _submitPayment({
    required String riderUid,
    required String riderName,
  }) async {
    final amount = _parseAmount(_amountController.text);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid payment amount.')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      await _paymentService.submitRiderPayment(
        riderUid: riderUid,
        riderName: riderName,
        amountPaid: amount,
      );
      _amountController.clear();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Payment submitted. Waiting for owner confirmation.'),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not submit payment: $error')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final targetRiderUid = widget.riderUid ?? FirebaseAuth.instance.currentUser?.uid;
    final isWide = MediaQuery.of(context).size.width >= 980;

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
        child: targetRiderUid == null
            ? const _PaymentsShell(
                child: _StateCard(
                  title: 'Rider not found',
                  message: 'We could not identify the rider account for payments.',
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
                    return const _PaymentsShell(
                      child: _StateCard(
                        title: 'Loading payments',
                        message: 'Preparing repayment target and history.',
                        icon: Icons.hourglass_top_rounded,
                      ),
                    );
                  }

                  final riderData = riderSnapshot.data?.data() ?? <String, dynamic>{};
                  final riderName = ((riderData['name'] as String?)?.trim().isNotEmpty ?? false)
                      ? (riderData['name'] as String).trim()
                      : widget.riderName;

                  return StreamBuilder<List<RepaymentRecord>>(
                    stream: _paymentService.riderRepayments(targetRiderUid),
                    builder: (context, historySnapshot) {
                      final history = historySnapshot.data ?? const <RepaymentRecord>[];
                      final snapshot = _paymentService.buildSnapshot(
                        riderData: riderData,
                        history: history,
                      );

                      return _PaymentsShell(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _RiderPaymentHero(
                              riderName: riderName,
                              snapshot: snapshot,
                            ),
                            const SizedBox(height: 20),
                            isWide
                                ? Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        flex: 5,
                                        child: _PaymentFormCard(
                                          snapshot: snapshot,
                                          amountController: _amountController,
                                          isSubmitting: _isSubmitting,
                                          onSubmit: () => _submitPayment(
                                            riderUid: targetRiderUid,
                                            riderName: riderName,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 20),
                                      Expanded(
                                        flex: 7,
                                        child: _PaymentHistoryCard(
                                          title: 'Payment History',
                                          history: history,
                                          emptyMessage:
                                              'Your repayment submissions will appear here as a ListView.',
                                        ),
                                      ),
                                    ],
                                  )
                                : Column(
                                    children: [
                                      _PaymentFormCard(
                                        snapshot: snapshot,
                                        amountController: _amountController,
                                        isSubmitting: _isSubmitting,
                                        onSubmit: () => _submitPayment(
                                          riderUid: targetRiderUid,
                                          riderName: riderName,
                                        ),
                                      ),
                                      const SizedBox(height: 20),
                                      _PaymentHistoryCard(
                                        title: 'Payment History',
                                        history: history,
                                        emptyMessage:
                                            'Your repayment submissions will appear here as a ListView.',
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

class _RiderPaymentHero extends StatelessWidget {
  const _RiderPaymentHero({
    required this.riderName,
    required this.snapshot,
  });

  final String riderName;
  final RiderPaymentSnapshot snapshot;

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
            '$riderName Payments',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'You still have ${_formatCurrency(snapshot.remainingAmount)} TZS to pay for today/overdue.',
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
              _HeroPill(label: 'Daily Target: ${_formatCurrency(snapshot.dailyTarget)}'),
              _HeroPill(label: 'Overdue Rollover: ${_formatCurrency(snapshot.carryOverAmount)}'),
              _HeroPill(label: 'Total Due: ${_formatCurrency(snapshot.totalDue)}'),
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

class _PaymentFormCard extends StatelessWidget {
  const _PaymentFormCard({
    required this.snapshot,
    required this.amountController,
    required this.isSubmitting,
    required this.onSubmit,
  });

  final RiderPaymentSnapshot snapshot;
  final TextEditingController amountController;
  final bool isSubmitting;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Pay Now',
      subtitle:
          'Submit a payment request. It will be saved as pending until the owner confirms receipt.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SummaryBanner(
            message:
                'You still have ${_formatCurrency(snapshot.remainingAmount)} TZS to pay for today/overdue.',
            colorMark: snapshot.colorMark,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Amount To Pay',
              hintText: 'Enter amount in TZS',
              prefixIcon: Icon(Icons.payments_outlined),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _MiniDueCard(
                label: 'Daily Target',
                value: _formatCurrency(snapshot.dailyTarget),
              ),
              _MiniDueCard(
                label: 'Total Due',
                value: _formatCurrency(snapshot.totalDue),
              ),
              _MiniDueCard(
                label: 'Remaining',
                value: _formatCurrency(snapshot.remainingAmount),
              ),
            ],
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: isSubmitting ? null : onSubmit,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF4DA8DA),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
            ),
            icon: isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send_outlined),
            label: Text(isSubmitting ? 'Submitting...' : 'Submit Payment'),
          ),
        ],
      ),
    );
  }
}

class _MiniDueCard extends StatelessWidget {
  const _MiniDueCard({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 160,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF5FBFF),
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
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentHistoryCard extends StatelessWidget {
  const _PaymentHistoryCard({
    required this.title,
    required this.history,
    required this.emptyMessage,
  });

  final String title;
  final List<RepaymentRecord> history;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: title,
      subtitle: 'Each item uses a vertical color indicator on the left side.',
      child: history.isEmpty
          ? Text(
              emptyMessage,
              style: const TextStyle(
                color: Color(0xFF5C8EAD),
                fontSize: 14,
              ),
            )
          : ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: history.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                return _RepaymentHistoryItem(record: history[index]);
              },
            ),
    );
  }
}

class _RepaymentHistoryItem extends StatelessWidget {
  const _RepaymentHistoryItem({
    required this.record,
  });

  final RepaymentRecord record;

  @override
  Widget build(BuildContext context) {
    final color = _colorForMark(record.colorMark);
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF5FBFF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD7ECFA)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 8,
            height: 96,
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
                    'Status: ${record.status} | Remaining: ${_formatCurrency(record.remainingAmount)} TZS',
                    style: const TextStyle(
                      color: Color(0xFF5C8EAD),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Due ${_formatDate(record.dueDate)} | Total Due ${_formatCurrency(record.totalDue)} TZS',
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

class _SummaryBanner extends StatelessWidget {
  const _SummaryBanner({
    required this.message,
    required this.colorMark,
  });

  final String message;
  final String colorMark;

  @override
  Widget build(BuildContext context) {
    final color = _colorForMark(colorMark);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        message,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          height: 1.5,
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
    return _SectionCard(
      title: title,
      subtitle: message,
      child: Center(
        child: Icon(icon, size: 52, color: const Color(0xFF4DA8DA)),
      ),
    );
  }
}

double? _parseAmount(String input) {
  final cleaned = input.replaceAll(RegExp(r'[^0-9.]'), '');
  if (cleaned.isEmpty) {
    return null;
  }
  return double.tryParse(cleaned);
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
