import 'package:anyhoo_firebase/anyhoo_firebase.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String domain(String host, {Set<String> extra = const {}}) =>
      webAuthDomain(projectId: 'app-1', host: host, extraHosts: extra);

  test('keeps a Firebase host', () {
    expect(domain('app-1.web.app'), 'app-1.web.app');
    expect(domain('app-1.firebaseapp.com'), 'app-1.firebaseapp.com');
  });

  test('ignores case', () {
    expect(domain('App-1.Web.App'), 'app-1.web.app');
  });

  test('other hosts fall back to firebaseapp.com', () {
    expect(domain('localhost'), 'app-1.firebaseapp.com');
    expect(domain('app.example.com'), 'app-1.firebaseapp.com');
    expect(domain('other-project.web.app'), 'app-1.firebaseapp.com');
    expect(domain('evil-app-1.web.app'), 'app-1.firebaseapp.com');
  });

  test('a custom domain in extraHosts is kept', () {
    expect(domain('app.example.com', extra: {'app.example.com'}), 'app.example.com');
    expect(domain('other.example.com', extra: {'app.example.com'}), 'app-1.firebaseapp.com');
  });

  test('a project with a differently named Auth domain uses it as fallback', () {
    expect(
      webAuthDomain(projectId: 'app-1', host: 'localhost', fallbackDomain: 'old-name.firebaseapp.com'),
      'old-name.firebaseapp.com',
    );
    expect(
      webAuthDomain(projectId: 'app-1', host: 'old-name.firebaseapp.com', fallbackDomain: 'old-name.firebaseapp.com'),
      'old-name.firebaseapp.com',
    );
  });

  test('defaults to the host of the page', () {
    // In a VM test Uri.base is a file URI with no host.
    expect(webAuthDomain(projectId: 'app-1'), 'app-1.firebaseapp.com');
  });
}
