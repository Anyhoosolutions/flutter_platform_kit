import 'package:anyhoo_app_shell/anyhoo_app_shell.dart';
import 'package:anyhoo_firebase/anyhoo_firebase.dart';
import 'package:anyhoo_sharing/src/share_intent_listener.dart';
import 'package:anyhoo_sharing/src/shared_content_client.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart' show SharedMediaFile;

/// Sharing to the app as one entry in an app's feature list: the [ShareIntentListener] around the whole app, and the
/// [SharedContentClient] that saves a share through the cloud function, provided to the app.
///
/// [AppRouter] is the app's router config, the type its `routerBuilder` returns. [onShared] gets it, so the app can show
/// its page for the share (the page is the app's, because it uses the app's strings). The app reads the client with
/// `context.read<SharedContentClient>()` and calls `save`.
///
/// The function URL is the emulator's when [useEmulator] is on (then [emulatorProjectId] and [emulatorPort] are needed),
/// and [deployedUrl] otherwise. Both default to the `--dart-define`s `USE_FIREBASE_EMULATOR` and
/// `PARSE_AND_SAVE_SHARED_CONTENT_URL`. A deployed build without the URL gets a client that answers every save with that
/// message, which the app shows, so the app starts without it.
class SharingFeature<AppRouter extends RouterConfig<Object>> extends AnyhooFeature {
  SharingFeature({
    required this.onShared,
    required this.idToken,
    this.emulatorProjectId,
    this.emulatorPort,
    this.functionName = 'parse-and-save-shared-content',
    this.useEmulator = const bool.fromEnvironment('USE_FIREBASE_EMULATOR'),
    this.deployedUrl = const String.fromEnvironment('PARSE_AND_SAVE_SHARED_CONTENT_URL'),
    this.source,
    this.clientOf,
  }) : assert(
         clientOf != null || !useEmulator || (emulatorProjectId != null && emulatorPort != null),
         'SharingFeature needs emulatorProjectId and emulatorPort when it uses the emulator.',
       );

  /// Called with the app's router and the shared items, when something is shared to the app, whether it was closed or
  /// running. The same share twice within two seconds is reported once.
  final void Function(AppRouter router, List<SharedMediaFile> files) onShared;

  /// The signed-in user's Firebase ID token, which the function checks. For example
  /// `() async => FirebaseAuth.instance.currentUser?.getIdToken()`. The package has no `firebase_auth` dependency.
  final Future<String?> Function() idToken;

  /// The Firebase project and Functions emulator port, used when [useEmulator] is on.
  final String? emulatorProjectId;
  final int? emulatorPort;

  /// The name of the cloud function that parses and saves a share.
  final String functionName;

  /// Points the client at the Functions emulator instead of [deployedUrl].
  final bool useEmulator;

  /// The Gen2 Cloud Run URL that `firebase deploy` prints for [functionName].
  final String deployedUrl;

  /// Replaces the system share sheet as the source of shares. For tests.
  final ShareIntentSource? source;

  /// Use this client instead of the one for [functionName]. [context] is below the app's own repository providers.
  final SharedContentClient Function(BuildContext context)? clientOf;

  // Kept here so a sign-out, which rebuilds the providers, does not make a second client.
  late final SharedContentClient _client = _createClient();

  SharedContentClient _createClient() {
    try {
      return SharedContentClient(
        endpoint: cloudFunctionUri(
          functionName: functionName,
          useEmulator: useEmulator,
          emulatorPort: emulatorPort,
          emulatorProjectId: emulatorProjectId,
          deployedUrl: deployedUrl,
          deployedUrlName: 'PARSE_AND_SAVE_SHARED_CONTENT_URL',
        ),
        idToken: idToken,
      );
    } on StateError catch (error) {
      return SharedContentClient(endpoint: null, idToken: idToken, notConfiguredMessage: error.message);
    }
  }

  @override
  List<RepositoryProvider<dynamic>> repositories() => [
    RepositoryProvider<SharedContentClient>(create: (context) => clientOf?.call(context) ?? _client),
  ];

  @override
  Widget wrapApp(BuildContext context, RouterConfig<Object> router, Widget app) =>
      ShareIntentListener(source: source, onShared: (files) => onShared(router as AppRouter, files), child: app);
}
