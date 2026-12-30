/// Receive what is shared to the app from the system share sheet, and save it through a cloud function.
/// `SharingFeature` lists it in an app's feature list.
library;

// Apps use SharedMediaFile and SharedMediaType without depending on receive_sharing_intent themselves.
export 'package:receive_sharing_intent/receive_sharing_intent.dart' show SharedMediaFile, SharedMediaType;

export 'src/feature/sharing_feature.dart';
export 'src/share_intent_listener.dart';
export 'src/shared_content_client.dart';
export 'src/shared_content_request.dart';
export 'src/shared_save_result.dart';
