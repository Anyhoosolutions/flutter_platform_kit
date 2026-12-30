import 'dart:async';

import 'package:anyhoo_app_shell/anyhoo_app_shell.dart';
import 'package:anyhoo_auth/anyhoo_auth.dart';
import 'package:anyhoo_firebase/anyhoo_firebase.dart';
import 'package:anyhoo_models/anyhoo_models.dart';
import 'package:anyhoo_notifications/src/device_registration_repository.dart';
import 'package:anyhoo_notifications/src/feature/push_notifications.dart';
import 'package:anyhoo_notifications/src/firebase_notification_service.dart';
import 'package:anyhoo_notifications/src/install_id_store.dart';
import 'package:anyhoo_notifications/src/notification_channel_spec.dart';
import 'package:anyhoo_notifications/src/notification_registrar.dart';
import 'package:anyhoo_notifications/src/notification_service.dart';
import 'package:anyhoo_notifications/src/settings/notification_preferences_repository.dart';
import 'package:anyhoo_notifications_models/anyhoo_notifications_models.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Push notifications as one entry in an app's feature list.
///
/// It sets up [NotificationService] once (the Android [channels], the listener for taps), keeps this install registered
/// under `users/<uid>/devices` for whoever is signed in, and provides [PushNotifications] to the app. It never asks for
/// permission: the Settings card (`NotificationSettings`) does, when the person turns notifications on.
///
/// The app's repository providers must supply a [FirestoreService], unless [fake] or the repositories are given.
///
/// Where push is not set up ([fake], web, desktop) nothing real starts and the Settings card is hidden.
///
/// Call [registerNotificationBackgroundHandler] in `main`, once Firebase has started and before `runApp`: Firebase wants
/// the background handler that early, which is before the shell builds its providers.
///
/// Opening the page a tapped notification names is the app's job, because it needs the app's router: pass [onTap].
class NotificationsFeature<AppUser extends AnyhooUser> extends AnyhooFeature {
  NotificationsFeature({
    required this.channels,
    required this.categories,
    this.openSettings,
    required this.appVersion,
    this.onTap,
    this.fake = false,
    bool? supported,
    this.service,
    this.deviceRegistrations,
    this.preferences,
  }) : supported = supported ?? PushNotifications.supported,
       assert(
         fake || !(supported ?? PushNotifications.supported) || (service != null || openSettings != null),
         'NotificationsFeature needs openSettings (permission_handler\'s openAppSettings), unless it is fake or given a '
         'service.',
       );

  /// The Android channels, one for each category that names one. Android cannot change a channel after it is created.
  final List<NotificationChannelSpec> channels;

  /// The events the app can notify about. Each is a switch in Settings.
  final List<NotificationCategory> categories;

  /// Opens the system settings page for this app, for when permission was refused. `permission_handler`'s
  /// `openAppSettings`. The package has no `permission_handler` dependency.
  final Future<bool> Function()? openSettings;

  /// The version written to the device registration, such as `const AppVersion().version`: the same version the About
  /// page and the min-version gate show, which `anyhoo_deploy` sets with `--dart-define`.
  final String appVersion;

  /// The user tapped a notification. Includes the one that cold-started the app, which waits here for the first listener.
  final void Function(NotificationPayload payload)? onTap;

  /// Keeps everything in memory, for the fake environment, widgetbook and tests.
  final bool fake;

  /// Whether this platform has push set up. Defaults to [PushNotifications.supported] (Android and iOS).
  final bool supported;

  /// Use these instead of the Firebase and Firestore ones, for tests.
  final NotificationService? service;
  final DeviceRegistrationRepository? deviceRegistrations;
  final NotificationPreferencesRepository? preferences;

  bool get _real => !fake && supported;

  // Kept here, not in the providers: the shell rebuilds them for every signed-in user, but the service is set up once.
  PushNotifications? _push;
  bool _started = false;

  PushNotifications _pushFor(BuildContext context) => _push ??= _create(context);

  PushNotifications _create(BuildContext context) {
    if (!_real && service == null && deviceRegistrations == null && preferences == null) {
      return PushNotifications.fake(categories: categories);
    }
    return PushNotifications(
      service: service ?? FirebaseNotificationService(openSettings: openSettings!),
      deviceRegistrations:
          deviceRegistrations ??
          FirestoreDeviceRegistrationRepository(firestoreService: context.read<FirestoreService>()),
      preferences:
          preferences ?? FirestoreNotificationPreferencesRepository(firestoreService: context.read<FirestoreService>()),
      categories: categories,
    );
  }

  @override
  List<RepositoryProvider<dynamic>> repositories() => [RepositoryProvider<PushNotifications>(create: _pushFor)];

  @override
  Widget wrapBelowProviders(BuildContext context, Widget child) =>
      _NotificationsStarter<AppUser>(feature: this, child: child);

  /// Runs once for the app, however often the shell rebuilds its providers.
  void _start(PushNotifications push, AnyhooAuthCubit<dynamic> authCubit) {
    if (_started) return;
    _started = true;
    if (!_real && service == null) return;
    unawaited(_run(push, authCubit));
  }

  Future<void> _run(PushNotifications push, AnyhooAuthCubit<dynamic> authCubit) async {
    await push.service.initialize(channels: channels);
    // Right after initialize: a tap that cold-started the app goes to the first listener.
    final onTap = this.onTap;
    if (onTap != null) push.service.onTap.listen(onTap);

    final registrar = NotificationRegistrar(
      service: push.service,
      repository: push.deviceRegistrations,
      installIds: InstallIdStore(),
      appVersion: appVersion,
      platform: defaultTargetPlatform == TargetPlatform.iOS ? DevicePlatform.ios : DevicePlatform.android,
      locale: () => PlatformDispatcher.instance.locale.toLanguageTag(),
    );
    push.registrar = registrar;
    // The stream only reports changes, so start for a person who is already signed in.
    registrar.bindToAuth(authCubit.stream.map((state) => state.user?.id as String?));
    final uid = authCubit.state.user?.id as String?;
    if (uid != null) unawaited(registrar.start(uid));
  }
}

/// Starts [NotificationsFeature] when the app has its providers. It sits below them, so it can read what it needs.
class _NotificationsStarter<AppUser extends AnyhooUser> extends StatefulWidget {
  const _NotificationsStarter({required this.feature, required this.child});

  final NotificationsFeature<AppUser> feature;
  final Widget child;

  @override
  State<_NotificationsStarter<AppUser>> createState() => _NotificationsStarterState<AppUser>();
}

class _NotificationsStarterState<AppUser extends AnyhooUser> extends State<_NotificationsStarter<AppUser>> {
  @override
  void initState() {
    super.initState();
    // Rebuilt for every signed-in user, but the feature starts only once.
    widget.feature._start(context.read<PushNotifications>(), context.read<AnyhooAuthCubit<AppUser>>());
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
