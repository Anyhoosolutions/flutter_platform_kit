import 'package:anyhoo_core/models/arguments.dart';
import 'package:anyhoo_core/widgets/error_display_widget.dart';
import 'package:anyhoo_firebase/src/config/emulator_config.dart';
import 'package:anyhoo_firebase/src/config/firebase_options_for_emulator.dart';
import 'package:anyhoo_firebase/src/os_tool.dart';
import 'package:anyhoo_logging/anyhoo_logging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:logging/logging.dart';

class FirebaseInitializer {
  final _log = Logger('FirebaseInitializer');
  final Arguments arguments;
  final EmulatorConfig emulatorConfig;

  FirebaseApp? _firebaseApp;
  FirebaseAuth? _auth;
  FirebaseFirestore? _firestore;
  FirebaseStorage? _storage;
  final bool _shouldSetupErrorHandling;

  FirebaseInitializer({
    required this.arguments,
    required this.emulatorConfig,
    this._shouldSetupErrorHandling = true,
  });

  Future<void> initialize(FirebaseOptions firebaseOptions) async {
    _log.info('!! Initializing Firebase');
    _log.info('!! useFakeData: ${arguments.useFakeData}');
    _log.info('!! useFirebaseAuth: ${emulatorConfig.useFirebaseAuth}');
    _log.info(
      '!! useFirebaseFirestore: ${emulatorConfig.useFirebaseFirestore}',
    );
    _log.info('!! useFirebaseStorage: ${emulatorConfig.useFirebaseStorage}');
    _log.info('!! hostIp: ${emulatorConfig.hostIp}');
    _log.info(
      '!! overrideUseFirebaseEmulator: ${emulatorConfig.overrideUseFirebaseEmulator}',
    );
    _log.info('!! emulatorProjectId: ${emulatorConfig.emulatorProjectId}');

    if (arguments.useFakeData) {
      _log.info('!! Using fake data, skipping Firebase initialization');
      return;
    }

    if (_firebaseApp != null) {
      _log.info('!! Returning cached Firebase app');
      return;
    }

    try {
      _firebaseApp = await _ensureFirebaseApp(firebaseOptions);

      if (emulatorConfig.useFirebaseAuth) {
        await _setupFirebaseAuth();
      }
      if (emulatorConfig.useFirebaseFirestore) {
        await _setupFirebaseFirestore();
      }
      if (emulatorConfig.useFirebaseStorage) {
        await _setupFirebaseStorage();
      }

      _setupErrorHandling();

      _log.info('!! Firebase initialized and setup');
    } catch (e, stackTrace) {
      _log.severe('!! Error initializing Firebase: $e');
      _log.severe('!! Stack trace: $stackTrace');
      SentryHelper.captureException(e, stackTrace: stackTrace, fatal: true);
      rethrow;
    }
  }

  Future<FirebaseApp> _ensureFirebaseApp(
    FirebaseOptions firebaseOptions,
  ) async {
    final options = firebaseOptionsForEmulator(
      options: firebaseOptions,
      emulatorEnabled: _isEmulatorEnabled(),
      emulatorProjectId: emulatorConfig.emulatorProjectId,
    );
    if (options.projectId != firebaseOptions.projectId) {
      _log.info(
        '!! Using emulator project id: ${options.projectId} (options had ${firebaseOptions.projectId})',
      );
    }

    final app = await _defaultApp(options);
    if (!_isEmulatorEnabled() || app.options.projectId == options.projectId) {
      return app;
    }
    // The native side (Android's Google services plugin) can start the default
    // app with the real project id before Dart runs, and the default app can't
    // be replaced. Use a second app so the emulator data of the emulator
    // project id is the data that is read.
    final name = 'emulator-${options.projectId}';
    _log.info(
      '!! Default Firebase app uses ${app.options.projectId}; using app "$name" for ${options.projectId}',
    );
    for (final existing in Firebase.apps) {
      if (existing.name == name) return existing;
    }
    return Firebase.initializeApp(name: name, options: options);
  }

  Future<FirebaseApp> _defaultApp(FirebaseOptions options) async {
    try {
      final firebase = await Firebase.initializeApp(options: options);
      _log.info('!! Firebase initialized');
      return firebase;
    } on FirebaseException catch (e) {
      if (e.code == 'duplicate-app') {
        _log.info('!! Caught duplicate app error, using existing app');
        return Firebase.app();
      }
      rethrow;
    }
  }

  bool _isEmulatorEnabled() {
    if (emulatorConfig.overrideUseFirebaseEmulator != null) {
      _log.info(
        'Firebase emulator is ${emulatorConfig.overrideUseFirebaseEmulator! ? 'enabled' : 'disabled'}',
      );
      return emulatorConfig.overrideUseFirebaseEmulator!;
    }
    final isEnabled = arguments.shouldUseFirebaseEmulator();
    _log.info('Firebase emulator is ${isEnabled ? 'enabled' : 'disabled'}');
    return isEnabled;
  }

  Future<void> _setupFirebaseAuth() async {
    _log.info('!! Setting up Firebase Auth');
    if (arguments.useFakeData) {
      _log.info('!! Using fake data, skipping Firebase Auth setup');
      return;
    }
    if (_auth != null) {
      _log.info('!! Firebase Auth already setup, skipping');
      return;
    }
    try {
      _auth = FirebaseAuth.instanceFor(app: _firebaseApp!);
      if (_isEmulatorEnabled()) {
        final host = _getHost();
        if (host != null) {
          _log.info(
            '!! Configuring Auth emulator with host: $host, port: ${emulatorConfig.authPort}',
          );
          await _auth!.useAuthEmulator(host, emulatorConfig.authPort);
          _log.info('!! Successfully configured Auth emulator');
          // On web and macOS desktop, brief delay so the native channel is ready
          if (kIsWeb || defaultTargetPlatform == TargetPlatform.macOS) {
            await Future.delayed(const Duration(milliseconds: 200));
            _log.info('!! Auth emulator ready delay completed');
          }
        } else {
          _log.warning(
            '!! Auth emulator was enabled but host is null; Auth will use production Identity Toolkit',
          );
        }
      } else {
        _log.info(
          '!! Auth emulator is DISABLED - using production Firebase Auth',
        );
        _log.info(
          '!! Firebase Auth will connect to: https://identitytoolkit.googleapis.com',
        );
      }
    } catch (e, stackTrace) {
      _log.info('!! Error: $e');
      _log.info('!! Stack trace: $stackTrace');
      SentryHelper.captureException(e, stackTrace: stackTrace, fatal: false);
      if (!kIsWeb) {
        FirebaseCrashlytics.instance.log('Error: $e');
      }
      rethrow;
    }
  }

  FirebaseAuth getAuth() {
    if (_auth == null) {
      throw Exception('Firebase Auth not initialized');
    }
    return _auth!;
  }

  Future<void> _setupFirebaseFirestore() async {
    _log.info('!! Setting up Firebase Firestore');
    if (arguments.useFakeData) {
      _log.info('!! Using fake data, skipping Firebase Firestore setup');
      return;
    }
    if (_firestore != null) {
      _log.info('!! Firebase Firestore already setup, skipping');
      return;
    }

    try {
      _firestore = FirebaseFirestore.instanceFor(app: _firebaseApp!);
      final emulatorOn = _isEmulatorEnabled();
      if (emulatorOn) {
        final host = _getHost();
        if (host != null) {
          _firestore!.useFirestoreEmulator(host, emulatorConfig.firestorePort);
          _log.info(
            '!! Successfully configured Firestore emulator with host: $host, port: ${emulatorConfig.firestorePort}',
          );
          debugPrint(
            'FIRESTORE_TRANSPORT: emulator host=$host port=${emulatorConfig.firestorePort} '
            'projectId=${_firebaseApp!.options.projectId}',
          );
        } else {
          _log.warning(
            '!! Firestore emulator was enabled but host is null; Firestore will use production',
          );
          debugPrint(
            'FIRESTORE_TRANSPORT: production (emulator flag on but host was null) '
            'projectId=${_firebaseApp!.options.projectId}',
          );
        }
      } else {
        debugPrint(
          'FIRESTORE_TRANSPORT: production (useFirestoreEmulator not called) '
          'projectId=${_firebaseApp!.options.projectId}',
        );
      }
      _log.info('!! Firestore configured: ${_firestore!.settings}');
    } catch (e, stackTrace) {
      _log.info('!! Error: $e');
      _log.info('!! Stack trace: $stackTrace');
      SentryHelper.captureException(e, stackTrace: stackTrace, fatal: false);
      if (!kIsWeb) {
        FirebaseCrashlytics.instance.log('Error: $e');
      }
      rethrow;
    }
  }

  FirebaseFirestore getFirestore() {
    if (_firestore == null) {
      throw Exception('Firestore not initialized');
    }
    return _firestore!;
  }

  String? _getHost() {
    if (emulatorConfig.hostIp == null) {
      _log.info("!! hostIp is null, using 'localhost'");
      return 'localhost';
    }

    _log.info('!! hostIp: ${emulatorConfig.hostIp}');
    _log.info(
      '!! arguments.shouldUseEmulator(): ${arguments.shouldUseFirebaseEmulator()}',
    );
    _log.info('!! OSTool.getPlatformType(): ${OSTool.getPlatformType()}');
    if (arguments.shouldUseFirebaseEmulator()) {
      final platform = OSTool.getPlatformType();
      final host = switch ((platform, arguments.useDeviceEmulator)) {
        // Web platform - always use localhost regardless of other parameters
        (PlatformType.web, _) => 'localhost',

        // Android emulator
        (PlatformType.android, true) => 'localhost',
        // Real Android device
        (PlatformType.android, false) => emulatorConfig.hostIp,

        // Real iOS device
        (PlatformType.ios, false) => emulatorConfig.hostIp,
        // Simulator iOS device
        (PlatformType.ios, true) => emulatorConfig.hostIp,

        // Desktop / Fuchsia: emulators run on the same machine as the app
        (PlatformType.macos, _) => 'localhost',
        (PlatformType.windows, _) => 'localhost',
        (PlatformType.linux, _) => 'localhost',
        (PlatformType.fuchsia, _) => 'localhost',
      };
      _log.info(
        '!! Emulator host for $platform (useDeviceEmulator: ${arguments.useDeviceEmulator}): $host',
      );
      return host;
    } else {
      _log.info('!! host: null');
      return null;
    }
  }

  Future<void> _setupFirebaseStorage() async {
    _log.info('!! Setting up Firebase Storage');
    if (arguments.useFakeData) {
      _log.info('!! Using fake data, skipping Firebase Storage setup');
      return;
    }
    if (_storage != null) {
      _log.info('!! Firebase Storage already setup, skipping');
      return;
    }

    try {
      _storage = FirebaseStorage.instanceFor(app: _firebaseApp!);
      if (_isEmulatorEnabled()) {
        final host = _getHost();
        if (host != null) {
          _storage!.useStorageEmulator(host, emulatorConfig.storagePort);
          _log.info(
            '!! Successfully configured Storage emulator with host: $host, port: ${emulatorConfig.storagePort}',
          );
        } else {
          _log.warning(
            '!! Storage emulator was enabled but host is null; Storage will use production',
          );
        }
      }
      _log.info('!! Storage configured: ${_storage!}');
    } catch (e, stackTrace) {
      _log.info('!! Error: $e');
      _log.info('!! Stack trace: $stackTrace');
      SentryHelper.captureException(e, stackTrace: stackTrace, fatal: false);
      if (!kIsWeb) {
        FirebaseCrashlytics.instance.log('Error: $e');
      }
      rethrow;
    }
  }

  FirebaseStorage getStorage() {
    if (_storage == null) {
      throw Exception('Storage not initialized');
    }
    return _storage!;
  }

  void _setupErrorHandling() async {
    // Set up custom error widget builder to show detailed error information on screen
    // This replaces the red error screen with a custom error display
    if (!_shouldSetupErrorHandling) {
      return;
    }
    ErrorWidget.builder = (FlutterErrorDetails errorDetails) {
      _log.severe(
        'ErrorWidget.builder caught error: ${errorDetails.exception}',
        errorDetails.exception,
        errorDetails.stack,
      );
      SentryHelper.captureException(
        errorDetails.exception,
        stackTrace: errorDetails.stack,
        fatal: true,
      );
      return ErrorDisplayWidget(errorDetails: errorDetails);
    };

    // Pass all uncaught asynchronous errors that aren't handled by the Flutter framework to Crashlytics and Sentry
    PlatformDispatcher.instance.onError = (error, stack) {
      if ((!kDebugMode && !kIsWeb) ||
          (arguments.useFirebaseAnalytics ?? false)) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      }
      SentryHelper.captureException(error, stackTrace: stack, fatal: true);
      return true;
    };

    try {
      if (kIsWeb) {
        _log.info('XX Firebase Analytics disabled on web');
      } else {
        _log.info('XX Initializing Firebase Analytics...');
        if (!kDebugMode || (arguments.useFirebaseAnalytics ?? false)) {
          final analytics = FirebaseAnalytics.instance;
          await analytics.setAnalyticsCollectionEnabled(true);
          await analytics.setSessionTimeoutDuration(
            const Duration(minutes: 30),
          );
          await analytics.logAppOpen();
          _log.info('XX Firebase Analytics initialized successfully');
        } else {
          _log.info('XX Firebase Analytics disabled in maestro test');
        }
      }
    } catch (e, stackTrace) {
      _log.severe('XX Failed to initialize Firebase Analytics: $e');
      SentryHelper.captureException(e, stackTrace: stackTrace, fatal: false);
    }
  }
}
