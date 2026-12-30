import 'package:anyhoo_app_shell/anyhoo_app_shell.dart';
import 'package:anyhoo_auth/anyhoo_auth.dart';
import 'package:anyhoo_design_system/anyhoo_design_system.dart';
import 'package:anyhoo_models/anyhoo_models.dart';
import 'package:anyhoo_notifications/anyhoo_notifications.dart';
import 'package:anyhoo_notifications_models/anyhoo_notifications_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _User implements AnyhooUser {
  _User(this.id);

  @override
  final String id;

  @override
  Map<String, dynamic> toJson() => {'id': id};
}

class _AuthCubit extends Cubit<AnyhooAuthState<_User>> implements AnyhooAuthCubit<_User> {
  _AuthCubit({_User? user}) : super(AnyhooAuthState<_User>(user: user));

  void signIn(String id) => emit(AnyhooAuthState<_User>(user: _User(id)));

  void signOut() => emit(const AnyhooAuthState<_User>());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Counts how often it is set up.
class _CountingService extends FakeNotificationService {
  _CountingService({super.status});

  int initializeCount = 0;

  @override
  Future<void> initialize({List<NotificationChannelSpec> channels = const []}) {
    initializeCount++;
    return super.initialize(channels: channels);
  }
}

const _updates = NotificationCategory(id: 'updates', channelId: 'updates');
const _channels = [NotificationChannelSpec(id: 'updates', name: 'Updates')];

const _strings = NotificationSettingsStrings(
  title: 'Notifications',
  masterLabel: 'Push notifications',
  categoriesHeading: 'Notify me about',
  deniedMessage: 'Denied',
  openSystemSettings: 'Open settings',
  errorMessage: 'Error',
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  /// Lets the start-up and the registrar's streams run, which use real asynchronous work.
  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
  }

  /// What the shell does with a feature: repositories first, then cubits below them.
  Widget shell(AnyhooFeature feature, _AuthCubit auth, {Object? key, Widget child = const SizedBox()}) {
    return MultiRepositoryProvider(
      key: ValueKey(key),
      providers: feature.repositories(),
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AnyhooAuthCubit<_User>>.value(value: auth),
          ...feature.blocs(auth),
        ],
        child: MaterialApp(
          theme: AnyhooTheme.light(),
          home: Scaffold(body: child),
        ),
      ),
    );
  }

  NotificationsFeature<_User> real({
    required _CountingService service,
    required InMemoryDeviceRegistrationRepository devices,
    void Function(NotificationPayload payload)? onTap,
  }) => NotificationsFeature<_User>(
    channels: _channels,
    categories: const [_updates],
    appVersion: '1.2.3',
    onTap: onTap,
    supported: true,
    service: service,
    deviceRegistrations: devices,
    preferences: InMemoryNotificationPreferencesRepository(),
  );

  group('NotificationsFeature', () {
    testWidgets('fake provides fake notifications and starts nothing', (tester) async {
      final feature = NotificationsFeature<_User>(channels: _channels, categories: const [_updates], fake: true);
      late PushNotifications push;

      await tester.pumpWidget(
        shell(
          feature,
          _AuthCubit(user: _User('u1')),
          child: Builder(
            builder: (context) {
              push = context.read<PushNotifications>();
              return const SizedBox();
            },
          ),
        ),
      );
      await tester.pump();

      expect(push.service, isA<FakeNotificationService>());
      expect((push.service as FakeNotificationService).initialized, isFalse);
      expect(push.registrar, isNull);
      expect(push.categories, [_updates]);
    });

    testWidgets('sets up the service once, with the channels, and registers the signed-in user', (tester) async {
      final service = _CountingService(status: NotificationPermissionStatus.granted);
      final devices = InMemoryDeviceRegistrationRepository();
      final feature = real(service: service, devices: devices);
      final auth = _AuthCubit(user: _User('u1'));
      late PushNotifications push;

      await tester.pumpWidget(
        shell(
          feature,
          auth,
          child: Builder(
            builder: (context) {
              push = context.read<PushNotifications>();
              return const SizedBox();
            },
          ),
        ),
      );
      await settle(tester);

      expect(service.initializeCount, 1);
      expect(service.channels, _channels);
      expect(push.registrar, isNotNull);
      final installId = await tester.runAsync(() => InstallIdStore().getOrCreate());
      final saved = await tester.runAsync(() => devices.get('u1', installId!));
      expect(saved?.appVersion, '1.2.3');
      expect(saved?.token, 'fake-token');
    });

    testWidgets('does not set up again when the shell rebuilds its providers for another user', (tester) async {
      final service = _CountingService(status: NotificationPermissionStatus.granted);
      final feature = real(service: service, devices: InMemoryDeviceRegistrationRepository());
      final auth = _AuthCubit();

      await tester.pumpWidget(shell(feature, auth, key: 'signed out'));
      await settle(tester);
      await tester.runAsync(() async => auth.signIn('u1'));
      await tester.pumpWidget(shell(feature, auth, key: 'u1'));
      await settle(tester);

      expect(service.initializeCount, 1);
    });

    testWidgets('registers a user who signs in later, and unregisters on sign-out', (tester) async {
      final service = _CountingService(status: NotificationPermissionStatus.granted);
      final devices = InMemoryDeviceRegistrationRepository();
      final feature = real(service: service, devices: devices);
      final auth = _AuthCubit();

      await tester.pumpWidget(shell(feature, auth));
      await settle(tester);
      await tester.runAsync(() async => auth.signIn('u2'));
      await settle(tester);
      final installId = (await tester.runAsync(() => InstallIdStore().getOrCreate()))!;
      expect(await tester.runAsync(() => devices.get('u2', installId)), isNotNull);

      await tester.runAsync(() async => auth.signOut());
      await settle(tester);

      expect(await tester.runAsync(() => devices.get('u2', installId)), isNull);
      expect(service.deleteTokenCount, 1);
    });

    testWidgets('passes taps to onTap', (tester) async {
      final service = _CountingService();
      final taps = <NotificationPayload>[];
      final feature = real(service: service, devices: InMemoryDeviceRegistrationRepository(), onTap: taps.add);

      await tester.pumpWidget(shell(feature, _AuthCubit()));
      await settle(tester);
      const payload = NotificationPayload(type: 'updates', data: {'path': '/groups/abc'});
      service.emitTap(payload);
      await tester.pump();

      expect(taps, [payload]);
    });

    test('asks for openSettings when push is set up, unless it is fake or given a service', () {
      expect(
        () => NotificationsFeature<_User>(channels: _channels, categories: const [_updates], supported: true),
        throwsAssertionError,
      );
      expect(
        () => NotificationsFeature<_User>(channels: _channels, categories: const [_updates], fake: true),
        returnsNormally,
      );
      expect(
        () => NotificationsFeature<_User>(
          channels: _channels,
          categories: const [_updates],
          supported: true,
          openSettings: () async => true,
        ),
        returnsNormally,
      );
    });

    testWidgets('writes the deploy-stamped app version unless it is given another', (tester) async {
      final service = _CountingService(status: NotificationPermissionStatus.granted);
      final devices = InMemoryDeviceRegistrationRepository();
      final feature = NotificationsFeature<_User>(
        channels: _channels,
        categories: const [_updates],
        supported: true,
        service: service,
        deviceRegistrations: devices,
        preferences: InMemoryNotificationPreferencesRepository(),
      );

      await tester.pumpWidget(shell(feature, _AuthCubit(user: _User('u1'))));
      await settle(tester);

      final installId = (await tester.runAsync(() => InstallIdStore().getOrCreate()))!;
      final saved = await tester.runAsync(() => devices.get('u1', installId));
      expect(saved?.appVersion, const AppVersion().version);
    });

    test('has no pages', () {
      final feature = NotificationsFeature<_User>(channels: _channels, categories: const [_updates], fake: true);

      expect(feature.routes(), isEmpty);
    });
  });

  group('NotificationSettings', () {
    testWidgets('is hidden where push is not set up', (tester) async {
      final feature = NotificationsFeature<_User>(channels: _channels, categories: const [_updates], fake: true);

      await tester.pumpWidget(
        shell(
          feature,
          _AuthCubit(user: _User('u1')),
          child: NotificationSettings<_User>(strings: _strings, categoryLabel: (category) => category.id),
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('notificationsMasterSwitch')), findsNothing);
    });

    testWidgets('shows the switches for the signed-in user once the feature has started', (tester) async {
      final service = _CountingService(status: NotificationPermissionStatus.granted);
      final feature = real(service: service, devices: InMemoryDeviceRegistrationRepository());
      final auth = _AuthCubit(user: _User('u1'));
      final started = GlobalKey();

      Widget app() => shell(
        feature,
        auth,
        child: KeyedSubtree(
          key: started,
          child: NotificationSettings<_User>(strings: _strings, categoryLabel: (category) => 'Label ${category.id}'),
        ),
      );

      await tester.pumpWidget(app());
      await settle(tester);
      // The page is opened after start-up, so it is built again.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(app());
      await settle(tester);
      await tester.pump();

      expect(find.byKey(const Key('notificationsMasterSwitch')), findsOneWidget);
      expect(find.text('Notifications'), findsOneWidget);
    });
  });
}
