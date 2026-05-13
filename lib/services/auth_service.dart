import 'package:boda/services/system_log_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthUserProfile {
  const AuthUserProfile({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.accountType,
    required this.adminRole,
  });

  final String uid;
  final String email;
  final String displayName;
  final String accountType;
  final String adminRole;
}

class AuthService {
  AuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Future<AuthUserProfile> signIn({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    await SystemLogService.instance.log(
      action: 'sign_in',
      what: 'User signed in',
      how: 'email/password',
      metadata: {'email': email.trim()},
    );

    return _loadProfile(credential.user);
  }

  Future<void> register({
    required String email,
    required String password,
    required String businessName,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-created',
        message: 'Firebase did not return a user for this registration.',
      );
    }

    final cleanBusinessName = businessName.trim();
    await _firestore.collection('users').doc(user.uid).set({
      'accountType': 'owner',
      'email': user.email ?? email.trim(),
      'displayName':
          cleanBusinessName.isEmpty ? 'Business Name' : cleanBusinessName,
      'businessName': cleanBusinessName,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await _auth.signOut();
    await SystemLogService.instance.log(
      action: 'register',
      what: 'User registered an account',
      how: 'email/password',
      metadata: {'email': email.trim(), 'businessName': businessName},
    );
  }

  Future<AuthUserProfile> _loadProfile(User? user) async {
    if (user == null) {
      throw FirebaseAuthException(
        code: 'missing-user',
        message: 'Firebase did not return a signed-in user.',
      );
    }

    final snapshot = await _firestore.collection('users').doc(user.uid).get();
    final data = snapshot.data() ?? <String, dynamic>{};
    final accountStatus = (data['accountStatus'] as String?) ?? 'active';
    final disabledUntil = (data['disabledUntil'] as Timestamp?)?.toDate();

    if (accountStatus == 'deleted') {
      await _auth.signOut();
      throw FirebaseAuthException(
        code: 'account-deleted',
        message: 'This account has been deleted by the owner.',
      );
    }

    if (accountStatus == 'disabled') {
      final ownerId = data['ownerId'] as String?;
      final hasExpiredDisable =
          disabledUntil != null && DateTime.now().isAfter(disabledUntil);

      if (hasExpiredDisable) {
        final update = <String, dynamic>{
          'accountStatus': 'active',
          'disabledUntil': null,
          'updatedAt': FieldValue.serverTimestamp(),
        };

        await _firestore
            .collection('users')
            .doc(user.uid)
            .set(update, SetOptions(merge: true));

        if (ownerId != null && ownerId.isNotEmpty) {
          await _firestore
              .collection('users')
              .doc(ownerId)
              .collection('riders')
              .doc(user.uid)
              .set(update, SetOptions(merge: true));
        }
      } else {
        await _auth.signOut();
        final disabledMessage = disabledUntil == null
            ? 'This account has been disabled by the owner.'
            : 'This account is disabled until ${_formatDateTime(disabledUntil)}.';
        throw FirebaseAuthException(
          code: 'account-disabled',
          message: disabledMessage,
        );
      }
    }

    final normalizedAccountType =
        ((data['accountType'] as String?) ?? 'owner').trim().toLowerCase();

    return AuthUserProfile(
      uid: user.uid,
      email: user.email ?? '',
      displayName: (data['displayName'] as String?)?.trim().isNotEmpty == true
          ? data['displayName'] as String
          : ((data['name'] as String?)?.trim().isNotEmpty == true
                ? data['name'] as String
                : ((data['businessName'] as String?)?.trim().isNotEmpty == true
                    ? data['businessName'] as String
                    : ((user.email?.split('@').first.trim().isNotEmpty ?? false)
                        ? user.email!.split('@').first.trim()
                        : 'Account'))),
      accountType: normalizedAccountType,
      adminRole: (data['adminRole'] as String?) ?? '',
    );
  }

  String _formatDateTime(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    return '${value.year}-$month-$day $hour:$minute';
  }
}
