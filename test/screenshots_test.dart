// Renders the main screens to PNGs with real fonts, to compare against the designs.
//   flutter test --update-goldens --tags screenshots
// Output: test/goldens/*.png (needs the Flutter SDK's material fonts; skipped elsewhere).
@Tags(['screenshots'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexinx_app/core/auth.dart';
import 'package:nexinx_app/core/models.dart';
import 'package:nexinx_app/core/i18n.dart';
import 'package:nexinx_app/core/theme.dart';
import 'package:nexinx_app/features/auth/login_screen.dart';
import 'package:nexinx_app/features/auth/register_screen.dart';
import 'package:nexinx_app/features/home/home_shell.dart';

Future<void> _loadFonts() async {
  // flutter_tester lives in <flutter>/bin/cache/artifacts/engine/<platform>/.
  final sdk = Platform.environment['FLUTTER_ROOT'] ??
      File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.parent.path;
  final dir = '$sdk/bin/cache/artifacts/material_fonts';
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      final file = File('$dir/$f');
      if (file.existsSync()) loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    }
    await loader.load();
  }

  await load('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf', 'Roboto-Black.ttf']);
  await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
}

Future<void> _shot(WidgetTester tester, Widget home, String name) async {
  tester.view.physicalSize = const Size(1290, 2796); // iPhone 15 Pro Max
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: buildTheme(), debugShowCheckedModeBanner: false, home: home));
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300))); // asset images
  await tester.pump(const Duration(milliseconds: 500));
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await _loadFonts();
  });

  testWidgets('login', (t) => _shot(t, const LoginScreen(), 'login'));
  testWidgets('register', (t) => _shot(t, const RegisterScreen(), 'register'));
  testWidgets('home', (t) async {
    AuthController.instance.user = User.fromJson({
      'id': '1',
      'email': 'admin@example.com',
      'full_name': 'Admin',
      'role': 'superadmin',
      'is_active': true,
      'is_approved': true,
    });
    await _shot(t, const HomeShell(), 'home');
  });
  testWidgets('home in Modern, Turkish', (t) async {
    await I18n.instance.setLang(AppLang.tr);
    await ThemeController.instance.setTheme(AppTheme.modern);
    addTearDown(() async {
      await I18n.instance.setLang(AppLang.en);
      await ThemeController.instance.setTheme(AppTheme.light);
    });
    await _shot(t, ModernBackground(child: const HomeShell()), 'home_modern_tr');
  });
}
