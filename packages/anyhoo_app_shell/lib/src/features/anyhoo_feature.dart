import 'package:anyhoo_auth/anyhoo_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Builds the page of a [FeatureRoute].
///
/// [parameters] holds the `:name` parts of the path. [extra] is whatever the app passed when it navigated in-app, and
/// is null when the page was opened from a link.
typedef FeaturePageBuilder = Widget Function(BuildContext context, Map<String, String> parameters, Object? extra);

/// A page a feature adds, described without naming a router.
///
/// Kit packages cannot add to an app's route types, so the app has one route of its own that carries a location and
/// asks [AnyhooFeatures.match] for the page.
class FeatureRoute {
  const FeatureRoute({required this.path, required this.builder});

  /// Such as `/invite/:code`. A segment starting with `:` matches any one segment and becomes a parameter.
  final String path;

  final FeaturePageBuilder builder;

  /// The parameters when [uri] is this route, or null when it is not.
  Map<String, String>? match(Uri uri) {
    final pattern = _segments(Uri.parse(path));
    final actual = _segments(uri);
    if (pattern.length != actual.length) return null;
    final parameters = <String, String>{};
    for (var i = 0; i < pattern.length; i++) {
      if (pattern[i].startsWith(':')) {
        parameters[pattern[i].substring(1)] = actual[i];
      } else if (pattern[i] != actual[i]) {
        return null;
      }
    }
    return parameters;
  }

  static List<String> _segments(Uri uri) => [
    for (final segment in uri.pathSegments)
      if (segment.isNotEmpty) segment,
  ];
}

/// Everything one feature kit adds to an app: its repositories, its app-wide cubits and its pages.
///
/// An app lists its features once, in `AppShellSpec.features`, and `AnyhooAppShell` registers their providers.
///
/// Repositories are created below the app's own, so a feature can read what the app provides there (a
/// `FirestoreService`, say) with `context.read`. Each feature documents what it needs.
abstract class AnyhooFeature {
  const AnyhooFeature();

  /// Rebuilt for each signed-in user, like the app's own repository providers.
  List<RepositoryProvider<dynamic>> repositories() => const [];

  /// App-wide cubits. They are created above the app's own, so the app's cubits can read them.
  List<BlocProvider<dynamic>> blocs(AnyhooAuthCubit<dynamic> authCubit) => const [];

  List<FeatureRoute> routes() => const [];

  /// Wraps the whole app, outside the providers, so it is not rebuilt when the signed-in user changes. For things that
  /// listen for the whole life of the app and need the router, such as the share-intent listener. [router] is what the
  /// app's `routerBuilder` returned. The first feature in the list is the outermost, and the app's own
  /// `AppShellSpec.wrapApp` wraps them all.
  Widget wrapApp(BuildContext context, RouterConfig<Object> router, Widget app) => app;

  /// Wraps what is below the providers, around the `MaterialApp`, so [context] can read the repositories and cubits of
  /// the app and of every feature. For things that must start when the app has them: return a widget that starts them in
  /// `initState`. Rebuilt for every signed-in user, like the providers, so a feature that must start only once keeps
  /// track of that itself. The first feature in the list is the outermost.
  Widget wrapBelowProviders(BuildContext context, Widget child) => child;
}

/// The page found for a location.
class FeatureMatch {
  const FeatureMatch(this.route, this.parameters);

  final FeatureRoute route;
  final Map<String, String> parameters;

  Widget build(BuildContext context, {Object? extra}) => route.builder(context, parameters, extra);
}

/// The app's features, asked as one.
extension AnyhooFeatures on List<AnyhooFeature> {
  /// The page for [uri] from the first feature that has one, or null.
  FeatureMatch? match(Uri uri) {
    for (final feature in this) {
      for (final route in feature.routes()) {
        final parameters = route.match(uri);
        if (parameters != null) return FeatureMatch(route, parameters);
      }
    }
    return null;
  }
}
