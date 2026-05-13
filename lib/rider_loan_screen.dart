import 'package:boda/services/loan_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class RiderLoanScreen extends StatefulWidget {
  const RiderLoanScreen({
    super.key,
    required this.riderName,
    this.riderUid,
  });

  final String riderName;
  final String? riderUid;

  @override
  State<RiderLoanScreen> createState() => _RiderLoanScreenState();
}

class _RiderLoanScreenState extends State<RiderLoanScreen> {
  final LoanService _loanService = LoanService();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _requestedAmountController =
      TextEditingController();
  final TextEditingController _purposeController = TextEditingController();

  String? _selectedProviderId;
  bool _isSubmitting = false;
  String? _busyApplicationId;

  @override
  void dispose() {
    _requestedAmountController.dispose();
    _purposeController.dispose();
    super.dispose();
  }

  Future<void> _submitApplication(String riderUid) async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (_selectedProviderId == null || _selectedProviderId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select a loan company before sending the application.'),
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });
    try {
      await _loanService.createRiderLoanApplication(
        riderUid: riderUid,
        providerId: _selectedProviderId!,
        requestedAmount: _requestedAmountController.text,
        purpose: _purposeController.text,
      );
      _requestedAmountController.clear();
      _purposeController.clear();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Loan application sent successfully.'),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not send application: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Future<void> _submitLoanPayment({
    required LoanApplicationRecord application,
    required String riderUid,
    required double amountPaid,
  }) async {
    setState(() {
      _busyApplicationId = application.id;
    });
    try {
      await _loanService.submitLoanRepayment(
        application: application,
        riderUid: riderUid,
        riderName: widget.riderName,
        amountPaid: amountPaid,
      );
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Loan payment submitted. It will appear in history after officer approval.'),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not submit loan payment: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _busyApplicationId = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final riderUid = widget.riderUid ?? FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFEAF6FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFEAF6FF),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Loan Applications',
          style: TextStyle(
            color: Color(0xFF4DA8DA),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: riderUid == null
            ? const _LoanShell(
                child: _StateCard(
                  title: 'Rider account missing',
                  message:
                      'We could not identify the rider account for sending a loan application.',
                  icon: Icons.person_off_outlined,
                ),
              )
            : StreamBuilder<List<LoanProviderRecord>>(
                stream: _loanService.providerStream(),
                builder: (context, providerSnapshot) {
                  final providers =
                      providerSnapshot.data ?? const <LoanProviderRecord>[];
                  return StreamBuilder<List<LoanApplicationRecord>>(
                    stream: _loanService.riderApplicationStream(riderUid),
                    builder: (context, applicationSnapshot) {
                      final applications = applicationSnapshot.data ??
                          const <LoanApplicationRecord>[];

                      return _LoanShell(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _SectionCard(
                              title: 'Apply For A Loan',
                              subtitle:
                                  'Choose a loan company and send your application. Your rider profile, repayment history, consistency, and other recorded system details are attached automatically.',
                              child: Form(
                                key: _formKey,
                                child: Wrap(
                                  spacing: 14,
                                  runSpacing: 14,
                                  children: [
                                    SizedBox(
                                      width: 280,
                                      child: DropdownButtonFormField<String>(
                                        value: _selectedProviderId,
                                        decoration: const InputDecoration(
                                          labelText: 'Loan Company',
                                          prefixIcon:
                                              Icon(Icons.business_center_outlined),
                                        ),
                                        items: providers
                                            .where((provider) =>
                                                provider.accountStatus ==
                                                'active')
                                            .map(
                                              (provider) =>
                                                  DropdownMenuItem<String>(
                                                value: provider.uid,
                                                child:
                                                    Text(provider.displayName),
                                              ),
                                            )
                                            .toList(),
                                        onChanged: (value) {
                                          setState(() {
                                            _selectedProviderId = value;
                                          });
                                        },
                                      ),
                                    ),
                                    SizedBox(
                                      width: 220,
                                      child: TextFormField(
                                        controller: _requestedAmountController,
                                        keyboardType: TextInputType.number,
                                        decoration: const InputDecoration(
                                          labelText: 'Requested Amount',
                                          prefixIcon: Icon(
                                            Icons.account_balance_wallet_outlined,
                                          ),
                                        ),
                                        validator: _required(
                                          'Enter requested amount.',
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 460,
                                      child: TextFormField(
                                        controller: _purposeController,
                                        maxLines: 3,
                                        decoration: const InputDecoration(
                                          labelText: 'Purpose / Why You Need The Loan',
                                          prefixIcon:
                                              Icon(Icons.description_outlined),
                                        ),
                                        validator:
                                            _required('Enter loan purpose.'),
                                      ),
                                    ),
                                    FilledButton.icon(
                                      onPressed: _isSubmitting
                                          ? null
                                          : () async => _submitApplication(
                                                riderUid,
                                              ),
                                      style: FilledButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFF4DA8DA),
                                        foregroundColor: Colors.white,
                                      ),
                                      icon: const Icon(Icons.send_outlined),
                                      label: Text(
                                        _isSubmitting
                                            ? 'Sending...'
                                            : 'Send Application',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            _SectionCard(
                              title: 'Available Loan Companies',
                              subtitle:
                                  'These are the loan companies currently registered in the system and available to receive rider applications.',
                              child: providers.isEmpty
                                  ? const Text(
                                      'No loan companies are available yet.',
                                      style: TextStyle(
                                        color: Color(0xFF5C8EAD),
                                        fontSize: 14,
                                      ),
                                    )
                                  : Wrap(
                                      spacing: 12,
                                      runSpacing: 12,
                                      children: providers.map((provider) {
                                        return _ProviderCard(provider: provider);
                                      }).toList(),
                                    ),
                            ),
                            const SizedBox(height: 20),
                            _SectionCard(
                            title: 'My Loan Applications',
                              subtitle:
                                  'Track every application you have sent, see the latest status, pay active loans, and communicate directly with the selected loan company.',
                              child: applications.isEmpty
                                  ? const Text(
                                      'You have not sent any loan applications yet.',
                                      style: TextStyle(
                                        color: Color(0xFF5C8EAD),
                                        fontSize: 14,
                                      ),
                                    )
                                  : ListView.separated(
                                      shrinkWrap: true,
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      itemCount: applications.length,
                                      separatorBuilder: (_, __) =>
                                          const SizedBox(height: 12),
                                      itemBuilder: (context, index) {
                                        final application = applications[index];
                                        return _RiderApplicationTile(
                                          application: application,
                                          riderUid: riderUid,
                                          riderName: widget.riderName,
                                          isBusy:
                                              _busyApplicationId == application.id,
                                          onSubmitPayment: application.status == 'disbursed'
                                              ? () async {
                                                  final amount =
                                                      await _showPaymentDialog();
                                                  if (amount == null) {
                                                    return;
                                                  }
                                                  await _submitLoanPayment(
                                                    application: application,
                                                    riderUid: riderUid,
                                                    amountPaid: amount,
                                                  );
                                                }
                                              : null,
                                          onOpenChat: () {
                                            showDialog<void>(
                                              context: context,
                                              builder: (context) =>
                                                  _LoanChatDialog(
                                                applicationId: application.id,
                                                senderUid: riderUid,
                                                senderName: widget.riderName,
                                                senderRole: 'rider',
                                                title:
                                                    'Chat With ${application.providerName}',
                                              ),
                                            );
                                          },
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
              ),
      ),
    );
  }

  Future<double?> _showPaymentDialog() async {
    final controller = TextEditingController();
    final amount = await showDialog<double>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Pay Loan'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Loan Payment Amount',
              prefixIcon: Icon(Icons.account_balance_wallet_outlined),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final parsed = double.tryParse(
                  controller.text.trim().replaceAll(',', ''),
                );
                if (parsed == null || parsed <= 0) {
                  return;
                }
                Navigator.of(context).pop(parsed);
              },
              child: const Text('Submit'),
            ),
          ],
        );
      },
    );
    controller.dispose();
    return amount;
  }
}

class _ProviderCard extends StatelessWidget {
  const _ProviderCard({
    required this.provider,
  });

  final LoanProviderRecord provider;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 260,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FCFF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD7ECFA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            provider.displayName,
            style: const TextStyle(
              color: Color(0xFF24516A),
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Email: ${provider.email}',
            style: const TextStyle(color: Color(0xFF5C8EAD), fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            'Phone: ${provider.phone}',
            style: const TextStyle(color: Color(0xFF5C8EAD), fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _RiderApplicationTile extends StatelessWidget {
  const _RiderApplicationTile({
    required this.application,
    required this.riderUid,
    required this.riderName,
    required this.isBusy,
    required this.onSubmitPayment,
    required this.onOpenChat,
  });

  final LoanApplicationRecord application;
  final String riderUid;
  final String riderName;
  final bool isBusy;
  final Future<void> Function()? onSubmitPayment;
  final VoidCallback onOpenChat;

  @override
  Widget build(BuildContext context) {
    final accent = _statusAccent(application.status);
    final consistency = _readAmountFromMap(
      application.riderSnapshot,
      const ['consistencyScore', 'lifetimeConsistencyScore'],
    );
    final totalPaid = _readAmountFromMap(
      application.paymentSummary,
      const ['totalConfirmedPaid'],
    );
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
                  application.providerName,
                  style: const TextStyle(
                    color: Color(0xFF24516A),
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: accent.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    _statusLabel(application.status),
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
              'Requested: ${_formatCurrency(application.requestedAmount)} TZS | Owner: ${application.ownerBusinessName}',
              style: const TextStyle(color: Color(0xFF5C8EAD), fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(
              'Purpose: ${application.purpose}',
              style: const TextStyle(color: Color(0xFF5C8EAD), fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(
              'Consistency: ${consistency == null ? '--' : '${consistency.round()}%'} | Confirmed Paid: ${totalPaid == null ? '--' : '${_formatCurrency(totalPaid)} TZS'}',
              style: const TextStyle(color: Color(0xFF5C8EAD), fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(
              'Sent: ${_formatDateTime(application.createdAt)} | Decision: ${_formatDateTime(application.decisionAt)} | Loan Given Out: ${_formatDateTime(application.disbursedAt)}',
              style: const TextStyle(color: Color(0xFF5C8EAD), fontSize: 13),
            ),
            if (application.approvedByOfficerName.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Approved By: ${application.approvedByOfficerName} | Approved On: ${_formatDateTime(application.confirmedAt)}',
                style: const TextStyle(
                  color: Color(0xFF2F9E6D),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (application.rejectedByOfficerName.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Rejected By: ${application.rejectedByOfficerName} | Rejected On: ${_formatDateTime(application.decisionAt)}',
                style: const TextStyle(
                  color: Color(0xFFD64541),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (application.rejectionReason.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Reason: ${application.rejectionReason}',
                style: const TextStyle(
                  color: Color(0xFFD64541),
                  fontSize: 13,
                ),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              'Loan Repaid: ${_formatCurrency(application.totalLoanRepaid)} TZS | Balance Left: ${_formatCurrency(application.remainingLoanBalance)} TZS',
              style: const TextStyle(color: Color(0xFF5C8EAD), fontSize: 13),
            ),
            if (application.status == 'disbursed' ||
                application.status == 'closed') ...[
              const SizedBox(height: 4),
              Text(
                'Approved Amount: ${_formatCurrency(application.approvedAmount)} TZS | Duration: ${application.loanDuration.isEmpty ? '--' : application.loanDuration} | Interest: ${_formatCurrency(application.interestAmount)} TZS | Total Payable: ${_formatCurrency(application.totalPayableAmount)} TZS',
                style: const TextStyle(color: Color(0xFF5C8EAD), fontSize: 13),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: onOpenChat,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF4DA8DA),
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: const Text('Open Communication'),
                ),
                if (onSubmitPayment != null) ...[
                  FilledButton.icon(
                    onPressed:
                        isBusy ? null : () async => onSubmitPayment!.call(),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF2F9E6D),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.payments_outlined),
                    label: Text(isBusy ? 'Paying...' : 'Pay Loan'),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            _LoanRepaymentHistory(applicationId: application.id),
          ],
        ),
      ),
    );
  }
}

class _LoanChatDialog extends StatefulWidget {
  const _LoanChatDialog({
    required this.applicationId,
    required this.senderUid,
    required this.senderName,
    required this.senderRole,
    required this.title,
  });

  final String applicationId;
  final String senderUid;
  final String senderName;
  final String senderRole;
  final String title;

  @override
  State<_LoanChatDialog> createState() => _LoanChatDialogState();
}

class _LoanChatDialogState extends State<_LoanChatDialog> {
  final LoanService _loanService = LoanService();
  final TextEditingController _messageController = TextEditingController();
  bool _isSending = false;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) {
      return;
    }
    setState(() {
      _isSending = true;
    });
    try {
      await _loanService.sendMessage(
        applicationId: widget.applicationId,
        senderUid: widget.senderUid,
        senderName: widget.senderName,
        senderRole: widget.senderRole,
        text: text,
      );
      setState(() {
        _messageController.clear();
      });
      FocusScope.of(context).unfocus();
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 280,
              child: StreamBuilder<List<LoanChatMessageRecord>>(
                stream: _loanService.messageStream(widget.applicationId),
                builder: (context, snapshot) {
                  final messages =
                      snapshot.data ?? const <LoanChatMessageRecord>[];
                  if (messages.isEmpty) {
                    return const Center(
                      child: Text(
                        'No messages yet.',
                        style: TextStyle(
                          color: Color(0xFF5C8EAD),
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    itemCount: messages.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final message = messages[index];
                      final isMine = message.senderUid == widget.senderUid;
                      return Align(
                        alignment: isMine
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 340),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isMine
                                ? const Color(0xFF4DA8DA)
                                : const Color(0xFFF1F8FD),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                message.senderName,
                                style: TextStyle(
                                  color: isMine
                                      ? Colors.white
                                      : const Color(0xFF24516A),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                message.text,
                                style: TextStyle(
                                  color: isMine
                                      ? Colors.white
                                      : const Color(0xFF24516A),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _messageController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Message',
                prefixIcon: Icon(Icons.chat_outlined),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
        FilledButton(
          onPressed: _isSending ? null : () async => _send(),
          child: Text(_isSending ? 'Sending...' : 'Send'),
        ),
      ],
    );
  }
}

class _LoanRepaymentHistory extends StatelessWidget {
  const _LoanRepaymentHistory({
    required this.applicationId,
  });

  final String applicationId;

  @override
  Widget build(BuildContext context) {
    final loanService = LoanService();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD7ECFA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Loan Payment History',
            style: TextStyle(
              color: Color(0xFF24516A),
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          StreamBuilder<List<LoanRepaymentRecord>>(
            stream: loanService.repaymentStream(applicationId),
            builder: (context, snapshot) {
              final repayments =
                  snapshot.data ?? const <LoanRepaymentRecord>[];
              if (repayments.isEmpty) {
                return const Text(
                  'No loan payments have been recorded for this loan yet.',
                  style: TextStyle(
                    color: Color(0xFF5C8EAD),
                    fontSize: 13,
                  ),
                );
              }
              return Column(
                children: repayments.map((repayment) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_outline,
                          color: Color(0xFF2F9E6D),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            repayment.status == 'confirmed'
                                ? '${_formatCurrency(repayment.amountPaid)} TZS paid on ${_formatDateTime(repayment.createdAt)} | Approved by ${repayment.approvedByOfficerName.isEmpty ? '--' : repayment.approvedByOfficerName} on ${_formatDateTime(repayment.approvedAt)}'
                                : '${_formatCurrency(repayment.amountPaid)} TZS submitted on ${_formatDateTime(repayment.createdAt)} | Waiting for loan officer approval',
                            style: const TextStyle(
                              color: Color(0xFF5C8EAD),
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LoanShell extends StatelessWidget {
  const _LoanShell({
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

FormFieldValidator<String> _required(String message) {
  return (value) {
    if ((value?.trim().isEmpty ?? true)) {
      return message;
    }
    return null;
  };
}

Color _statusAccent(String status) {
  switch (status) {
    case 'submitted':
      return const Color(0xFF4DA8DA);
    case 'under_review':
      return const Color(0xFFF39C12);
    case 'approved':
      return const Color(0xFF2F9E6D);
    case 'rejected':
      return const Color(0xFFD64541);
    case 'disbursed':
      return const Color(0xFF24516A);
    case 'closed':
      return const Color(0xFF2F9E6D);
    default:
      return const Color(0xFFF4B942);
  }
}

String _statusLabel(String status) {
  switch (status) {
    case 'submitted':
      return 'SUBMITTED';
    case 'under_review':
      return 'UNDER REVIEW';
    case 'approved':
      return 'APPROVED';
    case 'rejected':
      return 'REJECTED';
    case 'disbursed':
      return 'LOAN GIVEN OUT';
    case 'closed':
      return 'CLOSED';
    default:
      return 'SUBMITTED';
  }
}

double? _readAmountFromMap(Map<String, dynamic> data, List<String> keys) {
  for (final key in keys) {
    final value = data[key];
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      final cleaned = value.replaceAll(RegExp(r'[^0-9.-]'), '');
      if (cleaned.isEmpty || cleaned == '-' || cleaned == '.') {
        continue;
      }
      final parsed = double.tryParse(cleaned);
      if (parsed != null) {
        return parsed;
      }
    }
  }
  return null;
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
