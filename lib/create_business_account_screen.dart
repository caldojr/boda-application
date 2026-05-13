import 'package:boda/dashboard_screen.dart';
import 'package:boda/ui/app_feedback_dialog.dart';
import 'package:flutter/material.dart';

import 'services/business_service.dart';

class CreateBusinessAccountScreen extends StatefulWidget {
  const CreateBusinessAccountScreen({super.key});

  @override
  State<CreateBusinessAccountScreen> createState() =>
      _CreateBusinessAccountScreenState();
}

class _CreateBusinessAccountScreenState
    extends State<CreateBusinessAccountScreen> {
  final BusinessService _businessService = BusinessService();
  final _formKey = GlobalKey<FormState>();
  final _businessNameController = TextEditingController();
  final _tinController = TextEditingController();
  final _businessPhoneController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _registrationDateController = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _businessNameController.dispose();
    _tinController.dispose();
    _businessPhoneController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    _registrationDateController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isSaving = true;
    });

    try {
      final businessAccount = await _businessService.saveBusinessAccount(
        businessName: _businessNameController.text,
        tin: _tinController.text,
        businessPhone: _businessPhoneController.text,
        location: _locationController.text,
        description: _descriptionController.text,
        registrationDate: _registrationDateController.text,
      );

      if (!mounted) {
        return;
      }

      await showAppFeedbackDialog(
        context: context,
        title: 'Business Account Created',
        message:
            'The business account was created successfully. You can now continue to the dashboard.',
        type: FeedbackDialogType.success,
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (context) => DashboardScreen(
            businessAccount: businessAccount,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      await showAppFeedbackDialog(
        context: context,
        title: 'Business Account Failed',
        message:
            'We could not save the business account right now. Please check the details and try again.',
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
          'Create Business Account',
          style: TextStyle(
            color: Color(0xFF4DA8DA),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: screenWidth >= 1400 ? 1120 : 920,
              ),
              child: Container(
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
                      const Center(
                        child: Text(
                          'Business Registration',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF4DA8DA),
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Center(
                        child: Text(
                          'Fill in the professional and loan-related details for your business account.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF6EBBE5),
                            fontSize: 15,
                            height: 1.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      _buildSectionTitle('1. Business Registration Fields'),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _businessNameController,
                        decoration: const InputDecoration(
                          labelText: 'Business / Company Name',
                          hintText: 'Enter the registered business name',
                          prefixIcon: Icon(Icons.business_outlined),
                        ),
                        validator: requiredValidator(
                          'Enter the business or company name.',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _tinController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Business TIN',
                          hintText: 'Enter taxpayer identification number',
                          prefixIcon: Icon(Icons.numbers_outlined),
                        ),
                        validator: requiredValidator('Enter the business TIN.'),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _businessPhoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Business Phone Number',
                          hintText: '+255712345678',
                          prefixIcon: Icon(Icons.phone_in_talk_outlined),
                        ),
                        validator: validateTanzanianPhone,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _locationController,
                        decoration: const InputDecoration(
                          labelText: 'Physical Address / Location',
                          hintText: 'e.g. Dar es Salaam, Kinondoni',
                          prefixIcon: Icon(Icons.location_on_outlined),
                        ),
                        validator: requiredValidator(
                          'Enter the region and district.',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Business Description',
                          hintText:
                              'e.g. NAAC Tech - Software & AI Automation Services',
                          prefixIcon: Icon(Icons.description_outlined),
                        ),
                        validator: requiredValidator(
                          'Enter a short business description.',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _registrationDateController,
                        decoration: const InputDecoration(
                          labelText: 'Registration Date',
                          hintText: 'YYYY-MM-DD',
                          prefixIcon: Icon(Icons.calendar_month_outlined),
                        ),
                        validator: requiredValidator(
                          'Enter the registration date.',
                        ),
                      ),
                      const SizedBox(height: 26),
                      Center(
                        child: FilledButton.icon(
                          onPressed: _isSaving ? null : _submitForm,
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
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.check_circle_outline),
                          label: Text(
                            _isSaving
                                ? 'Saving Business Account...'
                                : 'Save Business Account',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: Color(0xFF4DA8DA),
        fontSize: 18,
        fontWeight: FontWeight.w700,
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
