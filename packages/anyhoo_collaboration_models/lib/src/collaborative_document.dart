import 'package:anyhoo_collaboration_models/src/typedefs.dart';

/// A document whose readers are the user ids in [accessIds].
abstract class CollaborativeDocument {
  String get id;

  String get title;
  String? get description;
  Name get ownerName;
  UserId get ownerId;

  String get collection;

  /// Users who may read this document. Create sets this to `[ownerId]`.
  /// The collaboration-sync function maintains it after that.
  List<UserId> get accessIds;
}
