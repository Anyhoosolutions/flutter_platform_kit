import 'dart:convert';

import 'package:firebase_functions/logger.dart';
import 'package:shelf/shelf.dart';

import 'notification_sender.dart';

/// The HTTP handler for `pruneStaleDevices`: runs [NotificationSender.pruneStaleDevices] and answers
/// `{"removed": <count>}`. Call it from a daily or weekly schedule.
///
/// It does no checks of its own, so wrap it in `internalOnly` from `anyhoo_functions_core`. [sender] is a function
/// because the Admin SDK is only available inside a running function. The app keeps its own
/// `firebase.https.onRequest(name: 'pruneStaleDevices', ...)`: `firebase_functions` builds its deploy manifest from
/// the app's own source, so the registration cannot move into a kit.
///
/// ```dart
/// firebase.https.onRequest(
///   name: 'pruneStaleDevices',
///   options: HttpsOptions(invoker: Invoker.public(), secrets: [INTERNAL_SECRET_KEY]),
///   internalOnly(() => INTERNAL_SECRET_KEY.value(), pruneStaleDevicesHandler(sender: () => sender(firebase))),
/// );
/// ```
Future<Response> Function(Request) pruneStaleDevicesHandler({
  required NotificationSender Function() sender,
  Duration maxAge = NotificationSender.defaultMaxAge,
}) {
  return (Request request) async {
    final removed = await sender().pruneStaleDevices(maxAge: maxAge);
    logger.info('pruneStaleDevices: done', {'removed': removed});
    return Response.ok(jsonEncode({'removed': removed}), headers: {'content-type': 'application/json'});
  };
}
