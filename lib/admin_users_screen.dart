import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final GlobalKey<FormState> _adminFormKey = GlobalKey<FormState>();
  final GlobalKey<FormState> _loanProviderFormKey = GlobalKey<FormState>();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _adminNameController = TextEditingController();
  final TextEditingController _adminEmailController = TextEditingController();
  final TextEditingController _adminPasswordController = TextEditingController();
  final TextEditingController _adminPhoneController = TextEditingController();
  final TextEditingController _loanCompanyNameController =
      TextEditingController();
  final TextEditingController _loanCompanyEmailController =
      TextEditingController();
  final TextEditingController _loanCompanyPasswordController =
      TextEditingController();
  final TextEditingController _loanCompanyPhoneController =
      TextEditingController();
  String _selectedType = 'all';
  String _selectedStatus = 'all';
  String _selectedAdminRole = 'support_admin';
  String? _busyUserId;
  bool _showAddAdminForm = false;
  bool _showAddLoanProviderForm = false;
  bool _isCreatingAdmin = false;
  bool _isCreatingLoanProvider = false;

  @override
  void dispose() {
    _searchController.dispose();
    _adminNameController.dispose();
    _adminEmailController.dispose();
    _adminPasswordController.dispose();
    _adminPhoneController.dispose();
    _loanCompanyNameController.dispose();
    _loanCompanyEmailController.dispose();
    _loanCompanyPasswordController.dispose();
    _loanCompanyPhoneController.dispose();
    super.dispose();
  }

  void _resetAdminForm() {
    _adminFormKey.currentState?.reset();
    _adminNameController.clear();
    _adminEmailController.clear();
    _adminPasswordController.clear();
    _adminPhoneController.clear();
    _selectedAdminRole = 'support_admin';
  }

  void _resetLoanProviderForm() {
    _loanProviderFormKey.currentState?.reset();
    _loanCompanyNameController.clear();
    _loanCompanyEmailController.clear();
    _loanCompanyPasswordController.clear();
    _loanCompanyPhoneController.clear();
  }

  Future<void> _createAdminUser() async {
    if (!_adminFormKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isCreatingAdmin = true;
    });

    final normalizedEmail = _adminEmailController.text.trim().toLowerCase();
    final secondaryAppName =
        'admin-creator-${DateTime.now().microsecondsSinceEpoch}';

    FirebaseApp? secondaryApp;
    try {
      secondaryApp = await Firebase.initializeApp(
        name: secondaryAppName,
        options: Firebase.app().options,
      );
      final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);
      final credential = await secondaryAuth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: _adminPasswordController.text,
      );

      final newUser = credential.user;
      if (newUser == null) {
        throw FirebaseAuthException(
          code: 'user-not-created',
          message: 'Firebase did not return a user for this admin account.',
        );
      }

      await FirebaseFirestore.instance.collection('users').doc(newUser.uid).set({
        'accountType': 'admin',
        'adminRole': _selectedAdminRole,
        'accountStatus': 'active',
        'displayName': _adminNameController.text.trim(),
        'email': normalizedEmail,
        'phone': _adminPhoneController.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await secondaryAuth.signOut();

      _resetAdminForm();
      if (!mounted) {
        return;
      }
      setState(() {
        _showAddAdminForm = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('New admin account created successfully.'),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not create admin account: $error'),
        ),
      );
    } finally {
      await secondaryApp?.delete();
      if (mounted) {
        setState(() {
          _isCreatingAdmin = false;
        });
      }
    }
  }

  Future<void> _createLoanProviderUser() async {
    if (!_loanProviderFormKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isCreatingLoanProvider = true;
    });

    final normalizedEmail = _loanCompanyEmailController.text.trim().toLowerCase();
    final companyName = _loanCompanyNameController.text.trim();
    final secondaryAppName =
        'loan-provider-creator-${DateTime.now().microsecondsSinceEpoch}';

    FirebaseApp? secondaryApp;
    try {
      secondaryApp = await Firebase.initializeApp(
        name: secondaryAppName,
        options: Firebase.app().options,
      );
      final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);
      final credential = await secondaryAuth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: _loanCompanyPasswordController.text,
      );

      final newUser = credential.user;
      if (newUser == null) {
        throw FirebaseAuthException(
          code: 'user-not-created',
          message: 'Firebase did not return a user for this loan company.',
        );
      }

      await FirebaseFirestore.instance.collection('users').doc(newUser.uid).set({
        'accountType': 'loan_provider',
        'accountStatus': 'active',
        'displayName': companyName,
        'businessName': companyName,
        'companyName': companyName,
        'email': normalizedEmail,
        'phone': _loanCompanyPhoneController.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await secondaryAuth.signOut();

      _resetLoanProviderForm();
      if (!mounted) {
        return;
      }
      setState(() {
        _showAddLoanProviderForm = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Loan company account created successfully.'),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not create loan company account: $error'),
        ),
      );
    } finally {
      await secondaryApp?.delete();
      if (mounted) {
        setState(() {
          _isCreatingLoanProvider = false;
        });
      }
    }
  }

  Future<void> _setUserStatus(_AdminUserRecord user, String status) async {
    final update = <String, dynamic>{
      'accountStatus': status,
      'updatedAt': FieldValue.serverTimestamp(),
      if (status != 'disabled') 'disabledUntil': null,
    };

    await FirebaseFirestore.instance.collection('users').doc(user.uid).set(
          update,
          SetOptions(merge: true),
        );

    if (user.accountType == 'rider' && user.ownerId.isNotEmpty) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.ownerId)
          .collection('riders')
          .doc(user.uid)
          .set(update, SetOptions(merge: true));
    }
  }

  Future<void> _runStatusChange(_AdminUserRecord user, String status) async {
    final approved = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('${_statusActionLabel(status)} ${user.displayName}?'),
            content: Text(_statusActionMessage(user, status)),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: FilledButton.styleFrom(
                  backgroundColor: _statusAccent(status),
                  foregroundColor: Colors.white,
                ),
                child: Text(_statusActionLabel(status)),
              ),
            ],
          ),
        ) ??
        false;

    if (!approved) {
      return;
    }

    setState(() {
      _busyUserId = user.uid;
    });

    try {
      await _setUserStatus(user, status);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${user.displayName} is now marked ${status.toUpperCase()}.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not update ${user.displayName}: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _busyUserId = null;
        });
      }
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
          'Admin Users',
          style: TextStyle(
            color: Color(0xFF4DA8DA),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('users').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const _AdminShell(
                child: _AdminStateCard(
                  title: 'Users could not load',
                  message:
                      'The admin users page could not read account records from Firestore.',
                  icon: Icons.cloud_off_outlined,
                ),
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
              return const _AdminShell(
                child: _AdminStateCard(
                  title: 'Loading platform users',
                  message:
                      'Account totals, filters, and admin actions will appear once Firestore responds.',
                  icon: Icons.hourglass_top_outlined,
                ),
              );
            }

            final docs =
                snapshot.data?.docs ?? const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
            final allUsers = docs.map(_AdminUserRecord.fromDoc).toList()
              ..sort((a, b) => a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));
            final metrics = _AdminUserMetrics.fromUsers(allUsers);

            final users = allUsers.where((user) {
              final typeMatches = _selectedType == 'all' || user.accountType == _selectedType;
              if (!typeMatches) {
                return false;
              }

              final statusMatches =
                  _selectedStatus == 'all' || user.accountStatus == _selectedStatus;
              if (!statusMatches) {
                return false;
              }

              if (search.isEmpty) {
                return true;
              }

              final haystack =
                  '${user.displayName} ${user.email} ${user.businessName} ${user.phone} ${user.ownerId}'
                      .toLowerCase();
              return haystack.contains(search);
            }).toList();

            return _AdminShell(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionCard(
                    title: 'User Management',
                    subtitle:
                        'Search, inspect, filter, and create platform accounts for admins, owners, riders, and loan companies from one live admin control panel.',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 16,
                          runSpacing: 16,
                          children: [
                            _MiniMetricCard(
                              label: 'Total Users',
                              value: '${metrics.totalUsers}',
                              hint: 'All platform accounts',
                              accent: const Color(0xFF4DA8DA),
                            ),
                            _MiniMetricCard(
                              label: 'Active',
                              value: '${metrics.activeUsers}',
                              hint: 'Accounts currently active',
                              accent: const Color(0xFF2F9E6D),
                            ),
                            _MiniMetricCard(
                              label: 'Disabled',
                              value: '${metrics.disabledUsers}',
                              hint: 'Accounts currently disabled',
                              accent: const Color(0xFFF4B942),
                            ),
                            _MiniMetricCard(
                              label: 'Deleted',
                              value: '${metrics.deletedUsers}',
                              hint: 'Accounts marked deleted',
                              accent: const Color(0xFFD64541),
                            ),
                            _MiniMetricCard(
                              label: 'Owners',
                              value: '${metrics.ownerUsers}',
                              hint: 'Business owner accounts',
                              accent: const Color(0xFF4DA8DA),
                            ),
                            _MiniMetricCard(
                              label: 'Riders',
                              value: '${metrics.riderUsers}',
                              hint: 'Rider accounts',
                              accent: const Color(0xFF2F9E6D),
                            ),
                            _MiniMetricCard(
                              label: 'Admins',
                              value: '${metrics.adminUsers}',
                              hint: 'Administrative accounts',
                              accent: const Color(0xFFD64541),
                            ),
                            _MiniMetricCard(
                              label: 'Loan Companies',
                              value: '${metrics.loanProviderUsers}',
                              hint: 'Loan provider company accounts',
                              accent: const Color(0xFF24516A),
                            ),
                            _MiniMetricCard(
                              label: 'Loan Officers',
                              value: '${metrics.loanOfficerUsers}',
                              hint: 'Loan staff accounts under providers',
                              accent: const Color(0xFF6B8E23),
                            ),
                            _MiniMetricCard(
                              label: 'Verified Riders',
                              value: '${metrics.verifiedRiders}',
                              hint: 'Riders marked identity verified',
                              accent: const Color(0xFFF4B942),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              FilledButton.icon(
                                onPressed: () {
                                  setState(() {
                                    _showAddAdminForm = !_showAddAdminForm;
                                  });
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF4DA8DA),
                                  foregroundColor: Colors.white,
                                ),
                                icon: Icon(
                                  _showAddAdminForm
                                      ? Icons.close
                                      : Icons.admin_panel_settings_outlined,
                                ),
                                label: Text(
                                  _showAddAdminForm
                                      ? 'Close Admin Form'
                                      : 'Add New Admin User',
                                ),
                              ),
                              FilledButton.icon(
                                onPressed: () {
                                  setState(() {
                                    _showAddLoanProviderForm =
                                        !_showAddLoanProviderForm;
                                  });
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF24516A),
                                  foregroundColor: Colors.white,
                                ),
                                icon: Icon(
                                  _showAddLoanProviderForm
                                      ? Icons.close
                                      : Icons.business_center_outlined,
                                ),
                                label: Text(
                                  _showAddLoanProviderForm
                                      ? 'Close Loan Company Form'
                                      : 'Register Loan Company',
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_showAddAdminForm) ...[
                          const SizedBox(height: 20),
                          Form(
                            key: _adminFormKey,
                            child: Wrap(
                              spacing: 14,
                              runSpacing: 14,
                              children: [
                                SizedBox(
                                  width: 260,
                                  child: TextFormField(
                                    controller: _adminNameController,
                                    decoration: const InputDecoration(
                                      labelText: 'Admin Name',
                                      prefixIcon: Icon(Icons.person_outline),
                                    ),
                                    validator:
                                        _requiredField('Enter admin name.'),
                                  ),
                                ),
                                SizedBox(
                                  width: 260,
                                  child: TextFormField(
                                    controller: _adminEmailController,
                                    keyboardType: TextInputType.emailAddress,
                                    decoration: const InputDecoration(
                                      labelText: 'Admin Email',
                                      prefixIcon: Icon(Icons.email_outlined),
                                    ),
                                    validator: _validateEmailField,
                                  ),
                                ),
                                SizedBox(
                                  width: 220,
                                  child: TextFormField(
                                    controller: _adminPasswordController,
                                    obscureText: true,
                                    decoration: const InputDecoration(
                                      labelText: 'Password',
                                      prefixIcon: Icon(Icons.lock_outline),
                                    ),
                                    validator:
                                        _validatePasswordField,
                                  ),
                                ),
                                SizedBox(
                                  width: 220,
                                  child: TextFormField(
                                    controller: _adminPhoneController,
                                    keyboardType: TextInputType.phone,
                                    decoration: const InputDecoration(
                                      labelText: 'Phone',
                                      prefixIcon: Icon(Icons.phone_outlined),
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 240,
                                  child: DropdownButtonFormField<String>(
                                    value: _selectedAdminRole,
                                    decoration: const InputDecoration(
                                      labelText: 'Admin Role',
                                      prefixIcon: Icon(Icons.shield_outlined),
                                    ),
                                    items: const [
                                      DropdownMenuItem(
                                        value: 'super_admin',
                                        child: Text('Super Admin'),
                                      ),
                                      DropdownMenuItem(
                                        value: 'finance_admin',
                                        child: Text('Finance Admin'),
                                      ),
                                      DropdownMenuItem(
                                        value: 'support_admin',
                                        child: Text('Support Admin'),
                                      ),
                                    ],
                                    onChanged: (value) {
                                      if (value == null) {
                                        return;
                                      }
                                      setState(() {
                                        _selectedAdminRole = value;
                                      });
                                    },
                                  ),
                                ),
                                FilledButton(
                                  onPressed:
                                      _isCreatingAdmin ? null : _createAdminUser,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFF2F9E6D),
                                    foregroundColor: Colors.white,
                                  ),
                                  child: Text(
                                    _isCreatingAdmin
                                        ? 'Creating...'
                                        : 'Create Admin',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (_showAddLoanProviderForm) ...[
                          const SizedBox(height: 20),
                          Form(
                            key: _loanProviderFormKey,
                            child: Wrap(
                              spacing: 14,
                              runSpacing: 14,
                              children: [
                                SizedBox(
                                  width: 280,
                                  child: TextFormField(
                                    controller: _loanCompanyNameController,
                                    decoration: const InputDecoration(
                                      labelText: 'Loan Company Name',
                                      prefixIcon:
                                          Icon(Icons.business_center_outlined),
                                    ),
                                    validator: _requiredField(
                                      'Enter loan company name.',
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 260,
                                  child: TextFormField(
                                    controller: _loanCompanyEmailController,
                                    keyboardType: TextInputType.emailAddress,
                                    decoration: const InputDecoration(
                                      labelText: 'Company Email',
                                      prefixIcon: Icon(Icons.email_outlined),
                                    ),
                                    validator: _validateEmailField,
                                  ),
                                ),
                                SizedBox(
                                  width: 220,
                                  child: TextFormField(
                                    controller: _loanCompanyPasswordController,
                                    obscureText: true,
                                    decoration: const InputDecoration(
                                      labelText: 'Password',
                                      prefixIcon: Icon(Icons.lock_outline),
                                    ),
                                    validator: _validatePasswordField,
                                  ),
                                ),
                                SizedBox(
                                  width: 220,
                                  child: TextFormField(
                                    controller: _loanCompanyPhoneController,
                                    keyboardType: TextInputType.phone,
                                    decoration: const InputDecoration(
                                      labelText: 'Company Phone',
                                      prefixIcon: Icon(Icons.phone_outlined),
                                    ),
                                  ),
                                ),
                                FilledButton(
                                  onPressed: _isCreatingLoanProvider
                                      ? null
                                      : _createLoanProviderUser,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFF24516A),
                                    foregroundColor: Colors.white,
                                  ),
                                  child: Text(
                                    _isCreatingLoanProvider
                                        ? 'Creating...'
                                        : 'Create Loan Company',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        Wrap(
                          spacing: 14,
                          runSpacing: 14,
                          children: [
                            SizedBox(
                              width: 320,
                              child: TextField(
                                controller: _searchController,
                                decoration: const InputDecoration(
                                  labelText: 'Search Users',
                                  prefixIcon: Icon(Icons.search),
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            SizedBox(
                              width: 220,
                              child: DropdownButtonFormField<String>(
                                value: _selectedType,
                                decoration: const InputDecoration(
                                  labelText: 'Account Type',
                                  prefixIcon: Icon(Icons.filter_alt_outlined),
                                ),
                                items: const [
                                  DropdownMenuItem(value: 'all', child: Text('All')),
                                  DropdownMenuItem(value: 'admin', child: Text('Admins')),
                                  DropdownMenuItem(value: 'owner', child: Text('Owners')),
                                  DropdownMenuItem(
                                    value: 'loan_provider',
                                    child: Text('Loan Companies'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'loan_officer',
                                    child: Text('Loan Officers'),
                                  ),
                                  DropdownMenuItem(value: 'rider', child: Text('Riders')),
                                ],
                                onChanged: (value) {
                                  if (value == null) {
                                    return;
                                  }
                                  setState(() {
                                    _selectedType = value;
                                  });
                                },
                              ),
                            ),
                            SizedBox(
                              width: 220,
                              child: DropdownButtonFormField<String>(
                                value: _selectedStatus,
                                decoration: const InputDecoration(
                                  labelText: 'Account Status',
                                  prefixIcon: Icon(Icons.rule_folder_outlined),
                                ),
                                items: const [
                                  DropdownMenuItem(value: 'all', child: Text('All')),
                                  DropdownMenuItem(value: 'active', child: Text('Active')),
                                  DropdownMenuItem(value: 'disabled', child: Text('Disabled')),
                                  DropdownMenuItem(value: 'deleted', child: Text('Deleted')),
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
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  _SectionCard(
                    title: 'All Platform Users',
                    subtitle:
                        'Every admin, owner, rider, loan company, and loan officer account appears here with live status, timestamps, and quick actions.',
                    child: users.isEmpty
                        ? const Text(
                            'No users match the current search and filters.',
                            style: TextStyle(
                              color: Color(0xFF5C8EAD),
                              fontSize: 14,
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${users.length} users match the current filters.',
                                style: const TextStyle(
                                  color: Color(0xFF5C8EAD),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 16),
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: users.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final user = users[index];
                                  return _UserTile(
                                    user: user,
                                    isBusy: _busyUserId == user.uid,
                                    onEnable: () => _runStatusChange(user, 'active'),
                                    onDisable: () => _runStatusChange(user, 'disabled'),
                                    onDelete: () => _runStatusChange(user, 'deleted'),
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
        ),
      ),
    );
  }
}

class _AdminUserMetrics {
  const _AdminUserMetrics({
    required this.totalUsers,
    required this.activeUsers,
    required this.disabledUsers,
    required this.deletedUsers,
    required this.ownerUsers,
    required this.riderUsers,
    required this.adminUsers,
    required this.loanProviderUsers,
    required this.loanOfficerUsers,
    required this.verifiedRiders,
  });

  final int totalUsers;
  final int activeUsers;
  final int disabledUsers;
  final int deletedUsers;
  final int ownerUsers;
  final int riderUsers;
  final int adminUsers;
  final int loanProviderUsers;
  final int loanOfficerUsers;
  final int verifiedRiders;

  factory _AdminUserMetrics.fromUsers(List<_AdminUserRecord> users) {
    return _AdminUserMetrics(
      totalUsers: users.length,
      activeUsers: users.where((user) => user.accountStatus == 'active').length,
      disabledUsers: users.where((user) => user.accountStatus == 'disabled').length,
      deletedUsers: users.where((user) => user.accountStatus == 'deleted').length,
      ownerUsers: users.where((user) => user.accountType == 'owner').length,
      riderUsers: users.where((user) => user.accountType == 'rider').length,
      adminUsers: users.where((user) => user.accountType == 'admin').length,
      loanProviderUsers:
          users.where((user) => user.accountType == 'loan_provider').length,
      loanOfficerUsers:
          users.where((user) => user.accountType == 'loan_officer').length,
      verifiedRiders:
          users.where((user) => user.accountType == 'rider' && user.identityVerified).length,
    );
  }
}

class _AdminUserRecord {
  const _AdminUserRecord({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.accountType,
    required this.accountStatus,
    required this.ownerId,
    required this.businessName,
    required this.phone,
    required this.identityVerified,
    required this.createdAt,
    required this.updatedAt,
    required this.disabledUntil,
  });

  final String uid;
  final String displayName;
  final String email;
  final String accountType;
  final String accountStatus;
  final String ownerId;
  final String businessName;
  final String phone;
  final bool identityVerified;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? disabledUntil;

  factory _AdminUserRecord.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final normalizedAccountType = _resolveAccountType(data);
    final normalizedAccountStatus = _normalizeValue(
      data['accountStatus'],
      fallback: 'active',
    );

    return _AdminUserRecord(
      uid: doc.id,
      displayName: ((data['displayName'] as String?) ??
              (data['name'] as String?) ??
              (data['businessName'] as String?) ??
              'User')
          .trim(),
      email: ((data['email'] as String?) ?? '--').trim(),
      accountType: normalizedAccountType,
      accountStatus: normalizedAccountStatus,
      ownerId: ((data['ownerId'] as String?) ?? '').trim(),
      businessName: ((data['businessName'] as String?) ?? '').trim(),
      phone: ((data['phone'] as String?) ??
              (data['phoneNumber'] as String?) ??
              (data['businessPhone'] as String?) ??
              '--')
          .trim(),
      identityVerified: (data['identityVerified'] as bool?) ?? false,
      createdAt: _readSingleDate(data['createdAt']),
      updatedAt: _readSingleDate(data['updatedAt']),
      disabledUntil: _readSingleDate(data['disabledUntil']),
    );
  }
}

class _UserTile extends StatelessWidget {
  const _UserTile({
    required this.user,
    required this.isBusy,
    required this.onEnable,
    required this.onDisable,
    required this.onDelete,
  });

  final _AdminUserRecord user;
  final bool isBusy;
  final Future<void> Function() onEnable;
  final Future<void> Function() onDisable;
  final Future<void> Function() onDelete;

  @override
  Widget build(BuildContext context) {
    final accent = switch (user.accountStatus) {
      'disabled' => const Color(0xFFF4B942),
      'deleted' => const Color(0xFFD64541),
      _ => const Color(0xFF2F9E6D),
    };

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
                  user.displayName,
                  style: const TextStyle(
                    color: Color(0xFF24516A),
                    fontSize: 17,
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
                    '${user.accountType.toUpperCase()} | ${user.accountStatus.toUpperCase()}',
                    style: TextStyle(
                      color: accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (user.accountType == 'rider')
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: (user.identityVerified
                              ? const Color(0xFF2F9E6D)
                              : const Color(0xFFF4B942))
                          .withOpacity(0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      user.identityVerified ? 'VERIFIED' : 'UNVERIFIED',
                      style: TextStyle(
                        color: user.identityVerified
                            ? const Color(0xFF2F9E6D)
                            : const Color(0xFFF4B942),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Email: ${user.email}',
              style: const TextStyle(
                color: Color(0xFF5C8EAD),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Phone: ${user.phone}${user.businessName.isEmpty ? '' : ' | Business: ${user.businessName}'}',
              style: const TextStyle(
                color: Color(0xFF5C8EAD),
                fontSize: 13,
              ),
            ),
            if (user.ownerId.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Owner ID: ${user.ownerId}',
                style: const TextStyle(
                  color: Color(0xFF5C8EAD),
                  fontSize: 13,
                ),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              'Created: ${_formatDateTime(user.createdAt)} | Updated: ${_formatDateTime(user.updatedAt)}',
              style: const TextStyle(
                color: Color(0xFF5C8EAD),
                fontSize: 13,
              ),
            ),
            if (user.accountStatus == 'disabled' && user.disabledUntil != null) ...[
              const SizedBox(height: 4),
              Text(
                'Disabled until: ${_formatDateTime(user.disabledUntil)}',
                style: const TextStyle(
                  color: Color(0xFFF4B942),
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
                if (user.accountStatus != 'active')
                  FilledButton.icon(
                    onPressed: isBusy ? null : () async => onEnable(),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF2F9E6D),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.check_circle_outline),
                    label: Text(isBusy ? 'Working...' : 'Enable'),
                  ),
                if (user.accountStatus == 'active')
                  OutlinedButton.icon(
                    onPressed: isBusy ? null : () async => onDisable(),
                    icon: const Icon(Icons.pause_circle_outline),
                    label: Text(isBusy ? 'Working...' : 'Disable'),
                  ),
                if (user.accountStatus != 'deleted')
                  OutlinedButton.icon(
                    onPressed: isBusy ? null : () async => onDelete(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFD64541),
                    ),
                    icon: const Icon(Icons.delete_outline),
                    label: Text(isBusy ? 'Working...' : 'Delete'),
                  ),
              ],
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

class _AdminStateCard extends StatelessWidget {
  const _AdminStateCard({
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
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A5DADE2),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: const Color(0xFFF5FBFF),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(icon, color: const Color(0xFF4DA8DA)),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF24516A),
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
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

class _MiniMetricCard extends StatelessWidget {
  const _MiniMetricCard({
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
      width: 240,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FCFF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFD7ECFA)),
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

String _statusActionLabel(String status) {
  switch (status) {
    case 'active':
      return 'Enable';
    case 'disabled':
      return 'Disable';
    case 'deleted':
      return 'Delete';
    default:
      return 'Update';
  }
}

String _statusActionMessage(_AdminUserRecord user, String status) {
  switch (status) {
    case 'active':
      return 'This will restore ${user.displayName} to active access across the platform.';
    case 'disabled':
      return 'This will block ${user.displayName} from using the app until the account is enabled again.';
    case 'deleted':
      return 'This will mark ${user.displayName} as deleted in the system. The record stays in Firestore but the account should no longer be allowed to use the app.';
    default:
      return 'This will update the account status for ${user.displayName}.';
  }
}

Color _statusAccent(String status) {
  switch (status) {
    case 'active':
      return const Color(0xFF2F9E6D);
    case 'disabled':
      return const Color(0xFFF4B942);
    case 'deleted':
      return const Color(0xFFD64541);
    default:
      return const Color(0xFF4DA8DA);
  }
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

String _resolveAccountType(Map<String, dynamic> data) {
  final accountType = _normalizeValue(data['accountType']);
  if (accountType.isNotEmpty) {
    return accountType;
  }

  final role = _normalizeValue(data['role']);
  if (role == 'admin' || role == 'owner' || role == 'rider') {
    return role;
  }

  final adminRole = _normalizeValue(data['adminRole']);
  if (adminRole.isNotEmpty) {
    return 'admin';
  }

  final ownerId = _normalizeValue(data['ownerId']);
  if (ownerId.isNotEmpty) {
    return 'rider';
  }

  final hasOwnerProfile = _normalizeValue(data['businessName']).isNotEmpty ||
      _normalizeValue(data['businessPhone']).isNotEmpty ||
      data['businessProfile'] is Map<String, dynamic>;
  if (hasOwnerProfile) {
    return 'owner';
  }

  return 'owner';
}

String _normalizeValue(dynamic value, {String fallback = ''}) {
  if (value is String) {
    final normalized = value.trim().toLowerCase();
    if (normalized.isNotEmpty) {
      return normalized;
    }
  }
  return fallback;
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

FormFieldValidator<String> _requiredField(String message) {
  return (value) {
    final input = value?.trim() ?? '';
    if (input.isEmpty) {
      return message;
    }
    return null;
  };
}

String? _validateEmailField(String? value) {
  final input = value?.trim() ?? '';
  if (input.isEmpty) {
    return 'Enter admin email.';
  }
  final emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  if (!emailPattern.hasMatch(input)) {
    return 'Enter a valid email address.';
  }
  return null;
}

String? _validatePasswordField(String? value) {
  final password = value ?? '';
  if (password.isEmpty) {
    return 'Enter password.';
  }
  if (password.length < 6) {
    return 'Password must be at least 6 characters.';
  }
  return null;
}
