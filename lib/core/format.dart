import 'package:intl/intl.dart';
import 'i18n.dart';

String formatPrice(String? price, [String currency = 'EUR']) {
  if (price == null) return '—';
  final v = double.tryParse(price);
  if (v == null) return price;
  return NumberFormat.simpleCurrency(name: currency).format(v);
}

String formatDateTime(DateTime? d) => d == null ? '—' : DateFormat.yMMMd().add_Hm().format(d);
String formatDate(DateTime? d) => d == null ? '—' : DateFormat.yMMMd().format(d);

String timeAgo(DateTime? d) {
  if (d == null) return tx('never');
  final s = DateTime.now().difference(d).inSeconds;
  if (s < 60) return tx('just now');
  if (s < 3600) return tx('{n} min ago', {'n': s ~/ 60});
  if (s < 86400) return tx('{n} h ago', {'n': s ~/ 3600});
  if (s < 86400 * 30) return tx('{n} d ago', {'n': s ~/ 86400});
  return formatDate(d);
}

String capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
