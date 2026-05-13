import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';

class FirebaseBootstrapResult {
  const FirebaseBootstrapResult({
    required this.isReady,
    required this.isConfigured,
    this.errorMessage,
  });

  final bool isReady;
  final bool isConfigured;
  final String? errorMessage;
}

class FirebaseBootstrap {
  static const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const _messagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
  );
  static const _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const _authDomain = String.fromEnvironment('FIREBASE_AUTH_DOMAIN');
  static const _storageBucket = String.fromEnvironment(
    'FIREBASE_STORAGE_BUCKET',
  );
  static const _iosBundleId = String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID');
  static const _androidClientId = String.fromEnvironment(
    'FIREBASE_ANDROID_CLIENT_ID',
  );
  static const _iosClientId = String.fromEnvironment('FIREBASE_IOS_CLIENT_ID');
  static const _measurementId = String.fromEnvironment(
    'FIREBASE_MEASUREMENT_ID',
  );

  static Future<FirebaseBootstrapResult> initialize() async {
    try {
      if (!_isTargetPlatformSupported) {
        return const FirebaseBootstrapResult(
          isReady: false,
          isConfigured: false,
        );
      }

      final options = _resolveFirebaseOptions();
      if (options == null) {
        return const FirebaseBootstrapResult(
          isReady: false,
          isConfigured: false,
        );
      }

      await Firebase.initializeApp(options: options);

      return const FirebaseBootstrapResult(
        isReady: true,
        isConfigured: true,
      );
    } catch (error) {
      return FirebaseBootstrapResult(
        isReady: false,
        isConfigured: true,
        errorMessage: error.toString(),
      );
    }
  }

  static FirebaseOptions? _resolveFirebaseOptions() {
    if (_hasRequiredValues) {
      return FirebaseOptions(
        apiKey: _apiKey,
        appId: _appId,
        messagingSenderId: _messagingSenderId,
        projectId: _projectId,
        authDomain: _authDomain.isEmpty ? null : _authDomain,
        storageBucket: _storageBucket.isEmpty ? null : _storageBucket,
        iosBundleId: _iosBundleId.isEmpty ? null : _iosBundleId,
        androidClientId: _androidClientId.isEmpty ? null : _androidClientId,
        iosClientId: _iosClientId.isEmpty ? null : _iosClientId,
        measurementId: _measurementId.isEmpty ? null : _measurementId,
      );
    }

    try {
      return DefaultFirebaseOptions.currentPlatform;
    } on UnsupportedError {
      return null;
    }
  }

  static bool get _hasRequiredValues {
    return _apiKey.isNotEmpty &&
        _appId.isNotEmpty &&
        _messagingSenderId.isNotEmpty &&
        _projectId.isNotEmpty &&
        _supportsCurrentPlatform;
  }

  static bool get _supportsCurrentPlatform {
    if (kIsWeb) {
      return true;
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return true;
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return false;
    }
  }

  static bool get _isTargetPlatformSupported => _supportsCurrentPlatform;
}
