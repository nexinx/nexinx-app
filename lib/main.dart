import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'app.dart';
import 'core/api.dart';
import 'core/auth.dart';
import 'core/home_order.dart';
import 'core/i18n.dart';
import 'core/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  await initializeDateFormatting(); // date names for English, German and Turkish
  await Future.wait([Api.instance.init(), I18n.instance.init(), ThemeController.instance.init(), HomeOrder.instance.init()]);
  Intl.defaultLocale = I18n.instance.locale;
  I18n.instance.addListener(() => Intl.defaultLocale = I18n.instance.locale);
  runApp(const NexinxApp());
  AuthController.instance.restore(); // signs in with a remembered session, if any
}
