import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexinx_app/core/theme.dart';
import 'package:nexinx_app/features/auth/login_screen.dart';
import 'package:nexinx_app/features/auth/register_screen.dart';

Widget _wrap(Widget child) => MaterialApp(theme: buildTheme(), home: child);

void main() {
  testWidgets('login screen shows the design elements', (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    await tester.pumpWidget(_wrap(const LoginScreen()));
    expect(find.text('Sign in to your account'), findsOneWidget);
    expect(find.text('Remember me'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(find.text('Log In'), findsOneWidget);
    expect(find.text('Register'), findsOneWidget);
  });

  testWidgets('login validates the fields', (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    await tester.pumpWidget(_wrap(const LoginScreen()));
    await tester.tap(find.text('Log In'));
    await tester.pump();
    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
  });

  testWidgets('register checks the password rule', (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 1000));
    await tester.pumpWidget(_wrap(const RegisterScreen()));
    expect(find.text('Create an account'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), 'Jane Doe');
    await tester.enterText(find.byType(TextFormField).at(1), 'jane@example.com');
    await tester.enterText(find.byType(TextFormField).at(2), 'short');
    await tester.tap(find.text('Create Account'));
    await tester.pump();
    expect(find.text('At least 8 characters'), findsOneWidget);
  });
}
