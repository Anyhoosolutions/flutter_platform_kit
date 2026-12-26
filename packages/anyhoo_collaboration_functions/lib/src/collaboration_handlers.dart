import 'dart:convert';

import 'package:anyhoo_collaboration_models/anyhoo_collaboration_models.dart';
import 'package:anyhoo_functions_core/anyhoo_functions_core.dart';
import 'package:shelf/shelf.dart';

import 'accept_invite_service.dart';
import 'sync_collaboration_access_service.dart';

/// The HTTP handler for `acceptInvite`: reads an `InviteAcceptance` JSON body and runs
/// [AcceptInviteService.handleAcceptInvite]. A body that is not an acceptance gets a 400.
///
/// [store] is a function because the Admin SDK is only available inside a running function. The app keeps its own
/// `firebase.https.onRequest(name: 'acceptInvite', ...)`: `firebase_functions` builds its deploy manifest from the
/// app's own source, so the registration cannot move into a kit.
///
/// ```dart
/// firebase.https.onRequest(
///   name: 'acceptInvite',
///   options: HttpsOptions(invoker: Invoker.public(), secrets: [INTERNAL_SECRET_KEY]),
///   internalOnly(
///     () => INTERNAL_SECRET_KEY.value(),
///     acceptInviteHandler(store: () => FirestoreDocumentStore(firebase.adminApp.firestore())),
///   ),
/// );
/// ```
///
/// [customHandlers] are by `targetCollection`, for invites that join something other than a collaborative document.
Future<Response> Function(Request) acceptInviteHandler({
  required DocumentStore Function() store,
  Map<String, CustomInviteHandler> customHandlers = const {},
}) {
  return (Request request) async {
    final InviteAcceptance acceptance;
    try {
      acceptance = await readJson(request, InviteAcceptance.fromJson);
    } on FormatException catch (e) {
      return _error(400, e.message);
    }
    return AcceptInviteService(store: store(), customHandlers: customHandlers).handleAcceptInvite(acceptance);
  };
}

/// The HTTP handler for `syncCollaborationAccess`: the body has `path`, `before` and `after`, as sent by the trigger on
/// `{collection}/{id}/collaboration/info`. Runs [SyncCollaborationAccessService.sync]. A missing `path` gets a 400.
///
/// See [acceptInviteHandler] for how the app registers it.
Future<Response> Function(Request) syncCollaborationAccessHandler({required DocumentStore Function() store}) {
  return (Request request) async {
    final Object? body;
    try {
      body = jsonDecode(await request.readAsString());
    } on FormatException {
      return _error(400, 'the body is not JSON');
    }
    final path = body is Map ? body['path'] : null;
    if (body is! Map || path is! String || path.isEmpty) {
      return _error(400, 'path is required');
    }
    await SyncCollaborationAccessService(
      store: store(),
    ).sync(path: path, before: _objectMap(body['before']), after: _objectMap(body['after']));
    return Response.ok(jsonEncode({'message': 'synced', 'path': path}), headers: {'content-type': 'application/json'});
  };
}

Map<String, dynamic>? _objectMap(Object? value) => value is Map ? Map<String, dynamic>.from(value) : null;

Response _error(int status, String message) =>
    Response(status, body: jsonEncode({'error': message}), headers: {'content-type': 'application/json'});
