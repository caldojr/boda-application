import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminPaymentsScreen extends StatefulWidget {
  const AdminPaymentsScreen({super.key});

  @override
  State<AdminPaymentsScreen> createState() => _AdminPaymentsScreenState();
}

class _AdminPaymentsScreenState extends State<AdminPaymentsScreen> {
  String _selectedStatus = 'all';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEAF6FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFEAF6FF),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Admin Payments',
          style: TextStyle(
            color: Color(0xFF4DA8DA),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('repayments').snapshots(),
          builder: (context, snapshot) {
            final docs =
                snapshot.data?.docs ?? const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
            final payments = docs.map(_AdminPaymentRecord.fromDoc).where((payment) {
              return _selectedStatus == 'all' || payment.status == _selectedStatus;
            }).toList()
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

            final pendingTotal = payments
                .where((payment) => payment.status == 'pending')
                .fold<double>(0, (sum, payment) => sum + payment.amountPaid);
            final confirmedTotal = payments
                .where((payment) => payment.status == 'confirmed')
                .fold<double>(0, (sum, payment) => sum + payment.amountPaid);

            return _AdminShell(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionCard(
                    title: 'Payment Monitoring',
                    subtitle:
                        'Track platform-wide repayment submissions and quickly narrow by approval status.',
                    child: Wrap(
                      spacing: 14,
                      runSpacing: 14,
                      children: [
                        SizedBox(
                          width: 220,
                          child: DropdownButtonFormField<String>(
                            value: _selectedStatus,
                            decoration: const InputDecoration(
                              labelText: 'Payment Status',
                              prefixIcon: Icon(Icons.filter_alt_outlined),
                            ),
                            items: const [
                              DropdownMenuItem(value: 'all', child: Text('All')),
                              DropdownMenuItem(value: 'pending', child: Text('Pending')),
                              DropdownMenuItem(value: 'confirmed', child: Text('Confirmed')),
                            ],
                            onChanged: (value) {
                              if (value == null) {
                                return;
                              }
                              setState(() {
                                _selectedStatus = value;
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      _SummaryCard(
                        title: 'Filtered Payments',
                        value: '${payments.length}',
                        subtitle: 'Payments matching current filter',
                        icon: Icons.receipt_long_outlined,
                        accent: const Color(0xFF4DA8DA),
                      ),
                      _SummaryCard(
                        title: 'Pending Amount',
                        value: '${_formatCurrency(pendingTotal)} TZS',
                        subtitle: 'Pending value under current filter',
                        icon: Icons.hourglass_top_outlined,
                        accent: const Color(0xFFD64541),
                      ),
                      _SummaryCard(
                        title: 'Confirmed Amount',
                        value: '${_formatCurrency(confirmedTotal)} TZS',
                        subtitle: 'Confirmed value under current filter',
                        icon: Icons.verified_outlined,
                        accent: const Color(0xFF2F9E6D),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _SectionCard(
                    title: 'All Repayment Records',
                    subtitle:
                        'The newest records appear first so the admin can monitor approval flow and suspicious patterns.',
                    child: payments.isEmpty
                        ? const Text(
                            'No repayments match the current filter.',
                            style: TextStyle(
                              color: Color(0xFF5C8EAD),
                              fontSize: 14,
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: payments.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              return _PaymentTile(payment: payments[index]);
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AdminPaymentRecord {
  const _AdminPaymentRecord({
    required this.riderName,
    required this.ownerId,
    required this.amountPaid,
    required this.status,
    required this.totalDue,
    required this.remainingAmount,
    required this.createdAt,
  });

  final String riderName;
  final String ownerId;
  final double amountPaid;
  final String status;
  final double totalDue;
  final double remainingAmount;
  final DateTime createdAt;

  factory _AdminPaymentRecord.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    return _AdminPaymentRecord(
      riderName: (data['riderName'] as String?) ?? 'Rider',
      ownerId: (data['ownerId'] as String?) ?? '--',
      amountPaid: _readSingleAmount(data['amountPaid']) ?? 0,
      status: ((data['status'] as String?) ?? 'pending').trim(),
      totalDue: _readSingleAmount(data['totalDue']) ?? 0,
      remainingAmount: _readSingleAmount(data['remainingAmount']) ?? 0,
      createdAt: _readSingleDate(data['createdAt']) ?? DateTime.now(),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({
    required this.payment,
  });

  final _AdminPaymentRecord payment;

  @override
  Widget build(BuildContext context) {
    final accent = payment.status == 'confirmed'
        ? const Color(0xFF2F9E6D)
        : const Color(0xFFF4B942);

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FCFF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD7ECFA)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '${payment.riderName} paid ${_formatCurrency(payment.amountPaid)} TZS',
                  style: const TextStyle(
                    color: Color(0xFF24516A),
                    fontSize: 16,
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
                    payment.status.toUpperCase(),
                    style: TextStyle(
                      color: accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Owner: ${payment.ownerId}',
              style: const TextStyle(
                color: Color(0xFF5C8EAD),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Created ${_formatDateTime(payment.createdAt)} | Total Due ${_formatCurrency(payment.totalDue)} TZS | Remaining ${_formatCurrency(payment.remainingAmount)} TZS',
              style: const TextStyle(
                color: Color(0xFF5C8EAD),
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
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
