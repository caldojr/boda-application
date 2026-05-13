import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';

class RiderProfileScreen extends StatefulWidget {
  const RiderProfileScreen({
    super.key,
    required this.riderName,
    this.riderUid,
  });

  final String riderName;
  final String? riderUid;

  @override
  State<RiderProfileScreen> createState() => _RiderProfileScreenState();
}

class _RiderProfileScreenState extends State<RiderProfileScreen> {
  bool _isUploadingProfilePicture = false;
  bool _isUploadingDrivingLicense = false;
  bool _isUploadingNida = false;

  Future<void> _editTextField({
    required String riderUid,
    required String title,
    required String firestoreField,
    required String initialValue,
    TextInputType keyboardType = TextInputType.text,
  }) async {
    final controller = TextEditingController(text: initialValue == '--' ? '' : initialValue);
    final value = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(title),
          content: TextField(
            controller: controller,
            keyboardType: keyboardType,
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'Enter $title',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(controller.text.trim()),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (value == null) {
      return;
    }

    try {
      await FirebaseFirestore.instance.collection('users').doc(riderUid).set({
        firestoreField: value,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$title updated successfully.')),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update $title right now.')),
      );
    }
  }

  Future<void> _updateLanguage(String riderUid, String languageCode) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(riderUid).set({
        'languagePreference': languageCode,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Language preference saved as $languageCode.')),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update language preference.')),
      );
    }
  }

  Future<void> _sendPasswordReset(String? email) async {
    if (email == null || email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No rider email is stored for password reset.')),
      );
      return;
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Password reset email sent to $email.')),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not send password reset email.')),
      );
    }
  }

  Future<void> _showDocument(String title, String? url) async {
    await showDialog<void>(
      context: context,
      builder: (context) {
        final canPreviewImage = _isImageUrl(url);
        return AlertDialog(
          title: Text(title),
          content: SizedBox(
            width: 520,
            child: url == null || url.isEmpty
                ? SelectableText('$title has not been uploaded yet.')
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (canPreviewImage)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.network(
                            url,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => Container(
                              height: 220,
                              alignment: Alignment.center,
                              color: const Color(0xFFF5FBFF),
                              child: const Text(
                                'This document could not be previewed.',
                                style: TextStyle(color: Color(0xFF5C8EAD)),
                              ),
                            ),
                          ),
                        )
                      else
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5FBFF),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.picture_as_pdf_outlined,
                                color: Color(0xFF4DA8DA),
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'This document is stored in the system. Direct preview is limited for this file type here.',
                                  style: TextStyle(
                                    color: Color(0xFF5C8EAD),
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 12),
                      const Text(
                        'Stored file link',
                        style: TextStyle(
                          color: Color(0xFF24516A),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      SelectableText(url),
                    ],
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _pickAndUploadFile({
    required String riderUid,
    required String folder,
    required String firestoreField,
    required String fileLabel,
    required ValueSetter<bool> setUploadingFlag,
  }) async {
    try {
      setState(() {
        setUploadingFlag(true);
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
        throw Exception('No file bytes available.');
      }
      final uploadBytes = Uint8List.fromList(bytes);

      final safeName = file.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final configuredBucket = Firebase.app().options.storageBucket;
      final storage = (configuredBucket == null || configuredBucket.isEmpty)
          ? FirebaseStorage.instance
          : FirebaseStorage.instanceFor(bucket: 'gs://$configuredBucket');
      final ref = storage
          .ref()
          .child('rider_uploads')
          .child(riderUid)
          .child(folder)
          .child('${DateTime.now().microsecondsSinceEpoch}_$safeName');

      final uploadTask = ref.putData(
        uploadBytes,
        SettableMetadata(contentType: _contentTypeForFileName(file.name)),
      );
      final snapshot = await uploadTask.timeout(
        const Duration(seconds: 90),
        onTimeout: () {
          throw Exception('Upload timed out. Check your connection and try again.');
        },
      );
      if (snapshot.state != TaskState.success) {
        throw Exception('Upload did not complete successfully.');
      }

      final downloadUrl = await ref.getDownloadURL().timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw Exception('Upload finished, but the file link could not be loaded.');
        },
      );
      await FirebaseFirestore.instance
          .collection('users')
          .doc(riderUid)
          .set({
            firestoreField: downloadUrl,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true))
          .timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw Exception('File uploaded, but saving the profile link took too long.');
        },
      );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$fileLabel uploaded successfully.')),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_uploadErrorMessage(fileLabel, error))),
      );
    } finally {
      if (mounted) {
        setState(() {
          setUploadingFlag(false);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authUser = FirebaseAuth.instance.currentUser;
    final targetRiderUid = widget.riderUid ?? authUser?.uid;
    final isWide = MediaQuery.of(context).size.width >= 980;

    return Scaffold(
      backgroundColor: const Color(0xFFEAF6FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFEAF6FF),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Profile',
          style: TextStyle(
            color: Color(0xFF4DA8DA),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: targetRiderUid == null
            ? const _ProfileShell(
                title: 'Rider Profile',
                subtitle:
                    'The rider profile is ready, but we could not identify the rider account yet.',
                child: _ProfileStateCard(
                  icon: Icons.person_off_outlined,
                  title: 'Rider account missing',
                  message:
                      'Profile details will appear here when the app can resolve the rider account.',
                ),
              )
            : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(targetRiderUid)
                    .snapshots(),
                builder: (context, riderSnapshot) {
                  if (riderSnapshot.hasError) {
                    return const _ProfileShell(
                      title: 'Rider Profile',
                      subtitle:
                          'We could not load this rider profile from the database right now.',
                      child: _ProfileStateCard(
                        icon: Icons.error_outline,
                        title: 'Profile unavailable',
                        message:
                            'Try again when the rider record and owner record are available.',
                      ),
                    );
                  }

                  if (!riderSnapshot.hasData) {
                    return const _ProfileShell(
                      title: 'Rider Profile',
                      subtitle:
                          'We are preparing the rider identity, vehicle, and professional summary.',
                      child: _ProfileStateCard(
                        icon: Icons.hourglass_top_rounded,
                        title: 'Loading profile',
                        message:
                            'Checking rider identity, account setup, and linked owner data.',
                      ),
                    );
                  }

                  final riderDoc = riderSnapshot.data!;
                  if (!riderDoc.exists) {
                    return const _ProfileShell(
                      title: 'Rider Profile',
                      subtitle:
                          'No rider profile document was found yet, so placeholders are being kept visible.',
                      child: _ProfileStateCard(
                        icon: Icons.person_search_outlined,
                        title: 'No rider profile yet',
                        message:
                            'As soon as the rider profile document is saved, this page will use the stored values automatically.',
                      ),
                    );
                  }

                  final riderData = riderDoc.data() ?? <String, dynamic>{};
                  final ownerId = (riderData['ownerId'] as String?)?.trim();
                  final isSelfView = authUser?.uid == targetRiderUid;

                  Widget buildLoaded(RiderProfileData profile) {
                    return _ProfileShell(
                      title: '${profile.fullName} Profile',
                      subtitle:
                          'Owner-entered rider details appear automatically, while the rider can keep documents and personal identity assets up to date.',
                      child: _ProfileContent(
                        profile: profile,
                        riderUid: targetRiderUid,
                        isWide: isWide,
                        isSelfView: isSelfView,
                        isUploadingProfilePicture: _isUploadingProfilePicture,
                        isUploadingDrivingLicense: _isUploadingDrivingLicense,
                        isUploadingNida: _isUploadingNida,
                        onUploadProfilePicture: () => _pickAndUploadFile(
                          riderUid: targetRiderUid,
                          folder: 'profile_pictures',
                          firestoreField: 'profilePictureUrl',
                          fileLabel: 'Profile picture',
                          setUploadingFlag: (value) => _isUploadingProfilePicture = value,
                        ),
                        onUploadDrivingLicense: () => _pickAndUploadFile(
                          riderUid: targetRiderUid,
                          folder: 'driving_licenses',
                          firestoreField: 'drivingLicenseUrl',
                          fileLabel: 'Driving license',
                          setUploadingFlag: (value) => _isUploadingDrivingLicense = value,
                        ),
                        onUploadNida: () => _pickAndUploadFile(
                          riderUid: targetRiderUid,
                          folder: 'nida_documents',
                          firestoreField: 'nidaUrl',
                          fileLabel: 'NIDA document',
                          setUploadingFlag: (value) => _isUploadingNida = value,
                        ),
                        onUpdateLanguage: (code) => _updateLanguage(targetRiderUid, code),
                        onSendPasswordReset: () => _sendPasswordReset(profile.email),
                        onShowDocument: _showDocument,
                        onEditFullName: () => _editTextField(
                          riderUid: targetRiderUid,
                          title: 'Full Name',
                          firestoreField: 'name',
                          initialValue: profile.fullName,
                        ),
                        onEditPhone: () => _editTextField(
                          riderUid: targetRiderUid,
                          title: 'Phone Number',
                          firestoreField: 'phone',
                          initialValue: profile.phoneNumberLabel,
                          keyboardType: TextInputType.phone,
                        ),
                        onEditMotorcycleModel: () => _editTextField(
                          riderUid: targetRiderUid,
                          title: 'Motorcycle Model',
                          firestoreField: 'motorcycleModel',
                          initialValue: profile.motorcycleModelLabel,
                        ),
                        onEditExperienceYears: () => _editTextField(
                          riderUid: targetRiderUid,
                          title: 'Years of Experience',
                          firestoreField: 'experienceYears',
                          initialValue: profile.experienceYearsRaw,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        ),
                      ),
                    );
                  }

                  if (ownerId == null || ownerId.isEmpty) {
                    return buildLoaded(
                      RiderProfileData.fromSources(
                        riderUid: targetRiderUid,
                        fallbackName: widget.riderName,
                        riderData: riderData,
                      ),
                    );
                  }

                  return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .doc(ownerId)
                        .snapshots(),
                    builder: (context, ownerSnapshot) {
                      return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: FirebaseFirestore.instance
                            .collection('users')
                            .doc(ownerId)
                            .collection('businessAccounts')
                            .orderBy('createdAt', descending: true)
                            .limit(1)
                            .snapshots(),
                        builder: (context, businessSnapshot) {
                          final ownerData =
                              ownerSnapshot.data?.data() ?? <String, dynamic>{};
                          final businessData =
                              businessSnapshot.data?.docs.isNotEmpty == true
                                  ? businessSnapshot.data!.docs.first.data()
                                  : <String, dynamic>{};

                          return buildLoaded(
                            RiderProfileData.fromSources(
                              riderUid: targetRiderUid,
                              fallbackName: widget.riderName,
                              riderData: riderData,
                              ownerData: ownerData,
                              businessData: businessData,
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

class _ProfileShell extends StatelessWidget {
  const _ProfileShell({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 980;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isWide ? 1180 : 920),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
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
                Center(
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF4DA8DA),
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Center(
                  child: Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF6EBBE5),
                      fontSize: 15,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileContent extends StatelessWidget {
  const _ProfileContent({
    required this.profile,
    required this.riderUid,
    required this.isWide,
    required this.isSelfView,
    required this.isUploadingProfilePicture,
    required this.isUploadingDrivingLicense,
    required this.isUploadingNida,
    required this.onUploadProfilePicture,
    required this.onUploadDrivingLicense,
    required this.onUploadNida,
    required this.onUpdateLanguage,
    required this.onSendPasswordReset,
    required this.onShowDocument,
    required this.onEditFullName,
    required this.onEditPhone,
    required this.onEditMotorcycleModel,
    required this.onEditExperienceYears,
  });

  final RiderProfileData profile;
  final String riderUid;
  final bool isWide;
  final bool isSelfView;
  final bool isUploadingProfilePicture;
  final bool isUploadingDrivingLicense;
  final bool isUploadingNida;
  final VoidCallback onUploadProfilePicture;
  final VoidCallback onUploadDrivingLicense;
  final VoidCallback onUploadNida;
  final ValueChanged<String> onUpdateLanguage;
  final VoidCallback onSendPasswordReset;
  final Future<void> Function(String title, String? url) onShowDocument;
  final VoidCallback onEditFullName;
  final VoidCallback onEditPhone;
  final VoidCallback onEditMotorcycleModel;
  final VoidCallback onEditExperienceYears;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _ProfileHero(
          profile: profile,
          isSelfView: isSelfView,
          isUploadingProfilePicture: isUploadingProfilePicture,
          onUploadProfilePicture: onUploadProfilePicture,
        ),
        const SizedBox(height: 20),
        _ProfileQuickMetrics(profile: profile),
        const SizedBox(height: 20),
        isWide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 6,
                    child: _IdentitySection(
                      profile: profile,
                      isSelfView: isSelfView,
                      onEditFullName: onEditFullName,
                      onEditPhone: onEditPhone,
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    flex: 4,
                    child: _VehicleSection(
                      profile: profile,
                      isSelfView: isSelfView,
                      onEditMotorcycleModel: onEditMotorcycleModel,
                    ),
                  ),
                ],
              )
            : Column(
                children: [
                  _IdentitySection(
                    profile: profile,
                    isSelfView: isSelfView,
                    onEditFullName: onEditFullName,
                    onEditPhone: onEditPhone,
                  ),
                  const SizedBox(height: 20),
                  _VehicleSection(
                    profile: profile,
                    isSelfView: isSelfView,
                    onEditMotorcycleModel: onEditMotorcycleModel,
                  ),
                ],
              ),
        const SizedBox(height: 20),
        _PerformanceSection(
          profile: profile,
          isSelfView: isSelfView,
          onEditExperienceYears: onEditExperienceYears,
        ),
        const SizedBox(height: 20),
        _DocumentsSection(
          profile: profile,
          isSelfView: isSelfView,
          isUploadingDrivingLicense: isUploadingDrivingLicense,
          isUploadingNida: isUploadingNida,
          onUploadDrivingLicense: onUploadDrivingLicense,
          onUploadNida: onUploadNida,
          onShowDocument: onShowDocument,
        ),
        const SizedBox(height: 20),
        _SettingsSection(
          profile: profile,
          riderUid: riderUid,
          isSelfView: isSelfView,
          onUpdateLanguage: onUpdateLanguage,
          onSendPasswordReset: onSendPasswordReset,
        ),
      ],
    );
  }
}

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({
    required this.profile,
    required this.isSelfView,
    required this.isUploadingProfilePicture,
    required this.onUploadProfilePicture,
  });

  final RiderProfileData profile;
  final bool isSelfView;
  final bool isUploadingProfilePicture;
  final VoidCallback onUploadProfilePicture;

  @override
  Widget build(BuildContext context) {
    final avatar = _withCacheBuster(
      profile.profilePictureUrl,
      profile.updatedAtVersion,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF7CC8F3),
            Color(0xFF4DA8DA),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked = constraints.maxWidth < 760;
          final pictureStack = Column(
            crossAxisAlignment: stacked ? CrossAxisAlignment.start : CrossAxisAlignment.center,
            children: [
              Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.18),
                ),
                clipBehavior: Clip.antiAlias,
                child: avatar == null
                    ? const Icon(
                        Icons.person_outline,
                        color: Colors.white,
                        size: 42,
                      )
                    : Image.network(
                        avatar,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.person_outline,
                          color: Colors.white,
                          size: 42,
                        ),
                      ),
              ),
              const SizedBox(height: 14),
              if (isSelfView)
                OutlinedButton.icon(
                  onPressed: isUploadingProfilePicture ? null : onUploadProfilePicture,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white),
                  ),
                  icon: isUploadingProfilePicture
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.add_a_photo_outlined),
                  label: Text(
                    avatar == null ? 'Upload Photo' : 'Update Photo',
                  ),
                ),
            ],
          );

          final summary = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                profile.fullName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                profile.riderCodeLabel,
                style: const TextStyle(
                  color: Color(0xFFEAF6FF),
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                profile.profileSummary,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _HeroChip(
                    label: profile.phoneNumberLabel,
                    icon: Icons.phone_outlined,
                  ),
                  _HeroChip(
                    label: profile.ownerNameLabel,
                    icon: Icons.business_outlined,
                  ),
                  _HeroChip(
                    label: profile.verificationLabel,
                    icon: profile.isVerified
                        ? Icons.verified
                        : Icons.verified_outlined,
                  ),
                ],
              ),
            ],
          );

          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                pictureStack,
                const SizedBox(height: 18),
                summary,
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              pictureStack,
              const SizedBox(width: 24),
              Expanded(child: summary),
            ],
          );
        },
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({
    required this.label,
    required this.icon,
  });

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 16),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileQuickMetrics extends StatelessWidget {
  const _ProfileQuickMetrics({
    required this.profile,
  });

  final RiderProfileData profile;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        _MetricTile(
          title: 'Experience',
          value: profile.experienceYearsLabel,
          subtitle: 'Years in the bodaboda industry',
          accent: const Color(0xFF2F9E6D),
        ),
        _MetricTile(
          title: 'Consistency',
          value: profile.lifetimeConsistencyScoreLabel,
          subtitle: 'Lifetime repayment performance',
          accent: const Color(0xFF4DA8DA),
        ),
        _MetricTile(
          title: 'Contracts',
          value: profile.completedContractsLabel,
          subtitle: 'Motorcycles fully completed',
          accent: const Color(0xFFF39C12),
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.accent,
  });

  final String title;
  final String value;
  final String subtitle;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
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
              color: Color(0xFF7AAFCB),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: accent,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: const TextStyle(
              color: Color(0xFF5C8EAD),
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _IdentitySection extends StatelessWidget {
  const _IdentitySection({
    required this.profile,
    required this.isSelfView,
    required this.onEditFullName,
    required this.onEditPhone,
  });

  final RiderProfileData profile;
  final bool isSelfView;
  final VoidCallback onEditFullName;
  final VoidCallback onEditPhone;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Identity & Personal Details',
      subtitle:
          'This section works as the rider identity card inside the system and can be shown to lenders.',
      child: Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          _InfoCard(
            title: 'Full Name',
            value: profile.fullName,
            subtitle: 'Official rider name from the account record.',
            icon: Icons.person_outline,
            actionLabel: isSelfView ? 'Edit' : null,
            onAction: isSelfView ? onEditFullName : null,
          ),
          _InfoCard(
            title: 'Unique ID / Rider Code',
            value: profile.riderCodeLabel,
            subtitle: profile.riderCodeHint,
            icon: Icons.badge_outlined,
          ),
          _InfoCard(
            title: 'Phone Number',
            value: profile.phoneNumberLabel,
            subtitle: 'Primary contact and rider login credential.',
            icon: Icons.phone_outlined,
            actionLabel: isSelfView ? 'Edit' : null,
            onAction: isSelfView ? onEditPhone : null,
          ),
          _InfoCard(
            title: 'Verified Status',
            value: profile.verificationLabel,
            subtitle: profile.verificationHint,
            icon: Icons.verified_user_outlined,
            accent: profile.isVerified
                ? const Color(0xFF2F9E6D)
                : const Color(0xFFF39C12),
          ),
        ],
      ),
    );
  }
}

class _VehicleSection extends StatelessWidget {
  const _VehicleSection({
    required this.profile,
    required this.isSelfView,
    required this.onEditMotorcycleModel,
  });

  final RiderProfileData profile;
  final bool isSelfView;
  final VoidCallback onEditMotorcycleModel;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Vehicle & Asset Information',
      subtitle:
          'This links the rider to the motorcycle and contract being repaid.',
      child: Column(
        children: [
          _DetailRow(
            label: 'Motorcycle Model',
            value: profile.motorcycleModelLabel,
            actionLabel: isSelfView ? 'Edit' : null,
            onAction: isSelfView ? onEditMotorcycleModel : null,
          ),
          _DetailRow(
            label: 'Registration Number (Plaka)',
            value: profile.registrationNumberLabel,
          ),
          _DetailRow(
            label: 'Contract Start Date',
            value: profile.contractStartDateLabel,
          ),
          _DetailRow(
            label: 'Owner / Company',
            value: profile.ownerNameLabel,
            isLast: true,
          ),
        ],
      ),
    );
  }
}

class _PerformanceSection extends StatelessWidget {
  const _PerformanceSection({
    required this.profile,
    required this.isSelfView,
    required this.onEditExperienceYears,
  });

  final RiderProfileData profile;
  final bool isSelfView;
  final VoidCallback onEditExperienceYears;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Professional Performance Summary',
      subtitle:
          'This is the rider professional resume and long-term performance view.',
      child: Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          _PerformanceCard(
            title: 'Total Years of Experience',
            value: profile.experienceYearsLabel,
            subtitle: 'Experience in the bodaboda industry.',
            icon: Icons.timeline_outlined,
            actionLabel: isSelfView ? 'Edit' : null,
            onAction: isSelfView ? onEditExperienceYears : null,
          ),
          _PerformanceCard(
            title: 'Lifetime Consistency Score',
            value: profile.lifetimeConsistencyScoreLabel,
            subtitle: profile.lifetimeConsistencyHint,
            icon: Icons.pie_chart_outline,
          ),
          _PerformanceCard(
            title: 'Completed Contracts',
            value: profile.completedContractsLabel,
            subtitle: 'Motorcycles fully paid off in past contracts.',
            icon: Icons.workspace_premium_outlined,
          ),
        ],
      ),
    );
  }
}

class _PerformanceCard extends StatelessWidget {
  const _PerformanceCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 300,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF5FBFF),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: const Color(0xFF4DA8DA)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF7AAFCB),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: onAction,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(actionLabel!),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  value,
                  style: const TextStyle(
                    color: Color(0xFF24516A),
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFF5C8EAD),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DocumentsSection extends StatelessWidget {
  const _DocumentsSection({
    required this.profile,
    required this.isSelfView,
    required this.isUploadingDrivingLicense,
    required this.isUploadingNida,
    required this.onUploadDrivingLicense,
    required this.onUploadNida,
    required this.onShowDocument,
  });

  final RiderProfileData profile;
  final bool isSelfView;
  final bool isUploadingDrivingLicense;
  final bool isUploadingNida;
  final VoidCallback onUploadDrivingLicense;
  final VoidCallback onUploadNida;
  final Future<void> Function(String title, String? url) onShowDocument;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Digital Documents',
      subtitle:
          'This section keeps the rider documents visible and easy to maintain.',
      child: Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          _DocumentCard(
            title: 'Driving License',
            status: profile.drivingLicenseUrl == null ? 'Missing' : 'Uploaded',
            hint: profile.drivingLicenseUrl == null
                ? 'Upload the rider driving license to complete the profile.'
                : 'View the current driving license document stored for the rider.',
            icon: Icons.badge_outlined,
            previewUrl: _withCacheBuster(
              profile.drivingLicenseUrl,
              profile.updatedAtVersion,
            ),
            actionLabel: profile.drivingLicenseUrl == null ? 'Upload' : 'View',
            onPrimaryAction: profile.drivingLicenseUrl == null
                ? (isSelfView ? onUploadDrivingLicense : null)
                : () => onShowDocument('Driving License', profile.drivingLicenseUrl),
            secondaryLabel: profile.drivingLicenseUrl == null || !isSelfView
                ? null
                : 'Replace',
            onSecondaryAction: profile.drivingLicenseUrl == null || !isSelfView
                ? null
                : onUploadDrivingLicense,
            isBusy: isUploadingDrivingLicense,
          ),
          _DocumentCard(
            title: 'NIDA / National ID',
            status: profile.nidaUrl == null ? 'Missing' : 'Uploaded',
            hint: profile.nidaUrl == null
                ? 'Upload a NIDA or national ID document to complete the profile.'
                : 'View the current NIDA document stored for the rider.',
            icon: Icons.credit_card_outlined,
            previewUrl: _withCacheBuster(
              profile.nidaUrl,
              profile.updatedAtVersion,
            ),
            actionLabel: profile.nidaUrl == null ? 'Upload' : 'View',
            onPrimaryAction: profile.nidaUrl == null
                ? (isSelfView ? onUploadNida : null)
                : () => onShowDocument('NIDA / National ID', profile.nidaUrl),
            secondaryLabel:
                profile.nidaUrl == null || !isSelfView ? null : 'Replace',
            onSecondaryAction:
                profile.nidaUrl == null || !isSelfView ? null : onUploadNida,
            isBusy: isUploadingNida,
          ),
        ],
      ),
    );
  }
}

class _DocumentCard extends StatelessWidget {
  const _DocumentCard({
    required this.title,
    required this.status,
    required this.hint,
    required this.icon,
    required this.previewUrl,
    required this.actionLabel,
    required this.onPrimaryAction,
    this.secondaryLabel,
    this.onSecondaryAction,
    this.isBusy = false,
  });

  final String title;
  final String status;
  final String hint;
  final IconData icon;
  final String? previewUrl;
  final String actionLabel;
  final VoidCallback? onPrimaryAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondaryAction;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 320,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF5FBFF),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: const Color(0xFF4DA8DA)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Color(0xFF24516A),
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      status,
                      style: TextStyle(
                        color: status == 'Uploaded'
                            ? const Color(0xFF2F9E6D)
                            : const Color(0xFFF39C12),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            hint,
            style: const TextStyle(
              color: Color(0xFF5C8EAD),
              fontSize: 14,
              height: 1.5,
            ),
          ),
          if (previewUrl != null) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: _isImageUrl(previewUrl)
                  ? Image.network(
                      previewUrl!,
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _DocumentPreviewPlaceholder(
                        icon: icon,
                        title: '$title preview unavailable',
                      ),
                    )
                  : _DocumentPreviewPlaceholder(
                      icon: Icons.picture_as_pdf_outlined,
                      title: '$title stored in system',
                    ),
            ),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: isBusy ? null : onPrimaryAction,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF4DA8DA),
                  foregroundColor: Colors.white,
                ),
                icon: isBusy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(actionLabel == 'View'
                        ? Icons.visibility_outlined
                        : Icons.upload_file_outlined),
                label: Text(actionLabel),
              ),
              if (secondaryLabel != null)
                OutlinedButton.icon(
                  onPressed: isBusy ? null : onSecondaryAction,
                  icon: const Icon(Icons.sync_outlined),
                  label: Text(secondaryLabel!),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DocumentPreviewPlaceholder extends StatelessWidget {
  const _DocumentPreviewPlaceholder({
    required this.icon,
    required this.title,
  });

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 140,
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: const Color(0xFF4DA8DA), size: 34),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF5C8EAD),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.profile,
    required this.riderUid,
    required this.isSelfView,
    required this.onUpdateLanguage,
    required this.onSendPasswordReset,
  });

  final RiderProfileData profile;
  final String riderUid;
  final bool isSelfView;
  final ValueChanged<String> onUpdateLanguage;
  final VoidCallback onSendPasswordReset;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Settings & Security',
      subtitle:
          'Language preference, account protection, and rider access controls are managed here.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _PreferenceCard(
                title: 'Language Preference',
                subtitle: 'Toggle between English and Swahili.',
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    ChoiceChip(
                      label: const Text('English'),
                      selected: profile.languageCode == 'en',
                      onSelected:
                          isSelfView ? (_) => onUpdateLanguage('en') : null,
                    ),
                    ChoiceChip(
                      label: const Text('Swahili'),
                      selected: profile.languageCode == 'sw',
                      onSelected:
                          isSelfView ? (_) => onUpdateLanguage('sw') : null,
                    ),
                  ],
                ),
              ),
              _PreferenceCard(
                title: 'Account Security',
                subtitle: 'Password reset is available for the signed-in rider.',
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    OutlinedButton.icon(
                      onPressed: isSelfView ? onSendPasswordReset : null,
                      icon: const Icon(Icons.lock_reset_outlined),
                      label: const Text('Change Password / PIN'),
                    ),
                    FilledButton.icon(
                      onPressed: () async {
                        await FirebaseAuth.instance.signOut();
                        if (!context.mounted) {
                          return;
                        }
                        Navigator.of(context).popUntil((route) => route.isFirst);
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF4DA8DA),
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.logout_outlined),
                      label: const Text('Logout'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            isSelfView
                ? 'This profile is interactive because the signed-in rider is viewing their own account.'
                : 'This is a view-only profile preview because a different user is signed in.',
            style: const TextStyle(
              color: Color(0xFF5C8EAD),
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _PreferenceCard extends StatelessWidget {
  const _PreferenceCard({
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
      width: 360,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF5FBFF),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF24516A),
              fontSize: 16,
              fontWeight: FontWeight.w700,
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
          const SizedBox(height: 14),
          child,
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

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    this.accent = const Color(0xFF4DA8DA),
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 250,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF5FBFF),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white,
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
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 6),
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(actionLabel!),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF24516A),
              fontSize: 20,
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

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.isLast = false,
    this.actionLabel,
    this.onAction,
  });

  final String label;
  final String value;
  final bool isLast;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
      margin: EdgeInsets.only(bottom: isLast ? 0 : 14),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(
                bottom: BorderSide(color: Color(0xFFD8EEF9)),
              ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF7AAFCB),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: onAction,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(actionLabel!),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Color(0xFF24516A),
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileStateCard extends StatelessWidget {
  const _ProfileStateCard({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: const Color(0xFFF5FBFF),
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

String _uploadErrorMessage(String fileLabel, Object error) {
  if (error is FirebaseException) {
    final code = error.code.toLowerCase();
    if (code.contains('unauthorized') || code.contains('permission')) {
      return 'You do not have permission to upload $fileLabel yet. Check Firebase Storage rules.';
    }
    if (code.contains('canceled')) {
      return '$fileLabel upload was canceled.';
    }
    if (code.contains('network')) {
      return 'Network error while uploading $fileLabel. Please try again.';
    }
    return error.message?.trim().isNotEmpty == true
        ? error.message!.trim()
        : 'Could not upload $fileLabel right now.';
  }

  final message = error.toString().replaceFirst('Exception: ', '').trim();
  if (message.isEmpty) {
    return 'Could not upload $fileLabel right now.';
  }
  return message;
}

class RiderProfileData {
  const RiderProfileData({
    required this.fullName,
    required this.email,
    required this.profilePictureUrl,
    required this.riderCodeLabel,
    required this.riderCodeHint,
    required this.phoneNumberLabel,
    required this.isVerified,
    required this.verificationLabel,
    required this.verificationHint,
    required this.motorcycleModelLabel,
    required this.registrationNumberLabel,
    required this.contractStartDateLabel,
    required this.ownerNameLabel,
    required this.experienceYearsLabel,
    required this.experienceYearsRaw,
    required this.lifetimeConsistencyScoreLabel,
    required this.lifetimeConsistencyHint,
    required this.completedContractsLabel,
    required this.languageCode,
    required this.drivingLicenseUrl,
    required this.nidaUrl,
    required this.profileSummary,
    required this.updatedAtVersion,
  });

  final String fullName;
  final String? email;
  final String? profilePictureUrl;
  final String riderCodeLabel;
  final String riderCodeHint;
  final String phoneNumberLabel;
  final bool isVerified;
  final String verificationLabel;
  final String verificationHint;
  final String motorcycleModelLabel;
  final String registrationNumberLabel;
  final String contractStartDateLabel;
  final String ownerNameLabel;
  final String experienceYearsLabel;
  final String experienceYearsRaw;
  final String lifetimeConsistencyScoreLabel;
  final String lifetimeConsistencyHint;
  final String completedContractsLabel;
  final String languageCode;
  final String? drivingLicenseUrl;
  final String? nidaUrl;
  final String profileSummary;
  final int updatedAtVersion;

  factory RiderProfileData.fromSources({
    required String riderUid,
    required String fallbackName,
    required Map<String, dynamic> riderData,
    Map<String, dynamic>? ownerData,
    Map<String, dynamic>? businessData,
  }) {
    final riderCode = _readString(
      riderData,
      const ['riderCode', 'uniqueId', 'riderId'],
    );
    final riderCodeLabel =
        riderCode ?? 'BLRMS-${riderUid.substring(0, _min(4, riderUid.length)).toUpperCase()}';
    final contractStart = _readDate(
      riderData,
      const ['contractStartDate', 'createdAt'],
    );
    final verified =
        _readBool(riderData, const ['identityVerified', 'verified']) ?? false;
    final ownerName = _readString(
          businessData ?? const <String, dynamic>{},
          const ['businessName'],
        ) ??
        _readString(
          ownerData ?? const <String, dynamic>{},
          const ['businessName', 'displayName', 'name'],
        );
    final experienceYears = _readNumber(
      riderData,
      const ['experienceYears', 'yearsExperience', 'totalYearsExperience'],
    );
    final lifetimeConsistency = _readNumber(
      riderData,
      const ['lifetimeConsistencyScore', 'consistencyScore', 'repaymentConsistency'],
    );
    final completedContracts = _readNumber(
      riderData,
      const ['completedContracts', 'totalCompletedContracts', 'contractsCompleted'],
    );
    final bikeModel = _readString(
          riderData,
          const ['motorcycleModel', 'bikeModel', 'vehicleModel'],
        ) ??
        '--';
    final companyName = ownerName ?? '--';
    final updatedAt = _readDate(riderData, const ['updatedAt']);

    return RiderProfileData(
      fullName: _readString(riderData, const ['name', 'displayName']) ?? fallbackName,
      email: _readString(riderData, const ['email']),
      profilePictureUrl: _readString(
        riderData,
        const ['profilePictureUrl', 'photoUrl', 'photoURL', 'avatarUrl'],
      ),
      riderCodeLabel: riderCodeLabel,
      riderCodeHint: riderCode == null
          ? 'Generated from the rider account id because no explicit rider code is stored yet.'
          : 'Stored rider code from the database.',
      phoneNumberLabel: _readString(riderData, const ['phone', 'phoneNumber']) ?? '--',
      isVerified: verified,
      verificationLabel: verified ? 'Verified by Owner' : 'Verification Pending',
      verificationHint: verified
          ? 'Owner verification has been recorded on the rider account.'
          : 'Identity documents can be marked verified when the owner confirms them.',
      motorcycleModelLabel: bikeModel,
      registrationNumberLabel:
          _readString(riderData, const ['plateNumber', 'registrationNumber']) ?? '--',
      contractStartDateLabel: contractStart == null ? '--' : _formatDate(contractStart),
      ownerNameLabel: companyName,
      experienceYearsLabel: experienceYears == null
          ? '--'
          : '${experienceYears.toStringAsFixed(experienceYears.truncateToDouble() == experienceYears ? 0 : 1)} years',
      experienceYearsRaw: experienceYears == null ? '' : experienceYears.toString(),
      lifetimeConsistencyScoreLabel:
          lifetimeConsistency == null ? '--' : '${lifetimeConsistency.round()}%',
      lifetimeConsistencyHint: lifetimeConsistency == null
          ? 'Lifetime score will appear here when long-term performance data is stored.'
          : 'Average rider performance across all contracts.',
      completedContractsLabel:
          completedContracts == null ? '--' : completedContracts.round().toString(),
      languageCode: _readString(
            riderData,
            const ['languagePreference', 'languageCode'],
          ) ??
          'en',
      drivingLicenseUrl: _readString(
        riderData,
        const ['drivingLicenseUrl', 'licenseUrl', 'drivingLicenceUrl'],
      ),
      nidaUrl: _readString(
        riderData,
        const ['nidaUrl', 'nationalIdUrl', 'nidaDocumentUrl'],
      ),
      profileSummary:
          'Riding under $companyName with $bikeModel. This profile combines owner-provided account setup with rider-managed documents and identity assets.',
      updatedAtVersion: updatedAt?.millisecondsSinceEpoch ?? 0,
    );
  }
}

String? _readString(Map<String, dynamic> data, List<String> keys) {
  for (final key in keys) {
    final value = data[key];
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
  }
  return null;
}

bool? _readBool(Map<String, dynamic> data, List<String> keys) {
  for (final key in keys) {
    final value = data[key];
    if (value is bool) {
      return value;
    }
  }
  return null;
}

double? _readNumber(Map<String, dynamic> data, List<String> keys) {
  for (final key in keys) {
    final value = data[key];
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      final cleaned = value.replaceAll(RegExp(r'[^0-9.-]'), '');
      if (cleaned.isNotEmpty) {
        final parsed = double.tryParse(cleaned);
        if (parsed != null) {
          return parsed;
        }
      }
    }
  }
  return null;
}

DateTime? _readDate(Map<String, dynamic> data, List<String> keys) {
  for (final key in keys) {
    final value = data[key];
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is DateTime) {
      return value;
    }
    if (value is String && value.trim().isNotEmpty) {
      final parsed = DateTime.tryParse(value.trim());
      if (parsed != null) {
        return parsed;
      }
    }
  }
  return null;
}

int _min(int a, int b) => a < b ? a : b;

String _formatDate(DateTime value) {
  const monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${value.day} ${monthNames[value.month - 1]} ${value.year}';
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

bool _isImageUrl(String? url) {
  if (url == null || url.trim().isEmpty) {
    return false;
  }
  final lower = url.toLowerCase();
  return lower.contains('.png') ||
      lower.contains('.jpg') ||
      lower.contains('.jpeg') ||
      lower.contains('image');
}

String? _withCacheBuster(String? url, int version) {
  if (url == null || url.trim().isEmpty) {
    return null;
  }
  final separator = url.contains('?') ? '&' : '?';
  return '$url${separator}v=$version';
}
