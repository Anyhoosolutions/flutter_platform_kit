import 'dart:convert';

import 'package:anyhoo_functions_core/anyhoo_functions_core.dart';
import 'package:anyhoo_quota_functions/anyhoo_quota_functions.dart';
import 'package:anyhoo_quota_functions/request_auth.dart' show isFunctionsEmulator;
import 'package:firebase_functions/logger.dart';
import 'package:shelf/shelf.dart';

import 'fake_address_search.dart';
import 'geoapify_geocoder.dart';
import 'search_addresses.dart';

/// The whole `searchAddresses` function: Geoapify (fixed places on the emulator), the `geocoding` quota and
/// [handleSearchAddresses].
///
/// [store], [apiKey] and [authenticate] are functions because the Admin SDK and secrets are only available while a
/// request is being served. The app keeps its own `firebase.https.onRequest(name: 'searchAddresses', ...)`:
/// `firebase_functions` builds its deploy manifest from the app's own source, so the registration cannot move into a
/// kit.
///
/// ```dart
/// firebase.https.onRequest(
///   name: 'searchAddresses',
///   options: HttpsOptions(cors: const Cors(['*']), invoker: const Invoker.public(), secrets: [GEOAPIFY_API_KEY]),
///   searchAddressesHandler(
///     store: () => FirestoreDocumentStore(firebase.adminApp.firestore()),
///     apiKey: () => GEOAPIFY_API_KEY.value(),
///     authenticate: (request) => requireFirebaseUid(request, firebase.adminApp),
///   ),
/// );
/// ```
///
/// An empty [apiKey] outside the emulator gets a 500. On the emulator [apiKey] is not read. [useFake] defaults to
/// [isFunctionsEmulator].
Future<Response> Function(Request) searchAddressesHandler({
  required DocumentStore Function() store,
  required String Function() apiKey,
  required Future<String?> Function(Request request) authenticate,
  bool Function() useFake = isFunctionsEmulator,
}) {
  return (Request request) async {
    final AddressSearch search;
    if (useFake()) {
      search = searchFakeAddresses;
    } else {
      final key = apiKey();
      if (key.isEmpty) {
        logger.error('searchAddresses: GEOAPIFY_API_KEY is not configured');
        return Response.internalServerError(
          body: jsonEncode({'error': 'Address search is not configured'}),
          headers: {'content-type': 'application/json'},
        );
      }
      search = GeoapifyGeocoder(apiKey: key).search;
    }
    return handleSearchAddresses(
      request,
      authenticate: authenticate,
      service: AddressSearchService(
        consumeQuota: quotaServiceConsumer(QuotaService(store: store())),
        search: search,
      ),
    );
  };
}
