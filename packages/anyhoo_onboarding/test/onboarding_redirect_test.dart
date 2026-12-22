import 'package:anyhoo_onboarding/anyhoo_onboarding.dart';
import 'package:flutter_test/flutter_test.dart';

OnboardingRedirect _decide({
  bool signedIn = true,
  bool onboarded = true,
  bool topIsLogin = false,
  bool topIsOnboarding = false,
  String? from,
}) => decideOnboardingRedirect(
  signedIn: signedIn,
  onboarded: onboarded,
  topIsLogin: topIsLogin,
  topIsOnboarding: topIsOnboarding,
  from: from,
);

void main() {
  group('signed out', () {
    test('stays, whatever the page', () {
      expect(_decide(signedIn: false, onboarded: false), isA<OnboardingStay>());
      expect(_decide(signedIn: false, topIsOnboarding: true), isA<OnboardingStay>());
    });
  });

  group('signed in, onboarding not finished', () {
    test('logging in leads to onboarding and keeps the destination', () {
      expect(
        _decide(onboarded: false, topIsLogin: true, from: '/groups/abc'),
        const OnboardingGoToOnboarding(from: '/groups/abc'),
      );
    });

    test('any other page leads to onboarding', () {
      expect(_decide(onboarded: false, from: '/settings'), const OnboardingGoToOnboarding(from: '/settings'));
    });

    test('a deep link with a query string is kept', () {
      expect(
        _decide(onboarded: false, from: '/invite/abc123?x=1'),
        const OnboardingGoToOnboarding(from: '/invite/abc123?x=1'),
      );
    });

    test('no destination is fine', () {
      expect(_decide(onboarded: false), const OnboardingGoToOnboarding());
    });

    test('stays on the onboarding page', () {
      expect(_decide(onboarded: false, topIsOnboarding: true, from: '/groups/abc'), isA<OnboardingStay>());
    });

    test('never carries the login or onboarding page along', () {
      expect(_decide(onboarded: false, topIsLogin: true, from: '/onboarding'), const OnboardingGoToOnboarding());
      expect(_decide(onboarded: false, topIsLogin: true, from: '/login'), const OnboardingGoToOnboarding());
    });
  });

  group('signed in, onboarding finished', () {
    test('leaving onboarding restores the destination', () {
      expect(_decide(topIsOnboarding: true, from: '/invite/abc'), const OnboardingLeave(from: '/invite/abc'));
    });

    test('leaving without a destination just goes home', () {
      expect(_decide(topIsOnboarding: true), const OnboardingLeave());
    });

    test('logging in goes home or to the destination', () {
      expect(_decide(topIsLogin: true), const OnboardingLeave());
      expect(_decide(topIsLogin: true, from: '/todos'), const OnboardingLeave(from: '/todos'));
    });

    test('rejects an off-site destination', () {
      expect(_decide(topIsOnboarding: true, from: '//evil.example'), const OnboardingLeave());
    });

    test('any other page stays', () {
      expect(_decide(from: '/home'), isA<OnboardingStay>());
    });
  });

  group('safeRedirectTarget', () {
    test('accepts same-app paths', () {
      for (final path in ['/', '/home', '/groups/abc?x=1#top', '/loginish']) {
        expect(safeRedirectTarget(path), path, reason: path);
      }
    });

    test('rejects unsafe values', () {
      for (final value in [
        null,
        '',
        'home',
        '//evil.com',
        'https://x',
        'https://x/login',
        r'\\x',
        r'/a\b',
        '/login',
        '/login/',
        '/Login?x=1',
        '/onboarding',
        '/ONBOARDING/',
      ]) {
        expect(safeRedirectTarget(value), isNull, reason: '$value');
      }
    });

    test('the auth flow paths can be changed', () {
      expect(safeRedirectTarget('/signin', authFlowPaths: {'/signin'}), isNull);
      expect(safeRedirectTarget('/login', authFlowPaths: {'/signin'}), '/login');
    });
  });
}
