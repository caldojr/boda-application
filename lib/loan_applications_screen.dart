import 'package:boda/services/loan_service.dart';
import 'package:flutter/material.dart';

class LoanApplicationsScreen extends StatefulWidget {
  const LoanApplicationsScreen({super.key});

  @override
  State<LoanApplicationsScreen> createState() => _LoanApplicationsScreenState();
}

class _LoanApplicationsScreenState extends State<LoanApplicationsScreen> {
  final LoanService _loanService = LoanService();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _riderUidController = TextEditingController();
  final TextEditingController _riderNameController = TextEditingController();
  final TextEditingController _riderPhoneController = TextEditingController();
  final TextEditingController _ownerBusinessController = TextEditingController();
  final TextEditingController _requestedAmountController =
      TextEditingController();
  final TextEditingController _purposeController = TextEditingController();

  bool _showAddForm = false;
  bool _isSaving = false;
  String _selectedStatus = 'all';
  String? _selectedOfficerId;
  String? _selectedOfficerName;
  String? _busyApplicationId;

  @override
  void dispose() {
    _searchController.dispose();
    _riderUidController.dispose();
    _riderNameController.dispose();
    _riderPhoneController.dispose();
    _ownerBusinessController.dispose();
    _requestedAmountController.dispose();
    _purposeController.dispose();
    super.dispose();
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _riderUidController.clear();
    _riderNameController.clear();
    _riderPhoneController.clear();
    _ownerBusinessController.clear();
    _requestedAmountController.clear();
    _purposeController.clear();
    _selectedOfficerId = null;
    _selectedOfficerName = null;
  }

  Future<void> _createApplication(
    LoanAccessContext access,
    List<LoanOfficerRecord> officers,
  ) async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      LoanOfficerRecord? selectedOfficer;
      for (final officer in officers) {
        if (officer.uid == _selectedOfficerId) {
          selectedOfficer = officer;
          break;
        }
      }

      await _loanService.createLoanApplication(
        context: access,
        riderUid: _riderUidController.text,
        riderName: _riderNameController.text,
        riderPhone: _riderPhoneController.text,
        ownerBusinessName: _ownerBusinessController.text,
        requestedAmount: _requestedAmountController.text,
        purpose: _purposeController.text,
        assignedOfficerId: _selectedOfficerId,
        assignedOfficerName:
            selectedOfficer?.displayName ?? _selectedOfficerName ?? '',
      );

      _resetForm();
      if (!mounted) {
        return;
      }
      setState(() {
        _showAddForm = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Loan application recorded successfully.'),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save application: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _updateStatus(
    LoanAccessContext access,
    LoanApplicationRecord application,
    String successStatusLabel,
    Future<void> Function() action,
  ) async {
    setState(() {
      _busyApplicationId = application.id;
    });
    try {
      await action();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${application.riderName} moved to $successStatusLabel.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      if ('$error'.contains('Rejection cancelled.') ||
          '$error'.contains('Disbursement cancelled.')) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not update application: $error'),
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

  Future<String?> _promptForRejectionReason(
    LoanApplicationRecord application,
  ) async {
    final controller = TextEditingController();
    try {
      return await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Reject ${application.riderName}'),
          content: SizedBox(
            width: 420,
            child: TextField(
              controller: controller,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Rejection Reason',
                hintText: 'Write the reason for rejection',
                prefixIcon: Icon(Icons.notes_outlined),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final reason = controller.text.trim();
                if (reason.isEmpty) {
                  return;
                }
                Navigator.of(context).pop(reason);
              },
              child: const Text('Reject'),
            ),
          ],
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  Future<_DisbursementTerms?> _promptForDisbursementTerms(
    LoanApplicationRecord application,
  ) async {
    final assessment = _assessmentForApplication(application);
    final durationController =
        TextEditingController(text: application.loanDuration);
    final amountController = TextEditingController(
      text: (application.approvedAmount > 0
              ? application.approvedAmount
              : assessment.recommendedAmount > 0
                  ? assessment.recommendedAmount
                  : application.requestedAmount)
          .toStringAsFixed(0),
    );
    final interestController = TextEditingController(
      text: application.interestAmount > 0
          ? application.interestAmount.toStringAsFixed(0)
          : '',
    );
    try {
      return await showDialog<_DisbursementTerms>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Disburse ${application.riderName}'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'AI suggested ${_formatCurrency(assessment.recommendedAmount)} TZS for this rider based on repayment, consistency, and finance data.',
                  style: const TextStyle(
                    color: Color(0xFF5C8EAD),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Approved Amount',
                    hintText: 'Example: 180000',
                    prefixIcon:
                        Icon(Icons.account_balance_wallet_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: durationController,
                  decoration: const InputDecoration(
                    labelText: 'Loan Duration',
                    hintText: 'Example: 3 months',
                    prefixIcon: Icon(Icons.schedule_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: interestController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Interest Amount',
                    hintText: 'Example: 15000',
                    prefixIcon: Icon(Icons.percent_outlined),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final duration = durationController.text.trim();
                final approvedAmount = double.tryParse(
                      amountController.text.trim().replaceAll(',', ''),
                    ) ??
                    0;
                final interest = double.tryParse(
                      interestController.text.trim().replaceAll(',', ''),
                    ) ??
                    0;
                if (duration.isEmpty || approvedAmount <= 0) {
                  return;
                }
                Navigator.of(context).pop(
                  _DisbursementTerms(
                    approvedAmount: approvedAmount,
                    duration: duration,
                    interestAmount: interest,
                  ),
                );
              },
              child: const Text('Save Terms'),
            ),
          ],
        ),
      );
    } finally {
      durationController.dispose();
      amountController.dispose();
      interestController.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final search = _searchController.text.trim().toLowerCase();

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
        child: FutureBuilder<LoanAccessContext>(
          future: _loanService.loadCurrentContext(),
          builder: (context, contextSnapshot) {
            if (contextSnapshot.hasError) {
              return _LoanShell(
                child: _StateCard(
                  title: 'Applications unavailable',
                  message: '${contextSnapshot.error}',
                  icon: Icons.lock_outline,
                ),
              );
            }
            if (!contextSnapshot.hasData) {
              return const _LoanShell(
                child: _StateCard(
                  title: 'Loading applications',
                  message: 'Preparing loan application data from Firebase.',
                  icon: Icons.hourglass_top_rounded,
                ),
              );
            }

            final access = contextSnapshot.data!;
            return StreamBuilder<List<LoanOfficerRecord>>(
              stream: _loanService.officerStream(access.providerId),
              builder: (context, officerSnapshot) {
                final officers =
                    officerSnapshot.data ?? const <LoanOfficerRecord>[];
                return StreamBuilder<List<LoanApplicationRecord>>(
                  stream: _loanService.applicationStream(access.providerId),
                  builder: (context, applicationSnapshot) {
                    final applications = applicationSnapshot.data ??
                        const <LoanApplicationRecord>[];
                    final filtered = applications.where((item) {
                      if (_selectedStatus != 'all' &&
                          item.status != _selectedStatus) {
                        return false;
                      }
                      if (search.isEmpty) {
                        return true;
                      }
                      final haystack =
                          '${item.riderName} ${item.riderPhone} ${item.ownerBusinessName} ${item.assignedOfficerName}'
                              .toLowerCase();
                      return haystack.contains(search);
                    }).toList();
                    final newApplications = filtered
                        .where((item) =>
                            item.status == 'submitted' ||
                            item.status == 'under_review')
                        .toList();
                    final applicationIds =
                        applications.map((item) => item.id).toList(growable: false);
                    final processedApplications = filtered
                        .where((item) =>
                            item.status == 'approved' ||
                            item.status == 'rejected' ||
                            item.status == 'disbursed' ||
                            item.status == 'closed')
                        .toList();

                    return _LoanShell(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _SectionCard(
                            title: 'Application Workflow',
                            subtitle:
                                'Record rider requests, review them, and track each officer decision in one place.',
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 12,
                                  runSpacing: 12,
                                  children: [
                                    FilledButton.icon(
                                      onPressed: () {
                                        setState(() {
                                          _showAddForm = !_showAddForm;
                                        });
                                      },
                                      style: FilledButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFF4DA8DA),
                                        foregroundColor: Colors.white,
                                      ),
                                      icon: Icon(
                                        _showAddForm
                                            ? Icons.close
                                            : Icons.add_circle_outline,
                                      ),
                                      label: Text(
                                        _showAddForm
                                            ? 'Close Form'
                                            : 'Record New Application',
                                      ),
                                    ),
                                    SizedBox(
                                      width: 280,
                                      child: TextField(
                                        controller: _searchController,
                                        decoration: const InputDecoration(
                                          labelText: 'Search Applications',
                                          prefixIcon: Icon(Icons.search),
                                        ),
                                        onChanged: (_) => setState(() {}),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 220,
                                      child: DropdownButtonFormField<String>(
                                        value: _selectedStatus,
                                        decoration: const InputDecoration(
                                          labelText: 'Status',
                                          prefixIcon:
                                              Icon(Icons.filter_alt_outlined),
                                        ),
                                        items: const [
                                          DropdownMenuItem(
                                            value: 'all',
                                            child: Text('All'),
                                          ),
                                          DropdownMenuItem(
                                            value: 'submitted',
                                            child: Text('Submitted'),
                                          ),
                                          DropdownMenuItem(
                                            value: 'under_review',
                                            child: Text('Under Review'),
                                          ),
                                          DropdownMenuItem(
                                            value: 'approved',
                                            child: Text('Approved'),
                                          ),
                                          DropdownMenuItem(
                                            value: 'rejected',
                                            child: Text('Rejected'),
                                          ),
                                          DropdownMenuItem(
                                            value: 'disbursed',
                                            child: Text('Loan Given Out'),
                                          ),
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
                                if (_showAddForm) ...[
                                  const SizedBox(height: 20),
                                  Form(
                                    key: _formKey,
                                    child: Wrap(
                                      spacing: 14,
                                      runSpacing: 14,
                                      children: [
                                        _FormField(
                                          width: 240,
                                          controller: _riderUidController,
                                          label: 'Rider UID',
                                          hint: 'Optional rider id',
                                        ),
                                        _FormField(
                                          width: 240,
                                          controller: _riderNameController,
                                          label: 'Rider Name',
                                          validator:
                                              _required('Enter rider name.'),
                                        ),
                                        _FormField(
                                          width: 220,
                                          controller: _riderPhoneController,
                                          label: 'Rider Phone',
                                          validator:
                                              _required('Enter rider phone.'),
                                        ),
                                        _FormField(
                                          width: 260,
                                          controller: _ownerBusinessController,
                                          label: 'Owner / Business',
                                          validator: _required(
                                            'Enter owner or business name.',
                                          ),
                                        ),
                                        _FormField(
                                          width: 220,
                                          controller:
                                              _requestedAmountController,
                                          label: 'Requested Amount',
                                          keyboardType: TextInputType.number,
                                          validator: _required(
                                            'Enter requested amount.',
                                          ),
                                        ),
                                        SizedBox(
                                          width: 260,
                                          child:
                                              DropdownButtonFormField<String>(
                                            value: _selectedOfficerId,
                                            decoration: const InputDecoration(
                                              labelText: 'Assigned Officer',
                                              prefixIcon:
                                                  Icon(Icons.badge_outlined),
                                            ),
                                            items: [
                                              const DropdownMenuItem<String>(
                                                value: '',
                                                child: Text('Unassigned'),
                                              ),
                                              ...officers.map(
                                                (officer) =>
                                                    DropdownMenuItem<String>(
                                                  value: officer.uid,
                                                  child:
                                                      Text(officer.displayName),
                                                ),
                                              ),
                                            ],
                                            onChanged: (value) {
                                              setState(() {
                                                _selectedOfficerId =
                                                    value == '' ? null : value;
                                                _selectedOfficerName = null;
                                                for (final officer in officers) {
                                                  if (officer.uid == value) {
                                                    _selectedOfficerName =
                                                        officer.displayName;
                                                    break;
                                                  }
                                                }
                                              });
                                            },
                                          ),
                                        ),
                                        _FormField(
                                          width: 760,
                                          controller: _purposeController,
                                          label: 'Purpose / Notes',
                                          maxLines: 3,
                                        ),
                                        FilledButton(
                                          onPressed: _isSaving
                                              ? null
                                              : () async =>
                                                  _createApplication(
                                                    access,
                                                    officers,
                                                  ),
                                          style: FilledButton.styleFrom(
                                            backgroundColor:
                                                const Color(0xFF2F9E6D),
                                            foregroundColor: Colors.white,
                                          ),
                                          child: Text(
                                            _isSaving
                                                ? 'Saving...'
                                                : 'Save Application',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          _SectionCard(
                            title: 'New Applications',
                            subtitle:
                                'New and reviewing applications stay here for daily action.',
                            child: newApplications.isEmpty
                                ? const Text(
                                    'No new loan applications match the current filters.',
                                    style: TextStyle(
                                      color: Color(0xFF5C8EAD),
                                      fontSize: 14,
                                    ),
                                  )
                                : ListView.separated(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    itemCount: newApplications.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(height: 12),
                                    itemBuilder: (context, index) {
                                      final application = newApplications[index];
                                      final isBusy =
                                          _busyApplicationId == application.id;
                                      return _ApplicationTile(
                                        application: application,
                                        isBusy: isBusy,
                                        onStartReview: application.status ==
                                                'submitted'
                                            ? () async => _updateStatus(
                                                  access,
                                                  application,
                                                  'UNDER REVIEW',
                                                  () => _loanService
                                                      .setApplicationStatus(
                                                    context: access,
                                                    application: application,
                                                    status: 'under_review',
                                                  ),
                                                )
                                            : null,
                                        onApprove: application.status ==
                                                    'submitted' ||
                                                application.status ==
                                                    'under_review'
                                            ? () async => _updateStatus(
                                                  access,
                                                  application,
                                                  'APPROVED',
                                                  () => _loanService
                                                      .setApplicationStatus(
                                                    context: access,
                                                    application: application,
                                                    status: 'approved',
                                                  ),
                                                )
                                            : null,
                                        onReject: application.status ==
                                                        'submitted' ||
                                                application.status ==
                                                    'under_review' ||
                                                application.status == 'approved'
                                            ? () async => _updateStatus(
                                                  access,
                                                  application,
                                                  'REJECTED',
                                                  () async {
                                                    final reason =
                                                        await _promptForRejectionReason(
                                                      application,
                                                    );
                                                    if (reason == null ||
                                                        reason.trim().isEmpty) {
                                                      throw Exception(
                                                        'Rejection cancelled.',
                                                      );
                                                    }
                                                    await _loanService
                                                        .setApplicationStatus(
                                                      context: access,
                                                      application: application,
                                                      status: 'rejected',
                                                      rejectionReason: reason,
                                                    );
                                                  },
                                                )
                                            : null,
                                        onDisburse: application.status ==
                                                'approved'
                                            ? () async => _updateStatus(
                                                  access,
                                                  application,
                                                  'LOAN GIVEN OUT',
                                                  () async {
                                                    final terms =
                                                        await _promptForDisbursementTerms(
                                                      application,
                                                    );
                                                    if (terms == null) {
                                                      throw Exception(
                                                        'Disbursement cancelled.',
                                                      );
                                                    }
                                                    await _loanService
                                                        .setApplicationStatus(
                                                      context: access,
                                                      application: application,
                                                      status: 'disbursed',
                                                      loanDuration:
                                                          terms.duration,
                                                      interestAmount:
                                                          terms.interestAmount,
                                                    );
                                                  },
                                                )
                                            : null,
                                        access: access,
                                      );
                                    },
                                  ),
                          ),
                          const SizedBox(height: 20),
                          _SectionCard(
                            title: 'Processed Loan Files',
                            subtitle:
                                'Approved, rejected, disbursed, and closed loans are stored here in a file-style view.',
                            child: processedApplications.isEmpty
                                ? const Text(
                                    'No processed loan files match the current filters.',
                                    style: TextStyle(
                                      color: Color(0xFF5C8EAD),
                                      fontSize: 14,
                                    ),
                                  )
                                : Column(
                                    children: processedApplications
                                        .map(
                                          (application) => Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: 12,
                                            ),
                                            child: _LoanFileTile(
                                              application: application,
                                              child: _ApplicationTile(
                                                application: application,
                                                isBusy:
                                                    _busyApplicationId ==
                                                        application.id,
                                                onStartReview: null,
                                                onApprove: null,
                                                onReject: application.status ==
                                                        'approved'
                                                    ? () async => _updateStatus(
                                                          access,
                                                          application,
                                                          'REJECTED',
                                                          () async {
                                                            final reason =
                                                                await _promptForRejectionReason(
                                                              application,
                                                            );
                                                            if (reason == null ||
                                                                reason.trim().isEmpty) {
                                                              throw Exception(
                                                                'Rejection cancelled.',
                                                              );
                                                            }
                                                            await _loanService
                                                                .setApplicationStatus(
                                                              context: access,
                                                              application:
                                                                  application,
                                                              status: 'rejected',
                                                              rejectionReason:
                                                                  reason,
                                                            );
                                                          },
                                                        )
                                                    : null,
                                                onDisburse: application.status ==
                                                        'approved'
                                                    ? () async => _updateStatus(
                                                          access,
                                                          application,
                                                          'LOAN GIVEN OUT',
                                                          () async {
                                                            final terms =
                                                                await _promptForDisbursementTerms(
                                                              application,
                                                            );
                                                            if (terms == null) {
                                                              throw Exception(
                                                                'Disbursement cancelled.',
                                                              );
                                                            }
                                                            await _loanService
                                                                .setApplicationStatus(
                                                              context: access,
                                                              application:
                                                                  application,
                                                              status:
                                                                  'disbursed',
                                                              approvedAmount:
                                                                  terms.approvedAmount,
                                                              loanDuration:
                                                                  terms.duration,
                                                              interestAmount: terms
                                                                  .interestAmount,
                                                            );
                                                          },
                                                        )
                                                    : null,
                                                access: access,
                                              ),
                                            ),
                                          ),
                                        )
                                        .toList(),
                                  ),
                          ),
                          const SizedBox(height: 20),
                          _SectionCard(
                            title: 'Loan Payment Approval Queue',
                            subtitle:
                                'All rider loan payments waiting for approval are grouped here before they move into approved payment history.',
                            child: _ProviderPendingRepaymentQueue(
                              access: access,
                              applications: applications,
                            ),
                          ),
                          const SizedBox(height: 20),
                          _SectionCard(
                            title: 'Loan Payment History',
                            subtitle:
                                'Approved loan repayments from disbursed loans are collected here in one place after officer confirmation.',
                            child: StreamBuilder<List<LoanRepaymentRecord>>(
                              stream: _loanService.providerRepaymentStream(
                                applicationIds: applicationIds,
                                providerId: access.providerId,
                                confirmedOnly: true,
                              ),
                              builder: (context, repaymentSnapshot) {
                                final repayments = repaymentSnapshot.data ??
                                    const <LoanRepaymentRecord>[];
                                if (repayments.isEmpty) {
                                  return const Text(
                                    'No approved loan repayments have been recorded yet.',
                                    style: TextStyle(
                                      color: Color(0xFF5C8EAD),
                                      fontSize: 14,
                                    ),
                                  );
                                }
                                return Column(
                                  children: repayments
                                      .map(
                                        (repayment) => Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 10,
                                          ),
                                          child: _ProviderRepaymentTile(
                                            repayment: repayment,
                                          ),
                                        ),
                                      )
                                      .toList(),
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

class _ApplicationTile extends StatelessWidget {
  const _ApplicationTile({
    required this.application,
    required this.isBusy,
    required this.access,
    required this.onStartReview,
    required this.onApprove,
    required this.onReject,
    required this.onDisburse,
  });

  final LoanApplicationRecord application;
  final bool isBusy;
  final LoanAccessContext access;
  final Future<void> Function()? onStartReview;
  final Future<void> Function()? onApprove;
  final Future<void> Function()? onReject;
  final Future<void> Function()? onDisburse;

  @override
  Widget build(BuildContext context) {
    final accent = _statusAccent(application.status);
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
                  application.riderName,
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
              'Phone: ${application.riderPhone} | Owner: ${application.ownerBusinessName}',
              style: const TextStyle(
                color: Color(0xFF5C8EAD),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Requested: ${_formatCurrency(application.requestedAmount)} TZS | Officer: ${application.assignedOfficerName}',
              style: const TextStyle(
                color: Color(0xFF5C8EAD),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Consistency: ${_readAmountFromMap(application.riderSnapshot, const ['consistencyScore', 'lifetimeConsistencyScore'])?.round() ?? '--'} | Total Paid: ${_readAmountFromMap(application.paymentSummary, const ['totalConfirmedPaid']) == null ? '--' : '${_formatCurrency(_readAmountFromMap(application.paymentSummary, const ['totalConfirmedPaid'])!)} TZS'}',
              style: const TextStyle(
                color: Color(0xFF5C8EAD),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 12),
            _AiAssessmentPanel(application: application),
            const SizedBox(height: 12),
            if (application.purpose.isNotEmpty) ...[
              Text(
                'Purpose: ${application.purpose}',
                style: const TextStyle(
                  color: Color(0xFF5C8EAD),
                  fontSize: 13,
                ),
              ),
            ],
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
                'Rejection Reason: ${application.rejectionReason}',
                style: const TextStyle(
                  color: Color(0xFFD64541),
                  fontSize: 13,
                ),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              'Applied: ${_formatDateTime(application.createdAt)} | Decision: ${_formatDateTime(application.decisionAt)} | Given Out: ${_formatDateTime(application.disbursedAt)}',
              style: const TextStyle(
                color: Color(0xFF5C8EAD),
                fontSize: 13,
              ),
            ),
            if (application.status == 'disbursed' ||
                application.status == 'closed') ...[
              const SizedBox(height: 4),
              Text(
                'Approved Amount: ${_formatCurrency(application.approvedAmount)} TZS | Duration: ${application.loanDuration.isEmpty ? '--' : application.loanDuration} | Interest: ${_formatCurrency(application.interestAmount)} TZS | Total Payable: ${_formatCurrency(application.totalPayableAmount)} TZS',
                style: const TextStyle(
                  color: Color(0xFF5C8EAD),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Repaid: ${_formatCurrency(application.totalLoanRepaid)} TZS | Remaining: ${_formatCurrency(application.remainingLoanBalance)} TZS',
                style: const TextStyle(
                  color: Color(0xFF24516A),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                if (onStartReview != null)
                  OutlinedButton.icon(
                    onPressed: isBusy ? null : () async => onStartReview!(),
                    icon: const Icon(Icons.fact_check_outlined),
                    label: Text(isBusy ? 'Working...' : 'Start Review'),
                  ),
                if (onApprove != null)
                  FilledButton.icon(
                    onPressed: isBusy ? null : () async => onApprove!(),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF2F9E6D),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.verified_outlined),
                    label: Text(isBusy ? 'Working...' : 'Approve'),
                  ),
                if (onReject != null)
                  OutlinedButton.icon(
                    onPressed: isBusy ? null : () async => onReject!(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFD64541),
                    ),
                    icon: const Icon(Icons.cancel_outlined),
                    label: Text(isBusy ? 'Working...' : 'Reject'),
                  ),
                if (onDisburse != null)
                  OutlinedButton.icon(
                    onPressed: isBusy ? null : () async => onDisburse!(),
                    icon: const Icon(Icons.account_balance_wallet_outlined),
                    label: Text(isBusy ? 'Working...' : 'Mark Loan Given Out'),
                  ),
                OutlinedButton.icon(
                  onPressed: () {
                    showDialog<void>(
                      context: context,
                      builder: (context) => _LoanChatDialog(
                        applicationId: application.id,
                        senderUid: access.viewerUid,
                        senderName: access.viewerName,
                        senderRole: access.viewerAccountType,
                        title: 'Chat With ${application.riderName}',
                      ),
                    );
                  },
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: const Text('Open Chat'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _ApplicationRepaymentPanel(
              application: application,
            ),
            const SizedBox(height: 12),
            _SnapshotPanel(application: application),
          ],
        ),
      ),
    );
  }
}

class _LoanFileTile extends StatelessWidget {
  const _LoanFileTile({
    required this.application,
    required this.child,
  });

  final LoanApplicationRecord application;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD7ECFA)),
      ),
      child: ExpansionTile(
        leading: const Icon(
          Icons.folder_open_outlined,
          color: Color(0xFF4DA8DA),
        ),
        title: Text(
          '${application.riderName} Loan File',
          style: const TextStyle(
            color: Color(0xFF24516A),
            fontWeight: FontWeight.w800,
          ),
        ),
        subtitle: Text(
          '${_statusLabel(application.status)} | ${_formatDateTime(application.createdAt)}',
          style: const TextStyle(
            color: Color(0xFF5C8EAD),
            fontSize: 12,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: child,
          ),
        ],
      ),
    );
  }
}

class _ProviderRepaymentTile extends StatelessWidget {
  const _ProviderRepaymentTile({
    required this.repayment,
  });

  final LoanRepaymentRecord repayment;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FCFF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD7ECFA)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.payments_outlined,
            color: Color(0xFF2F9E6D),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${repayment.riderName} paid ${_formatCurrency(repayment.amountPaid)} TZS on ${_formatDateTime(repayment.createdAt)} | Approved by ${repayment.approvedByOfficerName.isEmpty ? '--' : repayment.approvedByOfficerName} on ${_formatDateTime(repayment.approvedAt)}',
              style: const TextStyle(
                color: Color(0xFF24516A),
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProviderPendingRepaymentQueue extends StatefulWidget {
  const _ProviderPendingRepaymentQueue({
    required this.access,
    required this.applications,
  });

  final LoanAccessContext access;
  final List<LoanApplicationRecord> applications;

  @override
  State<_ProviderPendingRepaymentQueue> createState() =>
      _ProviderPendingRepaymentQueueState();
}

class _ProviderPendingRepaymentQueueState
    extends State<_ProviderPendingRepaymentQueue> {
  final LoanService _loanService = LoanService();
  String? _busyRepaymentId;

  Future<void> _approveRepayment(
    LoanRepaymentRecord repayment,
    LoanApplicationRecord application,
  ) async {
    setState(() {
      _busyRepaymentId = repayment.id;
    });
    try {
      await _loanService.approveLoanRepayment(
        context: widget.access,
        application: application,
        repayment: repayment,
      );
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Approved ${_formatCurrency(repayment.amountPaid)} TZS for ${repayment.riderName}.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not approve payment: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _busyRepaymentId = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final applicationIds =
        widget.applications.map((item) => item.id).toList(growable: false);
    final applicationById = <String, LoanApplicationRecord>{
      for (final application in widget.applications) application.id: application,
    };

    return StreamBuilder<List<LoanRepaymentRecord>>(
      stream: _loanService.providerRepaymentStream(
        applicationIds: applicationIds,
        providerId: widget.access.providerId,
      ),
      builder: (context, snapshot) {
        final pending = (snapshot.data ?? const <LoanRepaymentRecord>[])
            .where((item) => item.status == 'pending')
            .toList();
        if (pending.isEmpty) {
          return const Text(
            'No loan payments are currently waiting for approval.',
            style: TextStyle(
              color: Color(0xFF5C8EAD),
              fontSize: 14,
            ),
          );
        }

        return Column(
          children: pending.map((repayment) {
            final application = applicationById[repayment.applicationId];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FCFF),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFD7ECFA)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.hourglass_top_rounded,
                      color: Color(0xFFF39C12),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${repayment.riderName} submitted ${_formatCurrency(repayment.amountPaid)} TZS on ${_formatDateTime(repayment.createdAt)}${application == null ? '' : ' | Loan file: ${application.ownerBusinessName}'}',
                        style: const TextStyle(
                          color: Color(0xFF24516A),
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: application == null || _busyRepaymentId == repayment.id
                          ? null
                          : () async => _approveRepayment(repayment, application),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF2F9E6D),
                        foregroundColor: Colors.white,
                      ),
                      child: Text(
                        _busyRepaymentId == repayment.id
                            ? 'Approving...'
                            : 'Approve',
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _DisbursementTerms {
  const _DisbursementTerms({
    required this.approvedAmount,
    required this.duration,
    required this.interestAmount,
  });

  final double approvedAmount;
  final String duration;
  final double interestAmount;
}

class _ApplicationRepaymentPanel extends StatefulWidget {
  const _ApplicationRepaymentPanel({
    required this.application,
  });

  final LoanApplicationRecord application;

  @override
  State<_ApplicationRepaymentPanel> createState() =>
      _ApplicationRepaymentPanelState();
}

class _ApplicationRepaymentPanelState extends State<_ApplicationRepaymentPanel> {
  final LoanService _loanService = LoanService();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD7ECFA)),
      ),
      child: StreamBuilder<List<LoanRepaymentRecord>>(
        stream: _loanService.repaymentStream(widget.application.id),
        builder: (context, snapshot) {
          final confirmed = (snapshot.data ?? const <LoanRepaymentRecord>[])
              .where((item) => item.status == 'confirmed')
              .toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'This Application Payment History',
                style: TextStyle(
                  color: Color(0xFF24516A),
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              if (confirmed.isEmpty)
                const Text(
                  'No approved loan payments yet for this application. Pending submissions stay in the loan approval queue until a loan officer confirms them.',
                  style: TextStyle(
                    color: Color(0xFF5C8EAD),
                    fontSize: 13,
                  ),
                )
              else
                ...confirmed.map(
                  (repayment) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_outline,
                          size: 18,
                          color: Color(0xFF2F9E6D),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${repayment.riderName} paid ${_formatCurrency(repayment.amountPaid)} TZS on ${_formatDateTime(repayment.createdAt)} | Approved by ${repayment.approvedByOfficerName.isEmpty ? '--' : repayment.approvedByOfficerName} on ${_formatDateTime(repayment.approvedAt)}',
                            style: const TextStyle(
                              color: Color(0xFF5C8EAD),
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _AiAssessmentPanel extends StatelessWidget {
  const _AiAssessmentPanel({
    required this.application,
  });

  final LoanApplicationRecord application;

  @override
  Widget build(BuildContext context) {
    final assessment = _assessmentForApplication(application);
    final accent = _assessmentColor(assessment.riskColor);
    final reduction = application.requestedAmount - assessment.recommendedAmount;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withOpacity(0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_outlined, color: accent, size: 18),
              const SizedBox(width: 8),
              const Text(
                'AI Loan Prediction',
                style: TextStyle(
                  color: Color(0xFF24516A),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Decision: ${assessment.decisionLabel} | Score: ${assessment.score.round()}% | Risk: ${assessment.riskLevel.toUpperCase()}',
            style: const TextStyle(
              color: Color(0xFF24516A),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Requested: ${_formatCurrency(application.requestedAmount)} TZS | Suggested: ${_formatCurrency(assessment.recommendedAmount)} TZS${reduction > 0 ? ' | Reduce by ${_formatCurrency(reduction)} TZS' : ''}',
            style: const TextStyle(
              color: Color(0xFF5C8EAD),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            assessment.summary,
            style: const TextStyle(
              color: Color(0xFF5C8EAD),
              fontSize: 13,
              height: 1.4,
            ),
          ),
          if (assessment.reasons.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              assessment.reasons.join(' '),
              style: const TextStyle(
                color: Color(0xFF5C8EAD),
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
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
            'Loan History',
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
                  'No loan payments have been recorded yet for this application.',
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
                          Icons.payments_outlined,
                          color: Color(0xFF2F9E6D),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${repayment.riderName} paid ${_formatCurrency(repayment.amountPaid)} TZS on ${_formatDateTime(repayment.createdAt)}',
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

class _SnapshotPanel extends StatelessWidget {
  const _SnapshotPanel({
    required this.application,
  });

  final LoanApplicationRecord application;

  @override
  Widget build(BuildContext context) {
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
            'Attached Rider System Data',
            style: TextStyle(
              color: Color(0xFF24516A),
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Experience: ${application.riderSnapshot['experienceYears'] ?? '--'} years | Completed Contracts: ${application.riderSnapshot['completedContracts'] ?? '--'} | Daily Repayment: ${application.riderSnapshot['dailyRepayment'] ?? '--'}',
            style: const TextStyle(
              color: Color(0xFF5C8EAD),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Income Records: ${application.financeSummary['incomeRecordCount'] ?? 0} | Expense Records: ${application.financeSummary['expenseRecordCount'] ?? 0} | Net Recorded Income: ${_formatCurrency(_readDouble(application.financeSummary['netRecordedIncome']))} TZS',
            style: const TextStyle(
              color: Color(0xFF5C8EAD),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Payments Confirmed: ${application.paymentSummary['confirmedCount'] ?? 0} | Pending Payments: ${application.paymentSummary['pendingCount'] ?? 0} | Payment Color Mark: ${application.paymentSummary['paymentColorMark'] ?? '--'}',
            style: const TextStyle(
              color: Color(0xFF5C8EAD),
              fontSize: 13,
            ),
          ),
        ],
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
      _messageController.clear();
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
                        style: TextStyle(color: Color(0xFF5C8EAD)),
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

class _FormField extends StatelessWidget {
  const _FormField({
    required this.width,
    required this.controller,
    required this.label,
    this.hint,
    this.keyboardType,
    this.maxLines = 1,
    this.validator,
  });

  final double width;
  final TextEditingController controller;
  final String label;
  final String? hint;
  final TextInputType? keyboardType;
  final int maxLines;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
        ),
        keyboardType: keyboardType,
        maxLines: maxLines,
        validator: validator,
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

LoanAiAssessment _assessmentForApplication(LoanApplicationRecord application) {
  if (application.aiAssessment.isNotEmpty) {
    return LoanAiAssessment.fromMap(
      application.aiAssessment,
      requestedAmount: application.requestedAmount,
    );
  }
  return LoanService.evaluateLoanApplication(
    requestedAmount: application.requestedAmount,
    riderSnapshot: application.riderSnapshot,
    paymentSummary: application.paymentSummary,
    financeSummary: application.financeSummary,
  );
}

Color _assessmentColor(String color) {
  switch (color.toLowerCase()) {
    case 'green':
      return const Color(0xFF2F9E6D);
    case 'amber':
      return const Color(0xFFF39C12);
    case 'orange':
      return const Color(0xFFF4B942);
    case 'red':
      return const Color(0xFFD64541);
    default:
      return const Color(0xFF5C8EAD);
  }
}

double _readDouble(dynamic value) {
  if (value is num) {
    return value.toDouble();
  }
  if (value is String) {
    final cleaned = value.replaceAll(RegExp(r'[^0-9.-]'), '');
    return double.tryParse(cleaned) ?? 0;
  }
  return 0;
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

FormFieldValidator<String> _required(String message) {
  return (value) {
    if ((value?.trim().isEmpty ?? true)) {
      return message;
    }
    return null;
  };
}
