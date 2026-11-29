import 'package:flutter/material.dart';

import 'core/auth.dart';
import 'core/i18n.dart';
import 'core/theme.dart';
import 'features/auth/login_screen.dart';
import 'features/home/home_shell.dart';
import 'widgets/logo.dart';

class NexinxApp extends StatelessWidget {
  const NexinxApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([AuthController.instance, I18n.instance, ThemeController.instance]),
      builder: (context, _) {
        final status = AuthController.instance.status;
        final theme = ThemeController.instance;
        return MaterialApp(
          // Rebuilt per sign-in state (no screens of the last user stay behind),
          // language and theme (every text and colour is redrawn).
          key: ValueKey('$status-${I18n.instance.lang}-${theme.theme}'),
          title: 'Nexinx',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          builder: (context, child) => theme.isModern ? ModernBackground(child: child!) : child!,
          home: switch (status) {
            AuthStatus.loading => const _Splash(),
            AuthStatus.signedOut => const LoginScreen(),
            AuthStatus.signedIn => const HomeShell(),
          },
        );
      },
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: NexinxLogo(height: 56)),
      );
}
