import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Order of the Home screen tiles, changed by dragging and remembered on the device
/// (like the web app's sidebar order). Reset from Settings.
class HomeOrder extends ChangeNotifier {
  HomeOrder._();
  static final HomeOrder instance = HomeOrder._();
  static const _prefKey = 'home-order';

  List<String> _order = const [];

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _order = prefs.getStringList(_prefKey) ?? const [];
  }

  /// [ids] (the default order) sorted by the saved order; unknown ids keep their default place at the end.
  List<String> sort(List<String> ids) {
    int pos(String id) {
      final i = _order.indexOf(id);
      return i == -1 ? _order.length + ids.indexOf(id) : i;
    }

    return [...ids]..sort((a, b) => pos(a).compareTo(pos(b)));
  }

  /// Put [from] where [target] is, in the order currently shown ([shown]).
  Future<void> move(List<String> shown, String from, String target) async {
    if (from == target) return;
    final next = [...shown]..remove(from);
    next.insert(next.indexOf(target) + (shown.indexOf(from) < shown.indexOf(target) ? 1 : 0), from);
    await _save(next);
  }

  bool get customized => _order.isNotEmpty;

  Future<void> reset() => _save(const []);

  Future<void> _save(List<String> order) async {
    _order = order;
    final prefs = await SharedPreferences.getInstance();
    if (order.isEmpty) {
      await prefs.remove(_prefKey);
    } else {
      await prefs.setStringList(_prefKey, order);
    }
    notifyListeners();
  }
}
