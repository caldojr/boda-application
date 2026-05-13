import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:boda/services/system_log_service.dart';

class BusinessAccountRecord {
  const BusinessAccountRecord({
    required this.id,
    required this.businessName,
    required this.tin,
    required this.businessPhone,
    required this.location,
    required this.description,
    required this.registrationDate,
  });

  final String id;
  final String businessName;
  final String tin;
  final String businessPhone;
  final String location;
  final String description;
  final String registrationDate;
}

class RiderRecord {
  const RiderRecord({
    required this.id,
    required this.riderUid,
    required this.name,
    required this.email,
    required this.phone,
    required this.plateNumber,
    required this.dailyRepayment,
    required this.totalLoan,
    required this.contractDuration,
    required this.accountStatus,
    this.motorcycleModel = '',
    this.contractStartDate = '',
    this.experienceYears = '',
    this.completedContracts = '',
    this.lifetimeConsistencyScore = '',
    this.profilePictureUrl = '',
    this.drivingLicenseUrl = '',
    this.nidaUrl = '',
    this.identityVerified = false,
    this.disabledUntil,
  });

  final String id;
  final String riderUid;
  final String name;
  final String email;
  final String phone;
  final String plateNumber;
  final String dailyRepayment;
  final String totalLoan;
  final String contractDuration;
  final String accountStatus;
  final String motorcycleModel;
  final String contractStartDate;
  final String experienceYears;
  final String completedContracts;
  final String lifetimeConsistencyScore;
  final String profilePictureUrl;
  final String drivingLicenseUrl;
  final String nidaUrl;
  final bool identityVerified;
  final DateTime? disabledUntil;
}

class BusinessService {
  BusinessService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Future<BusinessAccountRecord> saveBusinessAccount({
    required String businessName,
    required String tin,
    required String businessPhone,
    required String location,
    required String description,
    required String registrationDate,
  }) async {
    final user = _requireUser();
    final userDoc = _firestore.collection('users').doc(user.uid);
    final cleanBusinessName = businessName.trim();
    final profile = <String, dynamic>{
      'businessName': cleanBusinessName,
      'tin': tin.trim(),
      'businessPhone': businessPhone.trim(),
      'location': location.trim(),
      'description': description.trim(),
      'registrationDate': registrationDate.trim(),
      'ownerId': user.uid,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    final businessDoc = userDoc.collection('businessAccounts').doc();
    await businessDoc.set(profile);

    await userDoc.set({
      'accountType': 'owner',
      'displayName': cleanBusinessName,
      'businessName': cleanBusinessName,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await SystemLogService.instance.log(
      action: 'save_business',
      what: 'Saved business account',
      where: 'BusinessService.saveBusinessAccount',
      metadata: {'businessId': businessDoc.id, 'businessName': cleanBusinessName},
    );

    return BusinessAccountRecord(
      id: businessDoc.id,
      businessName: cleanBusinessName,
      tin: tin.trim(),
      businessPhone: businessPhone.trim(),
      location: location.trim(),
      description: description.trim(),
      registrationDate: registrationDate.trim(),
    );
  }

  Future<void> addRider({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String plateNumber,
    required String dailyRepayment,
    required String totalLoan,
    required String contractDuration,
    String? motorcycleModel,
    String? contractStartDate,
    String? experienceYears,
    String? completedContracts,
    String? lifetimeConsistencyScore,
    String? profilePictureUrl,
    String? drivingLicenseUrl,
    String? nidaUrl,
    bool identityVerified = false,
    String? languagePreference,
  }) async {
    final owner = _requireUser();
    final riderEmail = email.trim();
    final riderName = name.trim();
    final secondaryAppName =
        'rider-creator-${DateTime.now().microsecondsSinceEpoch}';

    FirebaseApp? secondaryApp;

    try {
      secondaryApp = await Firebase.initializeApp(
        name: secondaryAppName,
        options: Firebase.app().options,
      );

      final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);
      final credential = await secondaryAuth.createUserWithEmailAndPassword(
        email: riderEmail,
        password: password,
      );

      final rider = credential.user;
      if (rider == null) {
        throw FirebaseAuthException(
          code: 'rider-not-created',
          message: 'Firebase did not return a rider account.',
        );
      }

      await _firestore.collection('users').doc(rider.uid).set({
        'accountType': 'rider',
        'accountStatus': 'active',
        'ownerId': owner.uid,
        'email': riderEmail,
        'displayName': riderName,
        'name': riderName,
        'phone': phone.trim(),
        'plateNumber': plateNumber.trim(),
        'dailyRepayment': dailyRepayment.trim(),
        'totalLoan': totalLoan.trim(),
        'contractDuration': contractDuration.trim(),
        'motorcycleModel': motorcycleModel?.trim() ?? '',
        'contractStartDate': contractStartDate?.trim() ?? '',
        'experienceYears': experienceYears?.trim() ?? '',
        'completedContracts': completedContracts?.trim() ?? '',
        'lifetimeConsistencyScore': lifetimeConsistencyScore?.trim() ?? '',
        'profilePictureUrl': profilePictureUrl?.trim() ?? '',
        'drivingLicenseUrl': drivingLicenseUrl?.trim() ?? '',
        'nidaUrl': nidaUrl?.trim() ?? '',
        'identityVerified': identityVerified,
        'languagePreference': (languagePreference?.trim().isNotEmpty ?? false)
            ? languagePreference!.trim()
            : 'en',
        'createdAt': FieldValue.serverTimestamp(),
      });

      await _firestore
          .collection('users')
          .doc(owner.uid)
          .collection('riders')
          .doc(rider.uid)
          .set({
            'riderUid': rider.uid,
            'name': riderName,
            'email': riderEmail,
            'phone': phone.trim(),
            'plateNumber': plateNumber.trim(),
            'dailyRepayment': dailyRepayment.trim(),
            'totalLoan': totalLoan.trim(),
            'contractDuration': contractDuration.trim(),
            'motorcycleModel': motorcycleModel?.trim() ?? '',
            'contractStartDate': contractStartDate?.trim() ?? '',
            'experienceYears': experienceYears?.trim() ?? '',
            'completedContracts': completedContracts?.trim() ?? '',
            'lifetimeConsistencyScore': lifetimeConsistencyScore?.trim() ?? '',
            'profilePictureUrl': profilePictureUrl?.trim() ?? '',
            'drivingLicenseUrl': drivingLicenseUrl?.trim() ?? '',
            'nidaUrl': nidaUrl?.trim() ?? '',
            'identityVerified': identityVerified,
            'languagePreference': (languagePreference?.trim().isNotEmpty ?? false)
                ? languagePreference!.trim()
                : 'en',
            'accountStatus': 'active',
            'disabledUntil': null,
            'createdAt': FieldValue.serverTimestamp(),
          });

      await secondaryAuth.signOut();
    } finally {
      await secondaryApp?.delete();
    }
    await SystemLogService.instance.log(
      action: 'create_rider',
      what: 'Owner created rider account',
      where: 'BusinessService.addRider',
      metadata: {'ownerId': owner.uid, 'riderEmail': riderEmail, 'riderName': riderName},
    );
  }

  Stream<List<RiderRecord>> riderStream() {
    final user = _requireUser();
    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('riders')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => RiderRecord(
                  id: doc.id,
                  riderUid: (doc.data()['riderUid'] as String?) ?? doc.id,
                  name: (doc.data()['name'] as String?) ?? '',
                  email: (doc.data()['email'] as String?) ?? '',
                  phone: (doc.data()['phone'] as String?) ?? '',
                  plateNumber: (doc.data()['plateNumber'] as String?) ?? '',
                  dailyRepayment:
                      (doc.data()['dailyRepayment'] as String?) ?? '',
                  totalLoan: (doc.data()['totalLoan'] as String?) ?? '',
                  contractDuration:
                      (doc.data()['contractDuration'] as String?) ?? '',
                  accountStatus:
                      (doc.data()['accountStatus'] as String?) ?? 'active',
                  motorcycleModel:
                      (doc.data()['motorcycleModel'] as String?) ?? '',
                  contractStartDate:
                      (doc.data()['contractStartDate'] as String?) ?? '',
                  experienceYears:
                      (doc.data()['experienceYears'] as String?) ?? '',
                  completedContracts:
                      (doc.data()['completedContracts'] as String?) ?? '',
                  lifetimeConsistencyScore:
                      (doc.data()['lifetimeConsistencyScore'] as String?) ?? '',
                  profilePictureUrl:
                      (doc.data()['profilePictureUrl'] as String?) ?? '',
                  drivingLicenseUrl:
                      (doc.data()['drivingLicenseUrl'] as String?) ?? '',
                  nidaUrl: (doc.data()['nidaUrl'] as String?) ?? '',
                  identityVerified:
                      (doc.data()['identityVerified'] as bool?) ?? false,
                  disabledUntil:
                      (doc.data()['disabledUntil'] as Timestamp?)?.toDate(),
                ),
              )
              .toList(),
        );
  }

  Future<void> disableRider({
    required String riderUid,
    int? durationDays,
  }) async {
    final owner = _requireUser();
    final disabledUntil = durationDays == null
        ? null
        : DateTime.now().add(Duration(days: durationDays));

    final update = <String, dynamic>{
      'accountStatus': 'disabled',
      'updatedAt': FieldValue.serverTimestamp(),
      'disabledUntil': disabledUntil == null ? null : Timestamp.fromDate(disabledUntil),
    };

    await _firestore.collection('users').doc(riderUid).set(update, SetOptions(merge: true));
    await _firestore
        .collection('users')
        .doc(owner.uid)
        .collection('riders')
        .doc(riderUid)
        .set(update, SetOptions(merge: true));
    await SystemLogService.instance.log(
      action: 'disable_rider',
      what: 'Owner disabled rider account',
      where: 'BusinessService.disableRider',
      metadata: {'ownerId': owner.uid, 'riderUid': riderUid, 'durationDays': durationDays},
    );
  }

  Future<void> enableRider({
    required String riderUid,
  }) async {
    final owner = _requireUser();
    final update = <String, dynamic>{
      'accountStatus': 'active',
      'updatedAt': FieldValue.serverTimestamp(),
      'disabledUntil': null,
    };

    await _firestore.collection('users').doc(riderUid).set(update, SetOptions(merge: true));
    await _firestore
        .collection('users')
        .doc(owner.uid)
        .collection('riders')
        .doc(riderUid)
        .set(update, SetOptions(merge: true));
    await SystemLogService.instance.log(
      action: 'enable_rider',
      what: 'Owner enabled rider account',
      where: 'BusinessService.enableRider',
      metadata: {'ownerId': owner.uid, 'riderUid': riderUid},
    );
  }

  Future<void> deleteRider({
    required String riderUid,
  }) async {
    final owner = _requireUser();

    await _firestore.collection('users').doc(riderUid).set({
      'accountStatus': 'deleted',
      'deletedAt': FieldValue.serverTimestamp(),
      'disabledUntil': null,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await _firestore
        .collection('users')
        .doc(owner.uid)
        .collection('riders')
        .doc(riderUid)
        .delete();
    await SystemLogService.instance.log(
      action: 'delete_rider',
      what: 'Owner deleted rider account',
      where: 'BusinessService.deleteRider',
      metadata: {'ownerId': owner.uid, 'riderUid': riderUid},
    );
  }

  Stream<List<BusinessAccountRecord>> businessAccountStream() {
    final user = _requireUser();
    final userDoc = _firestore.collection('users').doc(user.uid);
    return userDoc
        .collection('businessAccounts')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
          final accounts = snapshot.docs
              .map(
                (doc) => BusinessAccountRecord(
                  id: doc.id,
                  businessName: (doc.data()['businessName'] as String?) ?? '',
                  tin: (doc.data()['tin'] as String?) ?? '',
                  businessPhone: (doc.data()['businessPhone'] as String?) ?? '',
                  location: (doc.data()['location'] as String?) ?? '',
                  description: (doc.data()['description'] as String?) ?? '',
                  registrationDate:
                      (doc.data()['registrationDate'] as String?) ?? '',
                ),
              )
              .toList();

          if (accounts.isNotEmpty) {
            return accounts;
          }

          final legacySnapshot = await userDoc.get();
          final legacyData = legacySnapshot.data();
          final legacyProfile =
              legacyData?['businessProfile'] as Map<String, dynamic>?;
          if (legacyProfile == null) {
            return accounts;
          }

          return [
            BusinessAccountRecord(
              id: 'legacy-${user.uid}',
              businessName:
                  (legacyProfile['businessName'] as String?) ??
                  ((legacyData?['businessName'] as String?) ?? ''),
              tin: (legacyProfile['tin'] as String?) ?? '',
              businessPhone: (legacyProfile['businessPhone'] as String?) ?? '',
              location: (legacyProfile['location'] as String?) ?? '',
              description: (legacyProfile['description'] as String?) ?? '',
              registrationDate:
                  (legacyProfile['registrationDate'] as String?) ?? '',
            ),
          ];
        });
  }

  User _requireUser() {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'not-signed-in',
        message: 'You must be signed in to save business data.',
      );
    }
    return user;
  }
}
