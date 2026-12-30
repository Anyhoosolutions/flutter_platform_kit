import 'package:anyhoo_address_search/src/fake_geocoding_repository.dart';
import 'package:anyhoo_address_search/src/geocoding_repository.dart';
import 'package:anyhoo_address_search/src/http_geocoding_repository.dart';
import 'package:anyhoo_address_search/src/search_addresses_uri.dart';
import 'package:anyhoo_app_shell/anyhoo_app_shell.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Address search as one entry in an app's feature list: the [GeocodingRepository] the `AddressSearchSheet` reads.
///
/// There is no page or cubit to register. The app opens the sheet where it wants a place picked, with
/// `AddressSearchSheet.show(context, strings: ...)`, and the sheet reads the repository from here.
///
/// With [fake] the repository is a [FakeGeocodingRepository], for the fake environment, widgetbook and tests.
/// Otherwise it is an [HttpGeocodingRepository] for the `searchAddresses` function, which needs [idToken]. The function
/// URL is the emulator's when [useEmulator] is on (then [emulatorProjectId] and [emulatorPort] are needed), and
/// [deployedUrl] otherwise. Both default to the `--dart-define`s `USE_FIREBASE_EMULATOR` and `SEARCH_ADDRESSES_URL`.
class AddressSearchFeature extends AnyhooFeature {
  AddressSearchFeature({
    this.idToken,
    this.emulatorProjectId,
    this.emulatorPort,
    this.fake = false,
    this.useEmulator = const bool.fromEnvironment('USE_FIREBASE_EMULATOR'),
    this.deployedUrl = const String.fromEnvironment('SEARCH_ADDRESSES_URL'),
    this.repositoryOf,
  }) : assert(
         fake || repositoryOf != null || idToken != null,
         'AddressSearchFeature needs an idToken, unless it is fake or given a repositoryOf.',
       ),
       assert(
         fake || repositoryOf != null || !useEmulator || (emulatorProjectId != null && emulatorPort != null),
         'AddressSearchFeature needs emulatorProjectId and emulatorPort when it uses the emulator.',
       );

  /// The signed-in user's Firebase ID token, which the function checks. For example
  /// `() async => FirebaseAuth.instance.currentUser?.getIdToken()`. The package has no Firebase dependency.
  final Future<String?> Function()? idToken;

  /// The Firebase project and Functions emulator port, used when [useEmulator] is on. Apps have `demo-<name>` and a port
  /// from `firebase.json`.
  final String? emulatorProjectId;
  final int? emulatorPort;

  /// Keeps the search in memory, for the fake environment, widgetbook and tests.
  final bool fake;

  /// Points the search at the Functions emulator instead of [deployedUrl].
  final bool useEmulator;

  /// The Gen2 Cloud Run URL that `firebase deploy` prints for `search-addresses`. Empty makes searches fail with
  /// `notConfigured`, which the sheet shows.
  final String deployedUrl;

  /// Use this repository instead of the fake or the HTTP one. [context] is below the app's own repository providers.
  final GeocodingRepository Function(BuildContext context)? repositoryOf;

  // Kept here so a sign-out, which rebuilds the providers, does not reset the fake.
  late final _fake = FakeGeocodingRepository();

  @override
  List<RepositoryProvider<dynamic>> repositories() => [
    RepositoryProvider<GeocodingRepository>(
      create: (context) =>
          repositoryOf?.call(context) ??
          (fake
              ? _fake
              : HttpGeocodingRepository(
                  endpoint: searchAddressesUri(
                    useEmulator: useEmulator,
                    deployedUrl: deployedUrl,
                    emulatorProjectId: emulatorProjectId ?? '',
                    emulatorPort: emulatorPort ?? 0,
                  ),
                  idToken: idToken!,
                )),
    ),
  ];
}
