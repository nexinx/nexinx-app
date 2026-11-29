import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Light / Dark / Modern (glass over a colour gradient), like the web app.
enum AppTheme { light, dark, modern }

/// Neutral colours of one theme. Brand colours (primary, teal, success…) are the same in all.
class Palette {
  const Palette({
    required this.background,
    required this.surface,
    required this.navy,
    required this.slate,
    required this.border,
    required this.hint,
    required this.muted,
    required this.divider,
  });
  final Color background;
  final Color surface;
  final Color navy; // main text
  final Color slate; // subtitles
  final Color border;
  final Color hint;
  final Color muted;
  final Color divider;
}

const _light = Palette(
  background: Color(0xFFE9ECF2), // light blue-grey page, from the designs
  surface: Colors.white,
  navy: Color(0xFF0F1B3D),
  slate: Color(0xFF5B6B86),
  border: Color(0xFFC9CED8),
  hint: Color(0xFF9AA3B2),
  muted: Color(0xFF6B7385),
  divider: Color(0xFFE3E6EC),
);
const _dark = Palette(
  background: Color(0xFF0E1116),
  surface: Color(0xFF1A1F27),
  navy: Color(0xFFE8ECF3),
  slate: Color(0xFFA9B3C4),
  border: Color(0xFF323A46),
  hint: Color(0xFF6E7787),
  muted: Color(0xFF9AA3B2),
  divider: Color(0xFF262C36),
);
const _modern = Palette(
  background: Colors.transparent, // the gradient behind the app shows through
  surface: Color(0x6B1C2236), // translucent glass
  navy: Color(0xFFF2F4F8),
  slate: Color(0xFFC3CAD8),
  border: Color(0x33FFFFFF),
  hint: Color(0xFF8E97AA),
  muted: Color(0xFFB4BCCB),
  divider: Color(0x24FFFFFF),
);

/// The colours used across the app. Neutral ones follow the current theme.
class AppColors {
  static Palette _p = _light;

  static Color get background => _p.background;
  static Color get surface => _p.surface;
  static Color get navy => _p.navy;
  static Color get slate => _p.slate;
  static Color get border => _p.border;
  static Color get hint => _p.hint;
  static Color get muted => _p.muted;
  static Color get divider => _p.divider;

  static const primary = Color(0xFF1473E6); // buttons, links
  static const teal = Color(0xFF1E9E7A); // second icon colour (templates, racks)
  static const success = Color(0xFF0E9F6E);
  static const warning = Color(0xFFD97706);
  static const danger = Color(0xFFDC2626);
  static const toast = Color(0xFF328136); // success messages, same green as the web app
}

/// Current theme, remembered on the device. The app rebuilds when it changes (see app.dart).
class ThemeController extends ChangeNotifier {
  ThemeController._();
  static final ThemeController instance = ThemeController._();
  static const _prefKey = 'theme';

  AppTheme theme = AppTheme.light;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _apply(AppTheme.values.firstWhere((t) => t.name == prefs.getString(_prefKey), orElse: () => AppTheme.light));
  }

  Future<void> setTheme(AppTheme value) async {
    _apply(value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, value.name);
    notifyListeners();
  }

  void _apply(AppTheme value) {
    theme = value;
    AppColors._p = switch (value) {
      AppTheme.light => _light,
      AppTheme.dark => _dark,
      AppTheme.modern => _modern,
    };
  }

  bool get isModern => theme == AppTheme.modern;
}

/// The Modern theme's background: deep navy with soft teal, blue, pink and purple glows.
class ModernBackground extends StatelessWidget {
  const ModernBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(color: Color(0xFF0B1220)),
      child: Stack(fit: StackFit.expand, children: [
        _glow(const Alignment(-1.1, -0.75), const Color(0x8C38A0BE)),
        _glow(const Alignment(1.0, -1.0), const Color(0xBF1E2864)),
        _glow(const Alignment(0.8, 1.0), const Color(0x80EC4899)),
        _glow(const Alignment(-0.7, 1.1), const Color(0x52A855F7)),
        child,
      ]),
    );
  }

  static Widget _glow(Alignment at, Color color) => IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(center: at, radius: 1.0, colors: [color, color.withValues(alpha: 0)]),
          ),
        ),
      );
}

ThemeData buildTheme() {
  final dark = ThemeController.instance.theme != AppTheme.light;
  final modern = ThemeController.instance.isModern;
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: modern ? const Color(0xFF5AB4F0) : AppColors.primary,
    surface: AppColors.surface,
    brightness: dark ? Brightness.dark : Brightness.light,
  );
  final input = OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide(color: AppColors.border, width: 1.2),
  );
  return ThemeData(
    useMaterial3: true,
    brightness: dark ? Brightness.dark : Brightness.light,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    canvasColor: modern ? const Color(0xFF161B2B) : AppColors.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: modern ? const Color(0x33161B2B) : AppColors.surface,
      foregroundColor: AppColors.navy,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      centerTitle: false,
      titleTextStyle: TextStyle(color: AppColors.navy, fontSize: 20, fontWeight: FontWeight.w700),
    ),
    textTheme: TextTheme(
      headlineMedium: TextStyle(color: AppColors.navy, fontWeight: FontWeight.w800, fontSize: 28),
      titleLarge: TextStyle(color: AppColors.navy, fontWeight: FontWeight.w700),
      titleMedium: TextStyle(color: AppColors.navy, fontWeight: FontWeight.w600),
      bodyMedium: TextStyle(color: AppColors.navy),
      bodySmall: TextStyle(color: AppColors.muted),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: modern ? const Color(0x1AFFFFFF) : AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      hintStyle: TextStyle(color: AppColors.hint, fontSize: 16),
      prefixIconColor: AppColors.muted,
      suffixIconColor: AppColors.muted,
      border: input,
      enabledBorder: input,
      focusedBorder: input.copyWith(borderSide: const BorderSide(color: AppColors.primary, width: 1.6)),
      errorBorder: input.copyWith(borderSide: const BorderSide(color: AppColors.danger, width: 1.2)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        elevation: 3,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 44),
        side: BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: modern ? 0 : 1.5,
      shadowColor: Colors.black26,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: modern ? BorderSide(color: AppColors.border) : BorderSide.none,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: modern ? const Color(0xF2161B2B) : AppColors.surface),
    dialogTheme: DialogThemeData(backgroundColor: modern ? const Color(0xF2161B2B) : AppColors.surface),
    popupMenuTheme: PopupMenuThemeData(color: modern ? const Color(0xF2161B2B) : AppColors.surface),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    dividerTheme: DividerThemeData(color: AppColors.divider, space: 1),
    listTileTheme: ListTileThemeData(textColor: AppColors.navy, iconColor: AppColors.muted),
  );
}
