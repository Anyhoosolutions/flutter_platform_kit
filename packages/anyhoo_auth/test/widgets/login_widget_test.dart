import 'package:anyhoo_auth/cubit/anyhoo_auth_cubit.dart';
import 'package:anyhoo_auth/models/anyhoo_user_converter.dart';
import 'package:anyhoo_auth/services/anyhoo_mock_auth_service.dart';
import 'package:anyhoo_auth/widgets/login_widget.dart';
import 'package:anyhoo_auth/widgets/login_widget_settings.dart';
import 'package:anyhoo_models/anyhoo_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _User implements AnyhooUser {
  _User(this.id, this.email);

  @override
  final String id;
  final String email;

  @override
  Map<String, dynamic> toJson() => {'id': id, 'email': email};
}

class _Converter implements AnyhooUserConverter<_User> {
  @override
  _User fromJson(Map<String, dynamic> json) => _User(json['id'] as String, json['email'] as String? ?? '');

  @override
  Map<String, dynamic> toJson(_User user) => user.toJson();
}

void main() {
  late AnyhooMockAuthService service;
  late AnyhooAuthCubit<_User> cubit;

  setUp(() {
    service = AnyhooMockAuthService(loginDelay: Duration.zero);
    cubit = AnyhooAuthCubit<_User>(authService: service, converter: _Converter());
  });

  tearDown(() => cubit.close());

  Future<void> pumpWidget(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: LoginWidget<_User>(
              title: 'Test',
              cubit: cubit,
              loginWidgetSettings: const LoginWidgetSettings(
                showGoogleSignIn: false,
                showAppleSignIn: false,
                showAnonymousSignIn: false,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  const forgot = Key('login_widget_forgot_password_button');
  const emailInput = Key('login_widget_email_input');

  testWidgets('forgot password asks for an email first', (tester) async {
    await pumpWidget(tester);

    await tester.tap(find.byKey(forgot));
    await tester.pump();

    expect(find.text('Enter your email address first.'), findsOneWidget);
    expect(service.passwordResetEmailsSent, isEmpty);
  });

  testWidgets('forgot password sends the reset email and confirms neutrally', (tester) async {
    await pumpWidget(tester);

    await tester.enterText(find.byKey(emailInput), 'me@example.com');
    await tester.tap(find.byKey(forgot));
    // The mock service waits on a timer; advance the test clock past it.
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pump();

    expect(service.passwordResetEmailsSent, ['me@example.com']);
    expect(find.textContaining('If an account exists for me@example.com'), findsOneWidget);
  });

  testWidgets('the forgot password link is hidden when creating an account', (tester) async {
    await pumpWidget(tester);

    await tester.tap(find.text("Don't have an account? Sign Up"));
    await tester.pump();

    expect(find.byKey(forgot), findsNothing);
  });
}
