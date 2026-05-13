import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class RiderFinanceScreen extends StatefulWidget {
  const RiderFinanceScreen({
    super.key,
    required this.riderName,
    this.riderUid,
  });

  final String riderName;
  final String? riderUid;

  @override
  State<RiderFinanceScreen> createState() => _RiderFinanceScreenState();
}

class _RiderFinanceScreenState extends State<RiderFinanceScreen> {
  final _incomeAmountController = TextEditingController();
  final _incomeNoteController = TextEditingController();
  final _expenseAmountController = TextEditingController();
  final _expenseNoteController = TextEditingController();

  DateTime _incomeDate = _startOfDay(DateTime.now());
  DateTime _expenseDate = _startOfDay(DateTime.now());
  String _expenseCategory = 'Fuel';
  String _expensePeriod = 'Daily';
  bool _savingIncome = false;
  bool _savingExpense = false;

  static const _expenseCategories = [
    'Fuel',
    'Maintenance',
    'Food',
    'Parking',
    'Airtime',
    'Wash',
    'Other',
  ];

  static const _expensePeriods = [
    'Daily',
    'Weekly',
    'Monthly',
  ];

  @override
  void dispose() {
    _incomeAmountController.dispose();
    _incomeNoteController.dispose();
    _expenseAmountController.dispose();
    _expenseNoteController.dispose();
    super.dispose();
  }

  Future<void> _pickIncomeDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _incomeDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null) {
      return;
    }
    setState(() {
      _incomeDate = _startOfDay(picked);
    });
  }

  Future<void> _pickExpenseDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expenseDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null) {
      return;
    }
    setState(() {
      _expenseDate = _startOfDay(picked);
    });
  }

  Future<void> _saveIncome(String riderUid) async {
    final amount = _parseAmount(_incomeAmountController.text);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid daily income amount.')),
      );
      return;
    }

    setState(() {
      _savingIncome = true;
    });

    try {
      final riderRef = FirebaseFirestore.instance.collection('users').doc(riderUid);
      final docId = _dateKey(_incomeDate);
      await riderRef.collection('incomeRecords').doc(docId).set({
        'riderUid': riderUid,
        'amount': amount,
        'note': _incomeNoteController.text.trim(),
        'incomeDate': Timestamp.fromDate(_incomeDate),
        'updatedAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (_isSameDay(_incomeDate, DateTime.now())) {
        await riderRef.set({
          'dailyIncome': amount,
          'estimatedIncome': amount,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      _incomeAmountController.clear();
      _incomeNoteController.clear();

      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Daily income saved successfully.')),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save daily income right now.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _savingIncome = false;
        });
      }
    }
  }

  Future<void> _saveExpense(String riderUid) async {
    final amount = _parseAmount(_expenseAmountController.text);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid expense amount.')),
      );
      return;
    }

    setState(() {
      _savingExpense = true;
    });

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(riderUid)
          .collection('expenses')
          .add({
        'riderUid': riderUid,
        'amount': amount,
        'expenseAmount': amount,
        'category': _expenseCategory,
        'periodType': _expensePeriod.toLowerCase(),
        'note': _expenseNoteController.text.trim(),
        'expenseDate': Timestamp.fromDate(_expenseDate),
        'date': Timestamp.fromDate(_expenseDate),
        'createdAt': FieldValue.serverTimestamp(),
      });

      _expenseAmountController.clear();
      _expenseNoteController.clear();

      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Expense saved successfully.')),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save expense right now.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _savingExpense = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final targetRiderUid = widget.riderUid ?? FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFEAF6FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFEAF6FF),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Income & Expenses',
          style: TextStyle(
            color: Color(0xFF4DA8DA),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: targetRiderUid == null
            ? const _FinanceShell(
                child: _FinanceStateCard(
                  title: 'Rider not found',
                  message: 'We could not identify the rider account for finance records.',
                  icon: Icons.person_off_outlined,
                ),
              )
            : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(targetRiderUid)
                    .snapshots(),
                builder: (context, riderSnapshot) {
                  final riderData = riderSnapshot.data?.data() ?? const <String, dynamic>{};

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
                          final expenseDocs = expenseSnapshot.data?.docs ?? const [];
                          final summary = _FinanceSummary.fromSources(
                            riderData: riderData,
                            incomeDocs: incomeDocs,
                            expenseDocs: expenseDocs,
                          );

                          return _FinanceShell(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _FinanceHero(
                                  riderName: widget.riderName,
                                  summary: summary,
                                ),
                                const SizedBox(height: 20),
                                _SummaryGrid(summary: summary),
                                const SizedBox(height: 20),
                                _SectionCard(
                                  title: 'Record Daily Income',
                                  subtitle:
                                      'Save the amount earned for a day so profit can be calculated after owner repayment and expenses.',
                                  child: Column(
                                    children: [
                                      TextField(
                                        controller: _incomeAmountController,
                                        keyboardType: const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                        decoration: const InputDecoration(
                                          labelText: 'Daily Income Amount',
                                          prefixIcon: Icon(Icons.attach_money_outlined),
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      TextField(
                                        controller: _incomeNoteController,
                                        decoration: const InputDecoration(
                                          labelText: 'Note',
                                          prefixIcon: Icon(Icons.note_alt_outlined),
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      Wrap(
                                        spacing: 12,
                                        runSpacing: 12,
                                        crossAxisAlignment: WrapCrossAlignment.center,
                                        children: [
                                          OutlinedButton.icon(
                                            onPressed: _pickIncomeDate,
                                            icon: const Icon(Icons.calendar_month_outlined),
                                            label: Text(_formatDate(_incomeDate)),
                                          ),
                                          FilledButton.icon(
                                            onPressed: _savingIncome
                                                ? null
                                                : () => _saveIncome(targetRiderUid),
                                            icon: _savingIncome
                                                ? const SizedBox(
                                                    width: 16,
                                                    height: 16,
                                                    child: CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                    ),
                                                  )
                                                : const Icon(Icons.save_outlined),
                                            label: const Text('Save Income'),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 20),
                                _SectionCard(
                                  title: 'Record Expense',
                                  subtitle:
                                      'Store daily, weekly, and monthly expenses so the rider can track real operating costs.',
                                  child: Column(
                                    children: [
                                      TextField(
                                        controller: _expenseAmountController,
                                        keyboardType: const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                        decoration: const InputDecoration(
                                          labelText: 'Expense Amount',
                                          prefixIcon: Icon(Icons.money_off_csred_outlined),
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      DropdownButtonFormField<String>(
                                        value: _expenseCategory,
                                        items: _expenseCategories
                                            .map(
                                              (value) => DropdownMenuItem<String>(
                                                value: value,
                                                child: Text(value),
                                              ),
                                            )
                                            .toList(),
                                        onChanged: (value) {
                                          if (value == null) {
                                            return;
                                          }
                                          setState(() {
                                            _expenseCategory = value;
                                          });
                                        },
                                        decoration: const InputDecoration(
                                          labelText: 'Category',
                                          prefixIcon: Icon(Icons.category_outlined),
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      DropdownButtonFormField<String>(
                                        value: _expensePeriod,
                                        items: _expensePeriods
                                            .map(
                                              (value) => DropdownMenuItem<String>(
                                                value: value,
                                                child: Text(value),
                                              ),
                                            )
                                            .toList(),
                                        onChanged: (value) {
                                          if (value == null) {
                                            return;
                                          }
                                          setState(() {
                                            _expensePeriod = value;
                                          });
                                        },
                                        decoration: const InputDecoration(
                                          labelText: 'Expense Type',
                                          prefixIcon: Icon(Icons.schedule_outlined),
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      TextField(
                                        controller: _expenseNoteController,
                                        decoration: const InputDecoration(
                                          labelText: 'Note',
                                          prefixIcon: Icon(Icons.note_alt_outlined),
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      Wrap(
                                        spacing: 12,
                                        runSpacing: 12,
                                        crossAxisAlignment: WrapCrossAlignment.center,
                                        children: [
                                          OutlinedButton.icon(
                                            onPressed: _pickExpenseDate,
                                            icon: const Icon(Icons.calendar_month_outlined),
                                            label: Text(_formatDate(_expenseDate)),
                                          ),
                                          FilledButton.icon(
                                            onPressed: _savingExpense
                                                ? null
                                                : () => _saveExpense(targetRiderUid),
                                            icon: _savingExpense
                                                ? const SizedBox(
                                                    width: 16,
                                                    height: 16,
                                                    child: CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                    ),
                                                  )
                                                : const Icon(Icons.add_card_outlined),
                                            label: const Text('Save Expense'),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 20),
                                _SectionCard(
                                  title: 'Recent Finance Records',
                                  subtitle:
                                      'Recent income and expense entries stay visible here for review.',
                                  child: Column(
                                    children: [
                                      _SubsectionHeader(title: 'Income Records'),
                                      const SizedBox(height: 12),
                                      incomeDocs.isEmpty
                                          ? const _EmptyText(
                                              message: 'No daily income records yet.',
                                            )
                                          : ListView.separated(
                                              shrinkWrap: true,
                                              physics: const NeverScrollableScrollPhysics(),
                                              itemCount: math.min(incomeDocs.length, 6),
                                              separatorBuilder: (_, __) =>
                                                  const SizedBox(height: 12),
                                              itemBuilder: (context, index) {
                                                final record =
                                                    _IncomeRecord.fromDoc(incomeDocs[index]);
                                                return _FinanceRecordTile(
                                                  color: const Color(0xFF2F9E6D),
                                                  title:
                                                      'Income ${_formatCurrency(record.amount)} TZS',
                                                  subtitle:
                                                      '${_formatDate(record.date)}${record.note.isEmpty ? '' : ' | ${record.note}'}',
                                                  tag: 'Income',
                                                );
                                              },
                                            ),
                                      const SizedBox(height: 20),
                                      _SubsectionHeader(title: 'Expense Records'),
                                      const SizedBox(height: 12),
                                      expenseDocs.isEmpty
                                          ? const _EmptyText(
                                              message: 'No expense records yet.',
                                            )
                                          : ListView.separated(
                                              shrinkWrap: true,
                                              physics: const NeverScrollableScrollPhysics(),
                                              itemCount: math.min(expenseDocs.length, 8),
                                              separatorBuilder: (_, __) =>
                                                  const SizedBox(height: 12),
                                              itemBuilder: (context, index) {
                                                final record =
                                                    _ExpenseRecord.fromDoc(expenseDocs[index]);
                                                return _FinanceRecordTile(
                                                  color: const Color(0xFFD64541),
                                                  title:
                                                      '${record.category} ${_formatCurrency(record.amount)} TZS',
                                                  subtitle:
                                                      '${_formatDate(record.date)} | ${record.periodLabel}${record.note.isEmpty ? '' : ' | ${record.note}'}',
                                                  tag: 'Expense',
                                                );
                                              },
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
                  );
                },
              ),
      ),
    );
  }
}

class _FinanceSummary {
  _FinanceSummary({
    required this.dailyRepayment,
    required this.todayIncome,
    required this.todayExpenses,
    required this.weeklyExpenses,
    required this.monthlyExpenses,
  });

  final double? dailyRepayment;
  final double todayIncome;
  final double todayExpenses;
  final double weeklyExpenses;
  final double monthlyExpenses;

  factory _FinanceSummary.fromSources({
    required Map<String, dynamic> riderData,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> incomeDocs,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> expenseDocs,
  }) {
    final dailyRepayment = _readAmount(
      riderData,
      const ['dailyRepayment', 'installmentAmount', 'nextPaymentAmount'],
    );
    final today = _startOfDay(DateTime.now());
    final tomorrow = today.add(const Duration(days: 1));
    final weekStart = today.subtract(const Duration(days: 6));
    final monthStart = DateTime(today.year, today.month, 1);

    final incomes = incomeDocs.map(_IncomeRecord.fromDoc).toList();
    final expenses = expenseDocs.map(_ExpenseRecord.fromDoc).toList();

    final todayIncome = incomes
        .where((entry) => !entry.date.isBefore(today) && entry.date.isBefore(tomorrow))
        .fold<double>(0, (sum, entry) => sum + entry.amount);

    final todayExpenses = expenses
        .where((entry) => !entry.date.isBefore(today) && entry.date.isBefore(tomorrow))
        .fold<double>(0, (sum, entry) => sum + entry.amount);

    final weeklyExpenses = expenses
        .where((entry) => !entry.date.isBefore(weekStart) && entry.date.isBefore(tomorrow))
        .fold<double>(0, (sum, entry) => sum + entry.amount);

    final monthlyExpenses = expenses
        .where((entry) => !entry.date.isBefore(monthStart) && entry.date.isBefore(tomorrow))
        .fold<double>(0, (sum, entry) => sum + entry.amount);

    return _FinanceSummary(
      dailyRepayment: dailyRepayment,
      todayIncome: todayIncome,
      todayExpenses: todayExpenses,
      weeklyExpenses: weeklyExpenses,
      monthlyExpenses: monthlyExpenses,
    );
  }

  double get netProfitToday => todayIncome - (dailyRepayment ?? 0) - todayExpenses;

  String get todayIncomeLabel => _formatCurrency(todayIncome);
  String get todayExpensesLabel => _formatCurrency(todayExpenses);
  String get weeklyExpensesLabel => _formatCurrency(weeklyExpenses);
  String get monthlyExpensesLabel => _formatCurrency(monthlyExpenses);
  String get dailyRepaymentLabel => _formatCurrency(dailyRepayment);
  String get netProfitTodayLabel => _formatCurrency(netProfitToday);
}

class _IncomeRecord {
  const _IncomeRecord({
    required this.amount,
    required this.date,
    required this.note,
  });

  final double amount;
  final DateTime date;
  final String note;

  factory _IncomeRecord.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    return _IncomeRecord(
      amount: _readSingleAmount(data['amount']) ?? 0,
      date: _readSingleDate(data['incomeDate']) ??
          _readSingleDate(data['date']) ??
          DateTime.now(),
      note: (data['note'] as String?)?.trim() ?? '',
    );
  }
}

class _ExpenseRecord {
  const _ExpenseRecord({
    required this.amount,
    required this.date,
    required this.category,
    required this.periodType,
    required this.note,
  });

  final double amount;
  final DateTime date;
  final String category;
  final String periodType;
  final String note;

  String get periodLabel {
    if (periodType == 'weekly') {
      return 'Weekly';
    }
    if (periodType == 'monthly') {
      return 'Monthly';
    }
    return 'Daily';
  }

  factory _ExpenseRecord.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    return _ExpenseRecord(
      amount: _readSingleAmount(data['amount']) ??
          _readSingleAmount(data['expenseAmount']) ??
          0,
      date: _readSingleDate(data['expenseDate']) ??
          _readSingleDate(data['date']) ??
          _readSingleDate(data['createdAt']) ??
          DateTime.now(),
      category: (data['category'] as String?)?.trim().isNotEmpty == true
          ? (data['category'] as String).trim()
          : 'Expense',
      periodType: ((data['periodType'] as String?) ?? 'daily').trim().toLowerCase(),
      note: (data['note'] as String?)?.trim() ?? '',
    );
  }
}

class _FinanceShell extends StatelessWidget {
  const _FinanceShell({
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
          constraints: BoxConstraints(maxWidth: isWide ? 1120 : 920),
          child: child,
        ),
      ),
    );
  }
}

class _FinanceHero extends StatelessWidget {
  const _FinanceHero({
    required this.riderName,
    required this.summary,
  });

  final String riderName;
  final _FinanceSummary summary;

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
            '$riderName Finance',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Record income and expenses here so the app can calculate daily profit and weekly cost pressure accurately.',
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
              _HeroPill(label: 'Today Income: ${summary.todayIncomeLabel} TZS'),
              _HeroPill(label: 'Today Expenses: ${summary.todayExpensesLabel} TZS'),
              _HeroPill(label: 'Net Today: ${summary.netProfitTodayLabel} TZS'),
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
    required this.summary,
  });

  final _FinanceSummary summary;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        _MetricCard(
          title: 'Today Income',
          value: '${summary.todayIncomeLabel} TZS',
          subtitle: 'Total income recorded for today',
          icon: Icons.payments_outlined,
          accent: const Color(0xFF2F9E6D),
        ),
        _MetricCard(
          title: 'Owner Repayment',
          value: '${summary.dailyRepaymentLabel} TZS',
          subtitle: 'Daily amount expected by the owner',
          icon: Icons.account_balance_wallet_outlined,
          accent: const Color(0xFF4DA8DA),
        ),
        _MetricCard(
          title: 'Today Expenses',
          value: '${summary.todayExpensesLabel} TZS',
          subtitle: 'Total expenses logged today',
          icon: Icons.money_off_csred_outlined,
          accent: const Color(0xFFD64541),
        ),
        _MetricCard(
          title: 'Weekly Expenses',
          value: '${summary.weeklyExpensesLabel} TZS',
          subtitle: 'Last 7 days of recorded expenses',
          icon: Icons.date_range_outlined,
          accent: const Color(0xFFF4B942),
        ),
        _MetricCard(
          title: 'Monthly Expenses',
          value: '${summary.monthlyExpensesLabel} TZS',
          subtitle: 'Current month expense total',
          icon: Icons.calendar_view_month_outlined,
          accent: const Color(0xFF24516A),
        ),
        _MetricCard(
          title: 'Net Profit Today',
          value: '${summary.netProfitTodayLabel} TZS',
          subtitle: 'Income minus owner repayment and today expenses',
          icon: Icons.trending_up_outlined,
          accent: const Color(0xFF7CBA6B),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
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
      width: 240,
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

class _SubsectionHeader extends StatelessWidget {
  const _SubsectionHeader({
    required this.title,
  });

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: Color(0xFF24516A),
        fontSize: 16,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _FinanceRecordTile extends StatelessWidget {
  const _FinanceRecordTile({
    required this.color,
    required this.title,
    required this.subtitle,
    required this.tag,
  });

  final Color color;
  final String title;
  final String subtitle;
  final String tag;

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
            height: 88,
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
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 16, 16, 0),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                tag,
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyText extends StatelessWidget {
  const _EmptyText({
    required this.message,
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    return Text(
      message,
      style: const TextStyle(
        color: Color(0xFF5C8EAD),
        fontSize: 14,
      ),
    );
  }
}

class _FinanceStateCard extends StatelessWidget {
  const _FinanceStateCard({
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

double? _parseAmount(String input) {
  final cleaned = input.replaceAll(RegExp(r'[^0-9.]'), '');
  if (cleaned.isEmpty) {
    return null;
  }
  return double.tryParse(cleaned);
}

DateTime _startOfDay(DateTime value) {
  return DateTime(value.year, value.month, value.day);
}

bool _isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

String _dateKey(DateTime value) {
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '${value.year}-$month-$day';
}

String _formatDate(DateTime value) {
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '${value.year}-$month-$day';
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
