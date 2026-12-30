import 'package:anyhoo_app_shell/anyhoo_app_shell.dart';
import 'package:anyhoo_auth/anyhoo_auth.dart';
import 'package:anyhoo_core/anyhoo_core.dart';
import 'package:anyhoo_logging/anyhoo_logging.dart';
import 'package:anyhoo_models/anyhoo_models.dart';
import 'package:anyhoo_remote_config/anyhoo_remote_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';

enum _Variant { navy, forest }

class _User implements AnyhooUser {
  _User(this.id);

  @override
  final String id;

  @override
  Map<String, dynamic> toJson() => {'id': id};
}

class _UserConverter implements AnyhooUserConverter<_User> {
  @override
  _User fromJson(Map<String, dynamic> json) => _User(json['id'] as String);

  @override
  Map<String, dynamic> toJson(_User user) => user.toJson();
}

class _Config implements AnyhooRemoteConfigValues<_Config> {
  const _Config();

  @override
  _Config withMap(Map<String, dynamic> map) => this;

  @override
  Map<String, dynamic> toMap() => {};
}

class _Repositories implements SignedInUserBinder {
  final boundUsers = <String?>[];

  @override
  void bindSignedInUser(String? userId) => boundUsers.add(userId);
}

/// A repository registered per signed-in user, to see when the providers are rebuilt.
class _PerUserThing {
  _PerUserThing(this.created);

  final void Function() created;
}

class _FeatureThing {
  _FeatureThing(this.appThing);

  final _PerUserThing appThing;
}

class _FeatureCubit extends Cubit<int> {
  _FeatureCubit() : super(0);
}

class _Feature extends AnyhooFeature {
  @override
  List<RepositoryProvider<dynamic>> repositories() => [
    // Reads an app repository, so it only works when registered below the app's.
    RepositoryProvider<_FeatureThing>(create: (context) => _FeatureThing(context.read<_PerUserThing>())),
  ];

  @override
  List<BlocProvider<dynamic>> blocs(AnyhooAuthCubit<dynamic> authCubit) => [
    BlocProvider<_FeatureCubit>(create: (_) => _FeatureCubit()),
  ];
}

/// Uses both hooks, and writes to [events] so a test can see what the shell did.
class _HookFeature extends AnyhooFeature {
  _HookFeature(this.events, {this.name = 'hook'});

  final List<String> events;
  final String name;

  @override
  Widget wrapApp(BuildContext context, RouterConfig<Object> router, Widget app) {
    events.add('$name wrapApp router=${router.runtimeType}');
    return KeyedSubtree(key: Key('$name wrapApp'), child: app);
  }

  @override
  Widget wrapBelowProviders(BuildContext context, Widget child) {
    // Everything the providers give is readable here.
    context.read<_PerUserThing>();
    context.read<AnyhooAuthCubit<_User>>();
    return _Starter(events: events, name: name, child: child);
  }
}

class _Starter extends StatefulWidget {
  const _Starter({required this.events, required this.name, required this.child});

  final List<String> events;
  final String name;
  final Widget child;

  @override
  State<_Starter> createState() => _StarterState();
}

class _StarterState extends State<_Starter> {
  @override
  void initState() {
    super.initState();
    widget.events.add('${widget.name} started');
  }

  @override
  Widget build(BuildContext context) => KeyedSubtree(key: Key('${widget.name} below'), child: widget.child);
}

/// The smallest router there is: one page, built from [pageBuilder].
class _TestRouter extends RouterConfig<Object> {
  _TestRouter(WidgetBuilder pageBuilder)
    : super(
        routeInformationProvider: PlatformRouteInformationProvider(
          initialRouteInformation: RouteInformation(uri: Uri.parse('/')),
        ),
        routeInformationParser: _Parser(),
        routerDelegate: _Delegate(pageBuilder),
      );
}

class _Parser extends RouteInformationParser<Object> {
  @override
  Future<Object> parseRouteInformation(RouteInformation routeInformation) async => routeInformation.uri;
}

class _Delegate extends RouterDelegate<Object> with ChangeNotifier {
  _Delegate(this.pageBuilder);

  final WidgetBuilder pageBuilder;

  @override
  Widget build(BuildContext context) => Builder(builder: pageBuilder);

  @override
  Future<void> setNewRoutePath(Object configuration) async {}

  @override
  Future<bool> popRoute() async => false;
}

class _Flavor implements AppFlavor {
  const _Flavor(this.name, {this.isStaging = false});

  @override
  final String name;

  @override
  final bool isStaging;
}

class _FlavoredEnv extends FlavoredAppEnvironment<_User, _Config, _Repositories> {
  _FlavoredEnv(this.flavorProfile);

  @override
  final AppFlavor flavorProfile;

  @override
  Future<void> initializeInfrastructure(Arguments arguments) async {}

  @override
  Future<_Repositories> repositories() async => _Repositories();

  @override
  Future<AnyhooAuthCubit<_User>> getAuthCubit() => throw UnimplementedError();

  @override
  Future<RemoteConfigCubit<_Config>> createRemoteConfigCubit() => throw UnimplementedError();
}

void main() {
  test('FlavoredAppEnvironment answers flavorName and isStaging from the flavor profile', () {
    final staging = _FlavoredEnv(const _Flavor('staging', isStaging: true));
    expect(staging.flavorName, 'staging');
    expect(staging.isStaging, isTrue);
    final prod = _FlavoredEnv(const _Flavor('prod'));
    expect(prod.flavorName, 'prod');
    expect(prod.isStaging, isFalse);
  });

  late AnyhooMockAuthService authService;
  late AnyhooAuthCubit<_User> authCubit;
  late _Repositories repositories;
  late ThemeSettingsCubit<_Variant> themeCubit;
  late List<String> events;
  late int perUserThingsCreated;

  setUp(() {
    authService = AnyhooMockAuthService(
      loginDelay: Duration.zero,
      logoutDelay: Duration.zero,
      userDataGenerator: (email) => {'id': 'user-for-$email'},
    );
    authCubit = AnyhooAuthCubit<_User>(authService: authService, converter: _UserConverter());
    repositories = _Repositories();
    themeCubit = ThemeSettingsCubit<_Variant>(
      InMemoryThemeSettingsRepository(const ThemeSettingsState(variant: _Variant.navy)),
    );
    events = [];
    perUserThingsCreated = 0;
  });

  // The mock auth service delivers its events on the real event loop, so give it a moment.
  Future<void> signIn(WidgetTester tester) => tester.runAsync(() async {
    await authService.loginWithEmailAndPassword('a@b.c', 'secret');
    await Future<void>.delayed(const Duration(milliseconds: 20));
  });

  Future<void> signOut(WidgetTester tester) => tester.runAsync(() async {
    await authService.logout();
    await Future<void>.delayed(const Duration(milliseconds: 20));
  });

  Widget buildShell({
    bool isStaging = false,
    List<AnyhooFeature> features = const [],
    void Function(BuildContext context)? onPage,
  }) {
    final loggingCubit = LoggingCubit(maxLogs: 1);
    return AnyhooAppShell<_User, _Config, _Repositories, _Variant, _TestRouter>(
      spec: AppShellSpec(
        title: 'Test app',
        theme: ThemeInfo(
          variants: _Variant.values,
          fallbackVariant: _Variant.navy,
          lightTheme: (variant) => ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: variant == _Variant.navy ? Colors.indigo : Colors.green),
          ),
          darkTheme: (variant) => ThemeData.dark(),
        ),
        logging: LoggingInfo(
          cubit: loggingCubit,
          configuration: LoggingConfiguration(
            logLevel: Level.OFF,
            loggersAtInfo: const [],
            loggersAtWarning: const [],
            loggersAtSevere: const [],
            loggingCubit: loggingCubit,
          ),
        ),
        routerBuilder: (auth) {
          events.add('router built');
          return _TestRouter((context) {
            final userId = context.watch<AnyhooAuthCubit<_User>>().state.user?.id;
            // Everything the shell provides, and what the app added on top.
            context.read<_Repositories>();
            context.read<Arguments>();
            context.read<LoggingCubit>();
            context.read<RemoteConfigCubit<_Config>>();
            context.read<ThemeSettingsCubit<_Variant>>();
            context.read<_PerUserThing>();
            onPage?.call(context);
            return Text('user: ${userId ?? 'nobody'}', textDirection: TextDirection.ltr);
          });
        },
        providers: ProvidersInfo(
          repositories: (repositories) => [
            RepositoryProvider<_PerUserThing>(create: (_) => _PerUserThing(() => perUserThingsCreated++)..created()),
          ],
        ),
        features: features,
        wrapApp: (context, router, app) {
          events.add('wrapped');
          return KeyedSubtree(key: const Key('wrapper'), child: app);
        },
      ),
      isStaging: isStaging,
      authCubit: authCubit,
      arguments: Arguments(),
      repositories: repositories,
      remoteConfigCubit: RemoteConfigCubit<_Config>(
        service: FakeAnyhooRemoteConfigService(),
        initialValues: const _Config(),
      ),
      themeSettingsCubit: themeCubit,
    );
  }

  testWidgets('provides the shell cubits and the app providers to the router', (tester) async {
    await tester.pumpWidget(buildShell());
    await tester.pumpAndSettle();

    // The router page reads every provider; a missing one would have thrown.
    expect(tester.takeException(), isNull);
    expect(find.text('user: nobody'), findsOneWidget);
    expect(find.byKey(const Key('wrapper')), findsOneWidget);
  });

  testWidgets('registers the providers of the features', (tester) async {
    _FeatureThing? thing;
    await tester.pumpWidget(
      buildShell(
        features: [_Feature()],
        onPage: (context) {
          thing = context.read<_FeatureThing>();
          context.read<_FeatureCubit>();
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(thing, isNotNull);
  });

  testWidgets('builds the router once and keeps the wrapper across sign-in changes', (tester) async {
    await tester.pumpWidget(buildShell());
    await tester.pumpAndSettle();
    final wrapperBefore = tester.element(find.byKey(const Key('wrapper')));

    await signIn(tester);
    await tester.pumpAndSettle();

    expect(find.text('user: user-for-a@b.c'), findsOneWidget);
    expect(events.where((e) => e == 'router built'), hasLength(1));
    expect(tester.element(find.byKey(const Key('wrapper'))), same(wrapperBefore));
  });

  testWidgets('tells the repositories who is signed in', (tester) async {
    await tester.pumpWidget(buildShell());
    await tester.pumpAndSettle();
    await signIn(tester);
    await tester.pumpAndSettle();
    await signOut(tester);
    await tester.pumpAndSettle();

    expect(repositories.boundUsers.first, isNull);
    expect(repositories.boundUsers, contains('user-for-a@b.c'));
    expect(repositories.boundUsers.last, isNull);
  });

  testWidgets('rebuilds the app providers for each signed-in user', (tester) async {
    await tester.pumpWidget(buildShell());
    await tester.pumpAndSettle();
    final createdSignedOut = perUserThingsCreated;

    await signIn(tester);
    await tester.pumpAndSettle();

    expect(perUserThingsCreated, greaterThan(createdSignedOut));
  });

  testWidgets('adds (Staging) to the title only in staging', (tester) async {
    await tester.pumpWidget(buildShell());
    await tester.pumpAndSettle();
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).title, 'Test app');

    await tester.pumpWidget(buildShell(isStaging: true));
    await tester.pumpAndSettle();
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).title, 'Test app (Staging)');
  });

  testWidgets('shows the staging banner over the pages only in staging', (tester) async {
    await tester.pumpWidget(buildShell());
    await tester.pumpAndSettle();
    expect(find.byType(StagingBanner), findsNothing);

    await tester.pumpWidget(buildShell(isStaging: true));
    await tester.pumpAndSettle();
    expect(find.byType(StagingBanner), findsOneWidget);
  });

  testWidgets('follows the saved theme and mode', (tester) async {
    await tester.pumpWidget(buildShell());
    await tester.pumpAndSettle();
    MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));
    final navy = app().theme!.colorScheme.primary;
    expect(app().themeMode, ThemeMode.system);

    await themeCubit.setVariant(_Variant.forest);
    await themeCubit.setMode(ThemeMode.dark);
    await tester.pumpAndSettle();

    expect(app().theme!.colorScheme.primary, isNot(navy));
    expect(app().themeMode, ThemeMode.dark);
  });

  group('feature hooks', () {
    testWidgets(
      'wrapApp wraps outside the providers, inside the app\'s own wrapper, and is kept across sign-in changes',
      (tester) async {
        await tester.pumpWidget(buildShell(features: [_HookFeature(events)]));
        await tester.pumpAndSettle();
        final before = tester.element(find.byKey(const Key('hook wrapApp')));

        await signIn(tester);
        await tester.pumpAndSettle();

        expect(events.where((e) => e.startsWith('hook wrapApp router=_TestRouter')), isNotEmpty);
        expect(
          find.descendant(of: find.byKey(const Key('wrapper')), matching: find.byKey(const Key('hook wrapApp'))),
          findsOneWidget,
        );
        expect(tester.element(find.byKey(const Key('hook wrapApp'))), same(before));
      },
    );

    testWidgets('the first feature is the outermost', (tester) async {
      await tester.pumpWidget(
        buildShell(
          features: [
            _HookFeature(events, name: 'first'),
            _HookFeature(events, name: 'second'),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: find.byKey(const Key('first wrapApp')), matching: find.byKey(const Key('second wrapApp'))),
        findsOneWidget,
      );
      expect(
        find.descendant(of: find.byKey(const Key('first below')), matching: find.byKey(const Key('second below'))),
        findsOneWidget,
      );
    });

    testWidgets('wrapBelowProviders can read the providers, and starts again for each signed-in user', (tester) async {
      await tester.pumpWidget(buildShell(features: [_HookFeature(events)]));
      await tester.pumpAndSettle();
      expect(events.where((e) => e == 'hook started'), hasLength(1));

      await signIn(tester);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(events.where((e) => e == 'hook started').length, greaterThan(1));
    });

    testWidgets('a feature that does not use the hooks changes nothing', (tester) async {
      await tester.pumpWidget(buildShell(features: [_Feature()]));
      await tester.pumpAndSettle();

      expect(find.text('user: nobody'), findsOneWidget);
    });
  });
}
