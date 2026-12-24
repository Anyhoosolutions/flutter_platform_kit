import 'package:anyhoo_min_version/anyhoo_min_version.dart';
import 'package:anyhoo_remote_config/anyhoo_remote_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

const _german = UpdateRequiredStrings(
  title: 'Aktualisierung erforderlich, bitte jetzt installieren',
  body:
      'Diese Version der Anwendung wird nicht mehr unterstützt. Bitte aktualisieren Sie die Anwendung auf die neueste Version, um sie weiterhin verwenden zu können.',
  button: 'Jetzt im Store aktualisieren',
  bannerText: 'Eine neue Version der Anwendung ist verfügbar und kann installiert werden.',
  later: 'Später',
);

Widget _gate(BuildContext context, Map<String, String> values) {
  final longStrings = context.knobs.boolean(label: 'German-sized strings');
  final cubit = VersionGateCubit(
    service: FakeAnyhooRemoteConfigService(values: values),
    currentVersion: '1.0.0',
    platform: MinVersionPlatform.android,
  );
  return BlocProvider.value(
    value: cubit,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (context, child) => VersionGate(
        strings: longStrings ? _german : const UpdateRequiredStrings(),
        logo: const FlutterLogo(size: 72),
        onOpenStore: () async => true,
        child: child!,
      ),
      home: const Scaffold(body: Center(child: Text('The app'))),
    ),
  );
}

@widgetbook.UseCase(name: 'Allowed', type: VersionGate, path: 'anyhoo_min_version')
Widget allowed(BuildContext context) => _gate(context, const {});

@widgetbook.UseCase(name: 'Update recommended', type: VersionGate, path: 'anyhoo_min_version')
Widget recommended(BuildContext context) => _gate(context, const {'recommended_version': '2.0.0'});

@widgetbook.UseCase(name: 'Update required', type: VersionGate, path: 'anyhoo_min_version')
Widget required(BuildContext context) => _gate(context, const {'min_version': '2.0.0'});
