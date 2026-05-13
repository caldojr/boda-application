import 'package:boda/rider_dashboard_screen.dart';
import 'package:boda/ui/app_feedback_dialog.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';

import 'services/business_service.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  final BusinessService _businessService = BusinessService();
  final _formKey = GlobalKey<FormState>();
  final _riderNameController = TextEditingController();
  final _riderEmailController = TextEditingController();
  final _riderPasswordController = TextEditingController();
  final _riderPhoneController = TextEditingController();
  final _plateNumberController = TextEditingController();
  final _dailyRepaymentController = TextEditingController();
  final _totalLoanController = TextEditingController();
  final _contractDurationController = TextEditingController();
  final _motorcycleModelController = TextEditingController();
  final _contractStartDateController = TextEditingController();
  final _experienceYearsController = TextEditingController();
  final _completedContractsController = TextEditingController();
  final _lifetimeConsistencyController = TextEditingController();

  bool _isSaving = false;
  bool _obscurePassword = true;
  bool _showAddUserForm = false;
  bool _identityVerified = false;
  String _languagePreference = 'en';
  String? _profilePictureUrl;
  String? _drivingLicenseUrl;
  String? _nidaUrl;
  bool _isUploadingProfilePicture = false;
  bool _isUploadingDrivingLicense = false;
  bool _isUploadingNida = false;

  @override
  void dispose() {
    _riderNameController.dispose();
    _riderEmailController.dispose();
    _riderPasswordController.dispose();
    _riderPhoneController.dispose();
    _plateNumberController.dispose();
    _dailyRepaymentController.dispose();
    _totalLoanController.dispose();
    _contractDurationController.dispose();
    _motorcycleModelController.dispose();
    _contractStartDateController.dispose();
    _experienceYearsController.dispose();
    _completedContractsController.dispose();
    _lifetimeConsistencyController.dispose();
    super.dispose();
  }

  void _toggleAddUserForm() {
    setState(() {
      _showAddUserForm = !_showAddUserForm;
    });
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _riderNameController.clear();
    _riderEmailController.clear();
    _riderPasswordController.clear();
    _riderPhoneController.clear();
    _plateNumberController.clear();
    _dailyRepaymentController.clear();
    _totalLoanController.clear();
    _contractDurationController.clear();
    _motorcycleModelController.clear();
    _contractStartDateController.clear();
    _experienceYearsController.clear();
    _completedContractsController.clear();
    _lifetimeConsistencyController.clear();
    _obscurePassword = true;
    _identityVerified = false;
    _languagePreference = 'en';
    _profilePictureUrl = null;
    _drivingLicenseUrl = null;
    _nidaUrl = null;
  }

  Future<void> _addRider() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isSaving = true;
    });

    try {
      await _businessService.addRider(
        name: _riderNameController.text,
        email: _riderEmailController.text,
        password: _riderPasswordController.text,
        phone: _riderPhoneController.text,
        plateNumber: _plateNumberController.text,
        dailyRepayment: _dailyRepaymentController.text,
        totalLoan: _totalLoanController.text,
        contractDuration: _contractDurationController.text,
        motorcycleModel: _motorcycleModelController.text,
        contractStartDate: _contractStartDateController.text,
        experienceYears: _experienceYearsController.text,
        completedContracts: _completedContractsController.text,
        lifetimeConsistencyScore: _lifetimeConsistencyController.text,
        profilePictureUrl: _profilePictureUrl,
        drivingLicenseUrl: _drivingLicenseUrl,
        nidaUrl: _nidaUrl,
        identityVerified: _identityVerified,
        languagePreference: _languagePreference,
      );

      _resetForm();

      if (!mounted) {
        return;
      }

      setState(() {
        _showAddUserForm = false;
      });

      await showAppFeedbackDialog(
        context: context,
        title: 'Rider Account Created',
        message:
            'The rider account was created successfully and can now be used to log in.',
        type: FeedbackDialogType.success,
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      await showAppFeedbackDialog(
        context: context,
        title: 'Rider Account Failed',
        message: _riderErrorMessage(error),
        type: FeedbackDialogType.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _pickAndUploadFile({
    required String folder,
    required String fileLabel,
    required ValueSetter<String> onUploaded,
    required ValueSetter<bool> setUploading,
  }) async {
    try {
      setState(() {
        setUploading(true);
      });

      final result = await FilePicker.platform.pickFiles(
        allowMultiple: false,
        withData: true,
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'pdf'],
      );

      if (result == null || result.files.isEmpty) {
        return;
      }

      final file = result.files.single;
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) {
        throw Exception('No file bytes were available for upload.');
      }

      final fileName = file.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('rider_uploads')
          .child(folder)
          .child('${DateTime.now().microsecondsSinceEpoch}_$fileName');

      final metadata = SettableMetadata(
        contentType: _contentTypeForFileName(file.name),
      );

      await storageRef.putData(bytes, metadata);
      final downloadUrl = await storageRef.getDownloadURL();

      setState(() {
        onUploaded(downloadUrl);
      });

      if (!mounted) {
        return;
      }

      await showAppFeedbackDialog(
        context: context,
        title: '$fileLabel Uploaded',
        message: '$fileLabel was uploaded and linked to the rider profile.',
        type: FeedbackDialogType.success,
      );
    } catch (_) {
      if (!mounted) {
        return;
      }

      await showAppFeedbackDialog(
        context: context,
        title: '$fileLabel Upload Failed',
        message: 'We could not upload $fileLabel right now. Please try again.',
        type: FeedbackDialogType.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          setUploading(false);
        });
      }
    }
  }

  Future<void> _disableRider(
    RiderRecord rider, {
    int? durationDays,
  }) async {
    final confirmed = await _confirmAction(
      title: 'Disable Rider Account',
      message: durationDays == null
          ? 'Disable ${rider.name} until you enable the account again?'
          : 'Disable ${rider.name} for $durationDays days?',
      confirmLabel: 'Disable',
    );

    if (!confirmed) {
      return;
    }

    try {
      await _businessService.disableRider(
        riderUid: rider.riderUid,
        durationDays: durationDays,
      );

      if (!mounted) {
        return;
      }

      await showAppFeedbackDialog(
        context: context,
        title: 'Rider Disabled',
        message: durationDays == null
            ? '${rider.name} has been disabled until the owner enables the account again.'
            : '${rider.name} has been disabled for $durationDays days.',
        type: FeedbackDialogType.success,
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      await showAppFeedbackDialog(
        context: context,
        title: 'Disable Failed',
        message: 'We could not disable ${rider.name} right now. Please try again.',
        type: FeedbackDialogType.error,
      );
    }
  }

  Future<void> _enableRider(RiderRecord rider) async {
    try {
      await _businessService.enableRider(riderUid: rider.riderUid);

      if (!mounted) {
        return;
      }

      await showAppFeedbackDialog(
        context: context,
        title: 'Rider Enabled',
        message: '${rider.name} can now log in again.',
        type: FeedbackDialogType.success,
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      await showAppFeedbackDialog(
        context: context,
        title: 'Enable Failed',
        message: 'We could not enable ${rider.name} right now. Please try again.',
        type: FeedbackDialogType.error,
      );
    }
  }

  Future<void> _deleteRider(RiderRecord rider) async {
    final confirmed = await _confirmAction(
      title: 'Delete Rider Account',
      message:
          'Delete ${rider.name} from the owner list? The login will be blocked and the account will be marked as deleted in the database.',
      confirmLabel: 'Delete',
      isDanger: true,
    );

    if (!confirmed) {
      return;
    }

    try {
      await _businessService.deleteRider(riderUid: rider.riderUid);

      if (!mounted) {
        return;
      }

      await showAppFeedbackDialog(
        context: context,
        title: 'Rider Deleted',
        message:
            '${rider.name} has been removed from the rider list and can no longer log in.',
        type: FeedbackDialogType.success,
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      await showAppFeedbackDialog(
        context: context,
        title: 'Delete Failed',
        message: 'We could not delete ${rider.name} right now. Please try again.',
        type: FeedbackDialogType.error,
      );
    }
  }

  Future<bool> _confirmAction({
    required String title,
    required String message,
    required String confirmLabel,
    bool isDanger = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor:
                    isDanger ? const Color(0xFFD95C5C) : const Color(0xFF4DA8DA),
              ),
              child: Text(confirmLabel),
            ),
          ],
        );
      },
    );

    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xFFEAF6FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFEAF6FF),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Users',
          style: TextStyle(
            color: Color(0xFF4DA8DA),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: screenWidth >= 1400 ? 1240 : 1040),
              child: Column(
                children: [
                  _buildHeaderCard(),
                  const SizedBox(height: 20),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: _showAddUserForm
                        ? Padding(
                            key: const ValueKey('add-user-form'),
                            padding: const EdgeInsets.only(bottom: 20),
                            child: _buildAddUserFormCard(),
                          )
                        : const SizedBox.shrink(),
                  ),
                  _buildRiderListCard(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard() {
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
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked = constraints.maxWidth < 720;

          final intro = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'Rider Directory',
                style: TextStyle(
                  color: Color(0xFF4DA8DA),
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 10),
              Text(
                'View all riders, review their account details, and add a new rider only when you need one.',
                style: TextStyle(
                  color: Color(0xFF6EBBE5),
                  fontSize: 15,
                  height: 1.5,
                ),
              ),
            ],
          );

          final actions = Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton.icon(
                onPressed: _toggleAddUserForm,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF4DA8DA),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: Icon(_showAddUserForm ? Icons.close : Icons.add),
                label: Text(_showAddUserForm ? 'Close Form' : 'Add User'),
              ),
            ],
          );

          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                intro,
                const SizedBox(height: 18),
                actions,
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: intro),
              const SizedBox(width: 20),
              actions,
            ],
          );
        },
      ),
    );
  }

  Widget _buildAddUserFormCard() {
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
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Add Rider Account',
              style: TextStyle(
                color: Color(0xFF4DA8DA),
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Fill in the rider details below. When you finish, the account will be added and the form can be closed.',
              style: TextStyle(
                color: Color(0xFF6EBBE5),
                fontSize: 15,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 22),
            LayoutBuilder(
              builder: (context, constraints) {
                final twoColumns = constraints.maxWidth >= 760;
                final fields = [
                  _buildField(
                    child: TextFormField(
                      controller: _riderNameController,
                      decoration: const InputDecoration(
                        labelText: 'Rider Full Name',
                        hintText: 'Enter rider full name',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      validator: requiredValidator('Enter the rider full name.'),
                    ),
                  ),
                  _buildField(
                    child: TextFormField(
                      controller: _riderEmailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Rider Email',
                        hintText: 'rider@example.com',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: validateEmail,
                    ),
                  ),
                  _buildField(
                    child: TextFormField(
                      controller: _riderPasswordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'Rider Password',
                        hintText: 'Create rider password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: validatePassword,
                    ),
                  ),
                  _buildField(
                    child: TextFormField(
                      controller: _riderPhoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Rider Phone Number',
                        hintText: '+255712345678',
                        prefixIcon: Icon(Icons.phone_android_outlined),
                      ),
                      validator: validateTanzanianPhone,
                    ),
                  ),
                  _buildField(
                    child: TextFormField(
                      controller: _motorcycleModelController,
                      decoration: const InputDecoration(
                        labelText: 'Motorcycle Model',
                        hintText: 'e.g. Boxer BM 150',
                        prefixIcon: Icon(Icons.two_wheeler),
                      ),
                    ),
                  ),
                  _buildField(
                    child: TextFormField(
                      controller: _plateNumberController,
                      decoration: const InputDecoration(
                        labelText: 'Motorcycle Plate Number',
                        hintText: 'Enter plate number',
                        prefixIcon: Icon(Icons.two_wheeler_outlined),
                      ),
                      validator: requiredValidator(
                        'Enter the motorcycle plate number.',
                      ),
                    ),
                  ),
                  _buildField(
                    child: TextFormField(
                      controller: _contractStartDateController,
                      decoration: const InputDecoration(
                        labelText: 'Contract Start Date',
                        hintText: 'YYYY-MM-DD',
                        prefixIcon: Icon(Icons.event_outlined),
                      ),
                    ),
                  ),
                  _buildField(
                    child: TextFormField(
                      controller: _dailyRepaymentController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Daily Repayment Target',
                        hintText: 'e.g. 10000 TZS',
                        prefixIcon: Icon(Icons.payments_outlined),
                      ),
                      validator: requiredValidator(
                        'Enter the daily repayment target.',
                      ),
                    ),
                  ),
                  _buildField(
                    child: TextFormField(
                      controller: _totalLoanController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Total Loan Amount',
                        hintText: 'Enter total loan amount',
                        prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                      ),
                      validator: requiredValidator(
                        'Enter the total loan amount.',
                      ),
                    ),
                  ),
                  _buildField(
                    child: TextFormField(
                      controller: _experienceYearsController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Years of Experience',
                        hintText: 'e.g. 4',
                        prefixIcon: Icon(Icons.timeline_outlined),
                      ),
                    ),
                  ),
                  _buildField(
                    child: TextFormField(
                      controller: _completedContractsController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Completed Contracts',
                        hintText: 'e.g. 2',
                        prefixIcon: Icon(Icons.workspace_premium_outlined),
                      ),
                    ),
                  ),
                  _buildField(
                    child: TextFormField(
                      controller: _lifetimeConsistencyController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Lifetime Consistency Score',
                        hintText: 'e.g. 92',
                        prefixIcon: Icon(Icons.pie_chart_outline),
                      ),
                    ),
                  ),
                  _buildField(
                    child: TextFormField(
                      controller: _contractDurationController,
                      decoration: const InputDecoration(
                        labelText: 'Contract Duration',
                        hintText: 'e.g. 12 months or 365 days',
                        prefixIcon: Icon(Icons.schedule_outlined),
                      ),
                      validator: requiredValidator(
                        'Enter the contract duration.',
                      ),
                    ),
                  ),
                ];

                if (!twoColumns) {
                  return Column(children: fields);
                }

                return Wrap(
                  spacing: 16,
                  runSpacing: 0,
                  children: fields
                      .map(
                        (field) => SizedBox(
                          width: (constraints.maxWidth - 16) / 2,
                          child: field,
                        ),
                      )
                      .toList(),
                );
              },
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: 240,
                  child: DropdownButtonFormField<String>(
                    value: _languagePreference,
                    decoration: const InputDecoration(
                      labelText: 'Language Preference',
                      prefixIcon: Icon(Icons.language_outlined),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'en', child: Text('English')),
                      DropdownMenuItem(value: 'sw', child: Text('Swahili')),
                    ],
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }
                      setState(() {
                        _languagePreference = value;
                      });
                    },
                  ),
                ),
                SizedBox(
                  width: 260,
                  child: CheckboxListTile(
                    value: _identityVerified,
                    onChanged: (value) {
                      setState(() {
                        _identityVerified = value ?? false;
                      });
                    },
                    title: const Text('Identity Verified'),
                    subtitle: const Text('Mark when owner has checked rider documents'),
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _buildUploadButton(
                  label: 'Profile Picture',
                  isUploading: _isUploadingProfilePicture,
                  uploadedUrl: _profilePictureUrl,
                  onTap: () => _pickAndUploadFile(
                    folder: 'profile_pictures',
                    fileLabel: 'Profile Picture',
                    onUploaded: (url) => _profilePictureUrl = url,
                    setUploading: (value) => _isUploadingProfilePicture = value,
                  ),
                ),
                _buildUploadButton(
                  label: 'Driving License',
                  isUploading: _isUploadingDrivingLicense,
                  uploadedUrl: _drivingLicenseUrl,
                  onTap: () => _pickAndUploadFile(
                    folder: 'driving_licenses',
                    fileLabel: 'Driving License',
                    onUploaded: (url) => _drivingLicenseUrl = url,
                    setUploading: (value) => _isUploadingDrivingLicense = value,
                  ),
                ),
                _buildUploadButton(
                  label: 'NIDA Document',
                  isUploading: _isUploadingNida,
                  uploadedUrl: _nidaUrl,
                  onTap: () => _pickAndUploadFile(
                    folder: 'nida_documents',
                    fileLabel: 'NIDA Document',
                    onUploaded: (url) => _nidaUrl = url,
                    setUploading: (value) => _isUploadingNida = value,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                FilledButton.icon(
                  onPressed: _isSaving ? null : _addRider,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF4DA8DA),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.person_add_alt_1_outlined),
                  label: Text(_isSaving ? 'Saving Rider...' : 'Save Rider'),
                ),
                OutlinedButton.icon(
                  onPressed: _isSaving
                      ? null
                      : () {
                          setState(() {
                            _showAddUserForm = false;
                          });
                          _resetForm();
                        },
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.close),
                  label: const Text('Close'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField({required Widget child}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: child,
    );
  }

  Widget _buildUploadButton({
    required String label,
    required bool isUploading,
    required String? uploadedUrl,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: 220,
      child: OutlinedButton.icon(
        onPressed: isUploading || _isSaving ? null : onTap,
        icon: isUploading
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(uploadedUrl == null ? Icons.upload_file_outlined : Icons.check_circle),
        label: Text(
          uploadedUrl == null ? 'Upload $label' : '$label Ready',
        ),
      ),
    );
  }

  Widget _buildRiderListCard() {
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
          const Text(
            'All Riders',
            style: TextStyle(
              color: Color(0xFF4DA8DA),
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Every saved rider appears here with the key account and repayment details.',
            style: TextStyle(
              color: Color(0xFF6EBBE5),
              fontSize: 15,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),
          StreamBuilder<List<RiderRecord>>(
            stream: _businessService.riderStream(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text(
                  'Could not load riders: ${snapshot.error}',
                  style: const TextStyle(
                    color: Color(0xFF6EBBE5),
                    fontSize: 15,
                  ),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              final riders = snapshot.data ?? const <RiderRecord>[];
              if (riders.isEmpty) {
                return const Text(
                  'No rider accounts yet. Click Add User to create the first rider.',
                  style: TextStyle(
                    color: Color(0xFF6EBBE5),
                    fontSize: 15,
                  ),
                );
              }

              return Column(
                children: riders
                    .map(
                      (rider) => Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _RiderListCard(
                          rider: rider,
                          onDisable7Days: () => _disableRider(rider, durationDays: 7),
                          onDisable30Days: () =>
                              _disableRider(rider, durationDays: 30),
                          onDisableIndefinitely: () => _disableRider(rider),
                          onEnable: () => _enableRider(rider),
                          onDelete: () => _deleteRider(rider),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _RiderListCard extends StatelessWidget {
  const _RiderListCard({
    required this.rider,
    required this.onDisable7Days,
    required this.onDisable30Days,
    required this.onDisableIndefinitely,
    required this.onEnable,
    required this.onDelete,
  });

  final RiderRecord rider;
  final VoidCallback onDisable7Days;
  final VoidCallback onDisable30Days;
  final VoidCallback onDisableIndefinitely;
  final VoidCallback onEnable;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF5FBFF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD8EEF9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final stacked = constraints.maxWidth < 680;

              final title = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rider.name,
                    style: const TextStyle(
                      color: Color(0xFF4DA8DA),
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    rider.email,
                    style: const TextStyle(
                      color: Color(0xFF6EBBE5),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _StatusBadge(
                    label: _statusLabel(rider),
                    color: _statusColor(rider),
                  ),
                ],
              );

              final action = OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (context) => RiderDashboardScreen(
                        riderName: rider.name,
                        riderUid: rider.riderUid,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.open_in_new),
                label: const Text('Open Dashboard'),
              );

              if (stacked) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    title,
                    const SizedBox(height: 12),
                    action,
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: title),
                  const SizedBox(width: 16),
                  action,
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _DetailChip(label: 'Phone', value: rider.phone),
              _DetailChip(label: 'Plate', value: rider.plateNumber),
              _DetailChip(label: 'Daily Repayment', value: rider.dailyRepayment),
              _DetailChip(label: 'Total Loan', value: rider.totalLoan),
              _DetailChip(label: 'Contract', value: rider.contractDuration),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              if (rider.accountStatus == 'active') ...[
                OutlinedButton.icon(
                  onPressed: onDisable7Days,
                  icon: const Icon(Icons.pause_circle_outline),
                  label: const Text('Disable 7 Days'),
                ),
                OutlinedButton.icon(
                  onPressed: onDisable30Days,
                  icon: const Icon(Icons.pause_circle_outline),
                  label: const Text('Disable 30 Days'),
                ),
                OutlinedButton.icon(
                  onPressed: onDisableIndefinitely,
                  icon: const Icon(Icons.block),
                  label: const Text('Disable'),
                ),
              ] else if (rider.accountStatus == 'disabled')
                FilledButton.icon(
                  onPressed: onEnable,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2F9E6D),
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Enable'),
                ),
              OutlinedButton.icon(
                onPressed: onDelete,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFD95C5C),
                ),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Delete'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _statusLabel(RiderRecord rider) {
    if (rider.accountStatus == 'disabled') {
      if (rider.disabledUntil == null) {
        return 'Disabled';
      }

      return 'Disabled until ${_formatDate(rider.disabledUntil!)}';
    }

    if (rider.accountStatus == 'deleted') {
      return 'Deleted';
    }

    return 'Active';
  }

  Color _statusColor(RiderRecord rider) {
    switch (rider.accountStatus) {
      case 'disabled':
        return const Color(0xFFE39B2E);
      case 'deleted':
        return const Color(0xFFD95C5C);
      default:
        return const Color(0xFF2F9E6D);
    }
  }

  String _formatDate(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }
}

class _DetailChip extends StatelessWidget {
  const _DetailChip({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 150),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF7AAFCB),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF24516A),
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

FormFieldValidator<String> requiredValidator(String message) {
  return (value) {
    if (value == null || value.trim().isEmpty) {
      return message;
    }
    return null;
  };
}

String? validateTanzanianPhone(String? value) {
  final phone = value?.trim() ?? '';
  if (phone.isEmpty) {
    return 'Enter a phone number.';
  }

  final normalized = phone.replaceAll(RegExp(r'[\s-]'), '');
  final phonePattern = RegExp(r'^(\+255|0)[0-9]{9}$');

  if (!phonePattern.hasMatch(normalized)) {
    return 'Use a valid Tanzanian number like +255712345678.';
  }
  return null;
}

String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) {
    return 'Enter the rider email.';
  }

  final emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  if (!emailPattern.hasMatch(email)) {
    return 'Enter a valid rider email.';
  }
  return null;
}

String? validatePassword(String? value) {
  final password = value ?? '';
  if (password.isEmpty) {
    return 'Enter the rider password.';
  }
  if (password.length < 6) {
    return 'Password must be at least 6 characters.';
  }
  return null;
}

String _riderErrorMessage(Object error) {
  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'email-already-in-use':
        return 'That rider email is already in use. Use a different email address.';
      case 'invalid-email':
        return 'That rider email address is not valid.';
      case 'weak-password':
        return 'The rider password is too weak. Use at least 6 characters.';
      default:
        return error.message ?? 'We could not create the rider account.';
    }
  }

  return 'We could not create the rider account right now. Please try again.';
}

String _contentTypeForFileName(String fileName) {
  final lower = fileName.toLowerCase();
  if (lower.endsWith('.png')) {
    return 'image/png';
  }
  if (lower.endsWith('.pdf')) {
    return 'application/pdf';
  }
  return 'image/jpeg';
}
