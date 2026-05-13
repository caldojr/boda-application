import 'package:boda/services/loan_service.dart';
import 'package:flutter/material.dart';

class LoanOfficersScreen extends StatefulWidget {
  const LoanOfficersScreen({super.key});

  @override
  State<LoanOfficersScreen> createState() => _LoanOfficersScreenState();
}

class _LoanOfficersScreenState extends State<LoanOfficersScreen> {
  final LoanService _loanService = LoanService();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _jobTitleController = TextEditingController();

  bool _showForm = false;
  bool _isSaving = false;
  String? _busyOfficerId;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _jobTitleController.dispose();
    super.dispose();
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _nameController.clear();
    _emailController.clear();
    _passwordController.clear();
    _phoneController.clear();
    _jobTitleController.clear();
  }

  Future<void> _saveOfficer(LoanAccessContext access) async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });
    try {
      await _loanService.createLoanOfficer(
        context: access,
        fullName: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
        phone: _phoneController.text,
        jobTitle: _jobTitleController.text,
      );
      _resetForm();
      if (!mounted) {
        return;
      }
      setState(() {
        _showForm = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Loan officer account created successfully.'),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not create loan officer: $error'),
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

  Future<void> _toggleOfficerStatus(
    LoanOfficerRecord officer,
    String nextStatus,
  ) async {
    setState(() {
      _busyOfficerId = officer.uid;
    });
    try {
      await _loanService.setOfficerStatus(
        officerUid: officer.uid,
        status: nextStatus,
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not update officer status: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _busyOfficerId = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEAF6FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFEAF6FF),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Loan Officers',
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
                  title: 'Loan officers unavailable',
                  message: '${contextSnapshot.error}',
                  icon: Icons.lock_outline,
                ),
              );
            }
            if (!contextSnapshot.hasData) {
              return const _LoanShell(
                child: _StateCard(
                  title: 'Loading officers',
                  message: 'Preparing staff records for the loan team.',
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

                    return _LoanShell(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _SectionCard(
                            title: 'Officer Management',
                            subtitle:
                                'Add new loan officers into the system and keep track of the existing officers assigned to this provider.',
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (access.canManageOfficers)
                                  FilledButton.icon(
                                    onPressed: () {
                                      setState(() {
                                        _showForm = !_showForm;
                                      });
                                    },
                                    style: FilledButton.styleFrom(
                                      backgroundColor:
                                          const Color(0xFF4DA8DA),
                                      foregroundColor: Colors.white,
                                    ),
                                    icon: Icon(
                                      _showForm ? Icons.close : Icons.add,
                                    ),
                                    label: Text(
                                      _showForm
                                          ? 'Close Form'
                                          : 'Add Loan Officer',
                                    ),
                                  ),
                                if (!access.canManageOfficers)
                                  const Text(
                                    'Loan officers can view staff records here, but only the main loan provider account can add new officers.',
                                    style: TextStyle(
                                      color: Color(0xFF5C8EAD),
                                      fontSize: 14,
                                    ),
                                  ),
                                if (_showForm && access.canManageOfficers) ...[
                                  const SizedBox(height: 20),
                                  Form(
                                    key: _formKey,
                                    child: Wrap(
                                      spacing: 14,
                                      runSpacing: 14,
                                      children: [
                                        _FormField(
                                          width: 260,
                                          controller: _nameController,
                                          label: 'Full Name',
                                          validator:
                                              _required('Enter full name.'),
                                        ),
                                        _FormField(
                                          width: 260,
                                          controller: _emailController,
                                          label: 'Email',
                                          keyboardType:
                                              TextInputType.emailAddress,
                                          validator:
                                              _required('Enter email address.'),
                                        ),
                                        _FormField(
                                          width: 220,
                                          controller: _passwordController,
                                          label: 'Password',
                                          validator:
                                              _required('Enter password.'),
                                        ),
                                        _FormField(
                                          width: 220,
                                          controller: _phoneController,
                                          label: 'Phone',
                                          validator: _required('Enter phone.'),
                                        ),
                                        _FormField(
                                          width: 260,
                                          controller: _jobTitleController,
                                          label: 'Job Title',
                                          hint: 'Loan Officer / Senior Officer',
                                          validator:
                                              _required('Enter job title.'),
                                        ),
                                        FilledButton(
                                          onPressed: _isSaving
                                              ? null
                                              : () async =>
                                                  _saveOfficer(access),
                                          style: FilledButton.styleFrom(
                                            backgroundColor:
                                                const Color(0xFF2F9E6D),
                                            foregroundColor: Colors.white,
                                          ),
                                          child: Text(
                                            _isSaving
                                                ? 'Saving...'
                                                : 'Create Officer Account',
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
                            title: 'Existing Loan Officers',
                            subtitle:
                                'Every officer in this provider account appears here together with current status and assigned application load.',
                            child: officers.isEmpty
                                ? const Text(
                                    'No loan officers have been added yet.',
                                    style: TextStyle(
                                      color: Color(0xFF5C8EAD),
                                      fontSize: 14,
                                    ),
                                  )
                                : ListView.separated(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    itemCount: officers.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(height: 12),
                                    itemBuilder: (context, index) {
                                      final officer = officers[index];
                                      final assignedCount = applications
                                          .where((application) =>
                                              application.assignedOfficerId ==
                                              officer.uid)
                                          .length;
                                      final isBusy =
                                          _busyOfficerId == officer.uid;
                                      return _OfficerTile(
                                        officer: officer,
                                        assignedCount: assignedCount,
                                        isBusy: isBusy,
                                        canManageOfficers:
                                            access.canManageOfficers,
                                        onToggleStatus: access.canManageOfficers
                                            ? () async =>
                                                _toggleOfficerStatus(
                                                  officer,
                                                  officer.accountStatus ==
                                                          'active'
                                                      ? 'inactive'
                                                      : 'active',
                                                )
                                            : null,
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

class _OfficerTile extends StatelessWidget {
  const _OfficerTile({
    required this.officer,
    required this.assignedCount,
    required this.isBusy,
    required this.canManageOfficers,
    required this.onToggleStatus,
  });

  final LoanOfficerRecord officer;
  final int assignedCount;
  final bool isBusy;
  final bool canManageOfficers;
  final Future<void> Function()? onToggleStatus;

  @override
  Widget build(BuildContext context) {
    final accent = officer.accountStatus == 'active'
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
                  officer.displayName,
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
                    officer.accountStatus.toUpperCase(),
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
              'Email: ${officer.email} | Phone: ${officer.phone}',
              style: const TextStyle(
                color: Color(0xFF5C8EAD),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Role: ${officer.jobTitle} | Assigned Applications: $assignedCount | Created: ${_formatDateTime(officer.createdAt)}',
              style: const TextStyle(
                color: Color(0xFF5C8EAD),
                fontSize: 13,
              ),
            ),
            if (canManageOfficers) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed:
                    isBusy || onToggleStatus == null ? null : () async => onToggleStatus!(),
                icon: Icon(
                  officer.accountStatus == 'active'
                      ? Icons.pause_circle_outline
                      : Icons.play_circle_outline,
                ),
                label: Text(
                  isBusy
                      ? 'Working...'
                      : officer.accountStatus == 'active'
                          ? 'Deactivate'
                          : 'Activate',
                ),
              ),
            ],
          ],
        ),
      ),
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
    this.validator,
  });

  final double width;
  final TextEditingController controller;
  final String label;
  final String? hint;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
        ),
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
