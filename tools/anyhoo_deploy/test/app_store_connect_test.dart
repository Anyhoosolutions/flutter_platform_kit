import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anyhoo_deploy/anyhoo_deploy.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  test('derToRawSignature strips DER padding and pads short integers', () {
    final r = [0x00, ...List.filled(32, 0xff)]; // 33 bytes, leading zero
    final s = [0x01, 0x02]; // short
    final der = [
      0x30, 4 + r.length + s.length, //
      0x02, r.length, ...r, //
      0x02, s.length, ...s,
    ];
    final raw = derToRawSignature(der);
    expect(raw.length, 64);
    expect(raw.sublist(0, 32), List.filled(32, 0xff));
    expect(raw.sublist(32, 62), List.filled(30, 0));
    expect(raw.sublist(62), [1, 2]);
  });

  test('the token carries key id, issuer, audience and a 64-byte signature',
      () async {
    final token = await appStoreConnectToken(
      keyId: 'KID',
      issuerId: 'ISS',
      keyPath: '/k.p8',
      now: DateTime.utc(2026, 12, 7),
      sign: (path, input) async =>
          Uint8List.fromList([0x30, 8, 0x02, 2, 1, 2, 0x02, 2, 3, 4]),
    );
    final parts = token.split('.');
    Map<String, Object?> decode(String s) =>
        jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(s))))
            as Map<String, Object?>;
    expect(decode(parts[0]), {'alg': 'ES256', 'kid': 'KID', 'typ': 'JWT'});
    expect(decode(parts[1])['iss'], 'ISS');
    expect(decode(parts[1])['aud'], 'appstoreconnect-v1');
    expect(base64Url.decode(base64Url.normalize(parts[2])).length, 64);
  });

  group('AppStoreConnectLookup', () {
    late Directory home;
    late Map<String, String> env;
    setUp(() {
      home = Directory.systemTemp.createTempSync('asc_home');
      Directory('${home.path}/.private_keys').createSync();
      File('${home.path}/.private_keys/AuthKey_KID.p8').writeAsStringSync('x');
      env = {'ASC_KEY_ID': 'KID', 'ASC_ISSUER_ID': 'ISS', 'HOME': home.path};
    });
    tearDown(() => home.deleteSync(recursive: true));

    AppStoreConnectLookup lookup(http.Client client,
            {Map<String, String>? environment, List<String>? log}) =>
        AppStoreConnectLookup(
          environment: environment ?? env,
          client: client,
          clock: () => DateTime.utc(2026, 12, 7),
          signer: (_, __) async =>
              Uint8List.fromList([0x30, 8, 0x02, 2, 1, 2, 0x02, 2, 3, 4]),
          log: log?.add,
        );

    test('finds the app, then the highest build across pages', () async {
      final seen = <Uri>[];
      final client = MockClient((request) async {
        seen.add(request.url);
        expect(request.headers['Authorization'], startsWith('Bearer '));
        if (request.url.path == '/v1/apps') {
          expect(request.url.queryParameters['filter[bundleId]'], 'com.x.app');
          return http.Response(
              jsonEncode({
                'data': [
                  {'id': '42'}
                ]
              }),
              200);
        }
        if (request.url.queryParameters['page'] == '2') {
          return http.Response(
              jsonEncode({
                'data': [
                  {
                    'attributes': {'version': '9'}
                  }
                ]
              }),
              200);
        }
        expect(request.url.queryParameters['filter[app]'], '42');
        return http.Response(
            jsonEncode({
              'data': [
                {
                  'attributes': {'version': '4'}
                },
                {
                  'attributes': {'version': '12'}
                },
              ],
              'links': {
                'next': 'https://api.appstoreconnect.apple.com/v1/builds?page=2'
              },
            }),
            200);
      });
      expect(await lookup(client).latestBuildNumber(bundleId: 'com.x.app'), 12);
      expect(seen.length, 3);
    });

    test('no builds yet is 0; an unknown app, a 403 or no key is null',
        () async {
      final empty = MockClient((r) async => r.url.path == '/v1/apps'
          ? http.Response(
              jsonEncode({
                'data': [
                  {'id': '1'}
                ]
              }),
              200)
          : http.Response(jsonEncode({'data': []}), 200));
      expect(await lookup(empty).latestBuildNumber(bundleId: 'a'), 0);

      final log = <String>[];
      final unknown =
          MockClient((r) async => http.Response(jsonEncode({'data': []}), 200));
      expect(await lookup(unknown, log: log).latestBuildNumber(bundleId: 'a'),
          isNull);
      expect(log.single, contains('No App Store Connect app'));

      final denied = MockClient((r) async => http.Response('no', 403));
      expect(await lookup(denied, log: log).latestBuildNumber(bundleId: 'a'),
          isNull);

      expect(
          await lookup(denied, environment: {'HOME': home.path})
              .latestBuildNumber(bundleId: 'a'),
          isNull);
      expect(lookup(denied, environment: {'HOME': home.path}).hasCredentials,
          isFalse);
      expect(lookup(denied).hasCredentials, isTrue);
    });
  });
}
