/// Flutter side of collaboration: repositories, invite links and cubits.
///
/// The pages (share sheet, accept-invite page) stay in each app because they use the app's strings and router. Add
/// `CollaborationFeature` to the app's feature list to wire the rest.
library;

export 'package:anyhoo_collaboration_models/anyhoo_collaboration_models.dart';

export 'src/cubit/accept_invite_code_cubit.dart';
export 'src/cubit/accept_invite_code_state.dart';
export 'src/cubit/collaboration_cubit.dart';
export 'src/cubit/collaboration_state.dart';
export 'src/feature/collaboration_feature.dart';
export 'src/link/invite_link_builder.dart';
export 'src/repository/collaborative_document_repository.dart';
export 'src/repository/firestore_collaborative_document_repository.dart';
export 'src/repository/firestore_invite_code_repository.dart';
export 'src/repository/in_memory_repositories.dart';
export 'src/repository/invite_code_repository.dart';
