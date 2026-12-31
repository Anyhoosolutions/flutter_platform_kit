import 'dart:io';

import 'package:anyhoo_deploy/secrets.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  late Directory root;
  late List<String> log;
  final calls = <List<String>>[];
  var exitCode = 0;

  File file(String path) => File(p.join(root.path, path));
  void write(String path, String content) => file(path)
    ..createSync(recursive: true)
    ..writeAsStringSync(content);

  Secrets secrets() => Secrets(
        root: root.path,
        log: log.add,
        sops: (args, {required workingDirectory, environment}) async {
          calls.add(args);
          // Like sops, the output file exists even when it fails part way.
          File(args[args.indexOf('--output') + 1]).writeAsStringSync(exitCode == 0 ? 'new' : '');
          return ProcessResult(0, exitCode, '', 'no matching key');
        },
      );

  setUp(() {
    root = Directory.systemTemp.createTempSync('secrets_test');
    log = [];
    calls.clear();
    exitCode = 0;
    write(defaultSecretsConfig, '# comment\n|.env|.|\n|g.json|app|\n|I.plist|app/ios|ios|\n');
    write('.sops.yaml', 'creation_rules: []');
  });
  tearDown(() => root.deleteSync(recursive: true));

  test('parses names, directories and tags', () {
    final entries = secrets().entries();
    expect(entries.map((e) => e.path), ['.env', 'app/g.json', 'app/ios/I.plist']);
    expect(entries.last.tags, ['ios']);
    expect(entries.last.encryptedPath, 'secrets/app/ios/I.plist.enc');
    expect(() => parseSecretsConfig('|only-a-name|'), throwsFormatException);
  });

  test('decrypt names the input type and skips what was never encrypted', () async {
    write('secrets/.env.enc', 'x');
    write('secrets/app/ios/I.plist.enc', 'x');
    expect(await secrets().decrypt(), isTrue);
    expect(calls.map((c) => c.take(3).join(' ')), [
      '-d --input-type=dotenv --output-type=dotenv',
      '-d --input-type=json --output-type=binary',
    ]);
    expect(file('.env').readAsStringSync(), 'new');
    expect(log, contains('skipped    app/g.json (no secrets/app/g.json.enc)'));
  });

  test('decrypt leaves out other tags', () async {
    write('secrets/app/ios/I.plist.enc', 'x');
    await secrets().decrypt(tags: {'web'});
    expect(calls, isEmpty);
  });

  test('a failed decrypt keeps the old file and is reported', () async {
    write('secrets/app/g.json.enc', 'x');
    write('app/g.json', 'old');
    exitCode = 128;
    expect(await secrets().decrypt(), isFalse);
    expect(file('app/g.json').readAsStringSync(), 'old');
    expect(file('app').parent.listSync(recursive: true).where((f) => f.path.endsWith('.anyhoo-tmp')), isEmpty);
    expect(log, contains('FAILED     app/g.json: no matching key'));
  });

  test('a failed encrypt leaves no encrypted file', () async {
    write('app/g.json', '{}');
    exitCode = 1;
    expect(await secrets().encrypt(), isFalse);
    expect(file('secrets/app/g.json.enc').existsSync(), isFalse);
  });

  test('encrypt skips unchanged files but redoes an empty one', () async {
    write('app/g.json', '{}');
    final past = DateTime.now().subtract(const Duration(hours: 1));
    file('app/g.json').setLastModifiedSync(past);
    file('.sops.yaml').setLastModifiedSync(past);
    write('secrets/app/g.json.enc', 'done');
    expect(await secrets().encrypt(), isTrue);
    expect(calls, isEmpty);

    write('secrets/app/g.json.enc', '');
    await secrets().encrypt();
    expect(calls, hasLength(1));
  });

  test('values from .env replace placeholders after decrypting', () async {
    write('secrets/.env.enc', 'x');
    write('scripts/secrets-replace-config.txt', '|API_KEY|web/index.html|\n');
    write('web/index.html', 'key=API_KEY');
    final replacing = Secrets(
      root: root.path,
      log: log.add,
      sops: (args, {required workingDirectory, environment}) async {
        File(args[args.indexOf('--output') + 1]).writeAsStringSync('API_KEY="abc"\n');
        return ProcessResult(0, 0, '', '');
      },
    );
    await replacing.decrypt();
    expect(file('web/index.html').readAsStringSync(), 'key=abc');
  });
}
