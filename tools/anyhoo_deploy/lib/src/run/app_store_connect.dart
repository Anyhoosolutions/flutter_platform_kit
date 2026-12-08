import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

/// Finds the highest build number already uploaded to TestFlight for an app,
/// so the next upload can be numbered above it.
abstract class LatestTestflightBuildLookup {
  /// Highest build number of [bundleId]'s uploads (0 when there are none), or
  /// null when it could not be read (no credentials, no permission, network).
  Future<int?> latestBuildNumber({required String bundleId});
}

/// Signs [input] with the ES256 private key at [keyPath]; returns the DER
/// signature `openssl` produces.
typedef Es256Signer = Future<Uint8List> Function(
    String keyPath, List<int> input);

Future<Uint8List> _opensslSign(String keyPath, List<int> input) async {
  final process =
      await Process.start('openssl', ['dgst', '-sha256', '-sign', keyPath]);
  process.stdin.add(input);
  await process.stdin.close();
  final out = await process.stdout.fold<List<int>>([], (a, b) => a..addAll(b));
  final code = await process.exitCode;
  if (code != 0) throw StateError('openssl exited with $code');
  return Uint8List.fromList(out);
}

/// DER `SEQUENCE { INTEGER r, INTEGER s }` to the raw 64-byte `r || s` form a
/// JWT wants.
Uint8List derToRawSignature(List<int> der) {
  var i = 2;
  if (der[1] >= 0x80) i += der[1] & 0x7f;
  final out = BytesBuilder();
  for (var k = 0; k < 2; k++) {
    if (der[i] != 0x02) throw const FormatException('Not an ECDSA signature');
    final length = der[i + 1];
    var value = der.sublist(i + 2, i + 2 + length);
    while (value.length > 32 && value.first == 0) {
      value = value.sublist(1);
    }
    out.add(List<int>.filled(32 - value.length, 0));
    out.add(value);
    i += 2 + length;
  }
  return out.toBytes();
}

String _b64u(List<int> bytes) => base64Url.encode(bytes).replaceAll('=', '');

/// Builds the short-lived App Store Connect API token.
Future<String> appStoreConnectToken({
  required String keyId,
  required String issuerId,
  required String keyPath,
  required DateTime now,
  Es256Signer sign = _opensslSign,
}) async {
  final iat = now.millisecondsSinceEpoch ~/ 1000;
  final head = _b64u(
      utf8.encode(jsonEncode({'alg': 'ES256', 'kid': keyId, 'typ': 'JWT'})));
  final body = _b64u(utf8.encode(jsonEncode({
    'iss': issuerId,
    'iat': iat,
    'exp': iat + 600,
    'aud': 'appstoreconnect-v1',
  })));
  final signature = await sign(keyPath, utf8.encode('$head.$body'));
  return '$head.$body.${_b64u(derToRawSignature(signature))}';
}

/// Reads uploads through the App Store Connect API with the same
/// `ASC_KEY_ID` / `ASC_ISSUER_ID` / `~/.private_keys/AuthKey_<id>.p8` that
/// `xcrun altool` uses (needs a key with the App Manager role or higher).
class AppStoreConnectLookup implements LatestTestflightBuildLookup {
  AppStoreConnectLookup({
    Map<String, String>? environment,
    http.Client? client,
    Es256Signer? signer,
    DateTime Function()? clock,
    this.log,
  })  : _environment = environment ?? Platform.environment,
        _client = client,
        _signer = signer ?? _opensslSign,
        _clock = clock ?? DateTime.now;

  final Map<String, String> _environment;
  final http.Client? _client;
  final Es256Signer _signer;
  final DateTime Function() _clock;
  final void Function(String message)? log;

  String? get _keyId => _environment['ASC_KEY_ID'];
  String? get _issuerId => _environment['ASC_ISSUER_ID'];
  String? get _keyPath {
    final explicit = _environment['ASC_KEY_PATH'];
    if (explicit != null && explicit.isNotEmpty) return explicit;
    final id = _keyId;
    final home = _environment['HOME'];
    if (id == null || home == null) return null;
    return p.join(home, '.private_keys', 'AuthKey_$id.p8');
  }

  /// Whether the credentials needed for a lookup are present.
  bool get hasCredentials {
    final path = _keyPath;
    return (_keyId ?? '').isNotEmpty &&
        (_issuerId ?? '').isNotEmpty &&
        path != null &&
        File(path).existsSync();
  }

  @override
  Future<int?> latestBuildNumber({required String bundleId}) async {
    if (!hasCredentials) {
      log?.call('No App Store Connect credentials (ASC_KEY_ID, ASC_ISSUER_ID '
          'and the .p8 key); cannot look up TestFlight builds.');
      return null;
    }
    final client = _client ?? http.Client();
    try {
      final token = await appStoreConnectToken(
        keyId: _keyId!,
        issuerId: _issuerId!,
        keyPath: _keyPath!,
        now: _clock(),
        sign: _signer,
      );
      final headers = {'Authorization': 'Bearer $token'};

      Future<Map<String, Object?>?> get(Uri uri) async {
        final response = await client.get(uri, headers: headers);
        if (response.statusCode != 200) {
          log?.call('App Store Connect answered ${response.statusCode} for '
              '${uri.path} (the key needs the App Manager role or higher).');
          return null;
        }
        return jsonDecode(response.body) as Map<String, Object?>;
      }

      final apps = await get(Uri.https('api.appstoreconnect.apple.com',
          '/v1/apps', {'filter[bundleId]': bundleId}));
      if (apps == null) return null;
      final appList = apps['data'] as List<Object?>? ?? const [];
      if (appList.isEmpty) {
        log?.call('No App Store Connect app with bundle id $bundleId.');
        return null;
      }
      final appId = (appList.first as Map)['id'] as String;

      var highest = 0;
      Uri? next = Uri.https('api.appstoreconnect.apple.com', '/v1/builds', {
        'filter[app]': appId,
        'limit': '200',
        'sort': '-uploadedDate',
      });
      while (next != null) {
        final page = await get(next);
        if (page == null) return null;
        for (final b in (page['data'] as List<Object?>? ?? const [])) {
          final attributes = (b as Map)['attributes'] as Map?;
          final v = int.tryParse('${attributes?['version']}');
          if (v != null && v > highest) highest = v;
        }
        final link = (page['links'] as Map?)?['next'] as String?;
        next = link == null || link.isEmpty ? null : Uri.parse(link);
      }
      return highest;
    } catch (e) {
      log?.call('TestFlight lookup failed: $e');
      return null;
    } finally {
      if (_client == null) client.close();
    }
  }
}
