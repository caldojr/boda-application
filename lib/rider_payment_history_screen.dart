import 'package:boda/services/payment_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class RiderPaymentHistoryScreen extends StatelessWidget {
  const RiderPaymentHistoryScreen({
    super.key,
    required this.riderName,
    this.riderUid,
  });

  final String riderName;
  final String? riderUid;

  @override
  Widget build(BuildContext context) {
    final paymentService = PaymentService();
    final targetRiderUid = riderUid ?? FirebaseAuth.instance.currentUser?.uid;
    final isWide = MediaQuery.of(context).size.width >= 980;

    return Scaffold(
      backgroundColor: const Color(0xFFEAF6FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFEAF6FF),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Payment History',
          style: TextStyle(
            color: Color(0xFF4DA8DA),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: targetRiderUid == null
            ? const _HistoryShell(
                child: _HistoryStateCard(
                  title: 'Rider not found',
                  message: 'We could not identify the rider account for history.',
                  icon: Icons.person_off_outlined,
                ),
              )
            : StreamBuilder<List<RepaymentRecord>>(
                stream: paymentService.riderRepayments(targetRiderUid),
                builder: (context, snapshot) {
                  final history = snapshot.data ?? const <RepaymentRecord>[];
                  return _HistoryShell(
                    child: Container(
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
                            '$riderName Payment History',
                            style: const TextStyle(
                              color: Color(0xFF4DA8DA),
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'This ListView shows pending and confirmed submissions with the required left-side color indicator.',
                            style: TextStyle(
                              color: Color(0xFF6EBBE5),
                              fontSize: 15,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 20),
                          history.isEmpty
                              ? const Text(
                                  'No payment history yet.',
                                  style: TextStyle(
                                    color: Color(0xFF5C8EAD),
                                    fontSize: 14,
                                  ),
                                )
                              : ListView.separated(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: history.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(height: 12),
                                  itemBuilder: (context, index) {
                                    return _HistoryItem(record: history[index]);
                                  },
                                ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _HistoryShell extends StatelessWidget {
  const _HistoryShell({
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
          constraints: BoxConstraints(maxWidth: isWide ? 1100 : 920),
          child: child,
        ),
      ),
    );
  }
}

class _HistoryItem extends StatelessWidget {
  const _HistoryItem({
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
                    'Status: ${record.status}',
                    style: const TextStyle(
                      color: Color(0xFF5C8EAD),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Due ${_formatDate(record.dueDate)} | Total Due ${_formatCurrency(record.totalDue)} TZS | Remaining ${_formatCurrency(record.remainingAmount)} TZS',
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

class _HistoryStateCard extends StatelessWidget {
  const _HistoryStateCard({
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
        children: [
          Icon(icon, size: 52, color: const Color(0xFF4DA8DA)),
          const SizedBox(height: 16),
          Text(
            title,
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
