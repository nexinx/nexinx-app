import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../i18n/de.dart';
import '../i18n/tr.dart';

/// App languages. English texts are the keys, so English needs no dictionary.
enum AppLang {
  en('English'),
  de('Deutsch'),
  tr('Türkçe');

  const AppLang(this.label);
  final String label;
}

/// Current language; the app rebuilds when it changes (see app.dart).
class I18n extends ChangeNotifier {
  I18n._();
  static final I18n instance = I18n._();
  static const _prefKey = 'language';

  AppLang lang = AppLang.en;
  Map<String, String> _dict = const {};

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefKey);
    _apply(AppLang.values.firstWhere((l) => l.name == saved, orElse: () => AppLang.en));
  }

  Future<void> setLang(AppLang value) async {
    _apply(value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, value.name);
    notifyListeners();
  }

  void _apply(AppLang value) {
    lang = value;
    _dict = switch (value) {
      AppLang.en => const {},
      AppLang.de => deMessages,
      AppLang.tr => trMessages,
    };
  }

  /// Intl locale for dates and numbers.
  String get locale => switch (lang) {
        AppLang.en => 'en',
        AppLang.de => 'de_DE',
        AppLang.tr => 'tr_TR',
      };

  String translate(String key, [Map<String, Object?>? vars]) {
    if (key.isEmpty) return key;
    var text = lang == AppLang.en ? key : _dict[key];
    if (text == null) {
      // "Max 40 characters" -> "Max {n} characters", like the web app.
      final nums = RegExp(r'\d+(?:[.,]\d+)?').allMatches(key).toList();
      if (nums.length == 1) {
        final generic = _dict[key.replaceFirst(nums.first.group(0)!, '{n}')];
        if (generic != null) return generic.replaceAll('{n}', nums.first.group(0)!);
      }
      text = key; // unknown: show the English text
    }
    if (vars == null) return text;
    return text.replaceAllMapped(RegExp(r'\{(\w+)\}'), (m) => vars.containsKey(m[1]) ? '${vars[m[1]] ?? ''}' : m[0]!);
  }
}

/// Translate [key] (English text); `{name}` placeholders are filled from [vars].
String t(String key, [Map<String, Object?>? vars]) => I18n.instance.translate(key, vars);

/// Same as [t]; use where `t` is taken by a local variable.
String tx(String key, [Map<String, Object?>? vars]) => I18n.instance.translate(key, vars);
