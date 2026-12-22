import 'package:anyhoo_onboarding/anyhoo_onboarding.dart';
import 'package:flutter_test/flutter_test.dart';

SignedOutRedirect _decide({
  bool topIsLogin = false,
  String? location,
  Set<String> publicPaths = const {'/login', '/about'},
}) => decideSignedOutRedirect(topIsLogin: topIsLogin, location: location, publicPaths: publicPaths);

void main() {
  test('stays on the login page', () {
    expect(_decide(topIsLogin: true, location: '/groups/abc'), isA<SignedOutStay>());
  });

  test('stays on a public path, whatever the case, trailing slash or query', () {
    expect(_decide(location: '/about'), isA<SignedOutStay>());
    expect(_decide(location: '/About/'), isA<SignedOutStay>());
    expect(_decide(location: '/about?x=1'), isA<SignedOutStay>());
  });

  test('a protected location leads to login and keeps the destination', () {
    expect(_decide(location: '/groups/abc?tab=2'), const SignedOutGoToLogin(from: '/groups/abc?tab=2'));
  });

  test('a prefix of a public path is not public', () {
    expect(_decide(location: '/about-us'), const SignedOutGoToLogin(from: '/about-us'));
  });

  test('an unknown location leads to login without a destination', () {
    expect(_decide(location: null), const SignedOutGoToLogin());
  });

  test('an unsafe destination is dropped', () {
    expect(_decide(location: '//evil.com'), const SignedOutGoToLogin());
    expect(_decide(location: r'/a\b'), const SignedOutGoToLogin());
    expect(_decide(location: 'https://evil.com/x'), const SignedOutGoToLogin());
  });

  test('the onboarding page is not carried as destination', () {
    expect(_decide(location: '/onboarding'), const SignedOutGoToLogin());
  });

  test('defaults: only /login is public', () {
    expect(decideSignedOutRedirect(topIsLogin: false, location: '/login'), isA<SignedOutStay>());
    expect(decideSignedOutRedirect(topIsLogin: false, location: '/about'), const SignedOutGoToLogin(from: '/about'));
  });
}
