import 'package:anyhoo_app_shell/anyhoo_app_shell.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _Feature extends AnyhooFeature {
  const _Feature(this.paths);

  final List<String> paths;

  @override
  List<FeatureRoute> routes() => [
    for (final path in paths) FeatureRoute(path: path, builder: (_, _, _) => const SizedBox()),
  ];
}

void main() {
  const features = <AnyhooFeature>[
    _Feature(['/share']),
    _Feature(['/invite/:code']),
  ];

  test('matches a fixed path', () {
    final match = features.match(Uri.parse('/share'))!;
    expect(match.route.path, '/share');
    expect(match.parameters, isEmpty);
  });

  test('takes a parameter from the path, ignoring a trailing slash and the query', () {
    final match = features.match(Uri.parse('https://app.example.com/invite/abc123/?utm=x'))!;
    expect(match.parameters, {'code': 'abc123'});
  });

  test('other paths do not match', () {
    expect(features.match(Uri.parse('/invite')), isNull);
    expect(features.match(Uri.parse('/invite/a/b')), isNull);
    expect(features.match(Uri.parse('/settings')), isNull);
  });
}
