import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Counts VPN data used on this phone, per day (kept for 62 days) and in total.
/// Fed with the engine's running session totals once a second.
class UsageTracker {
  UsageTracker._();
  static final UsageTracker instance = UsageTracker._();

  static const _kDays = 'usage_days';
  static const _kTotal = 'usage_total';

  SharedPreferences? _p;
  Map<String, List<int>> _days = {};
  List<int> _total = [0, 0];
  int _lastDown = 0, _lastUp = 0;
  DateTime _savedAt = DateTime.fromMillisecondsSinceEpoch(0);

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    try {
      final m = jsonDecode(_p!.getString(_kDays) ?? '{}') as Map;
      _days = m.map((k, v) => MapEntry(k as String, (v as List).map((e) => (e as num).toInt()).toList()));
      final t = jsonDecode(_p!.getString(_kTotal) ?? '[0,0]') as List;
      _total = t.map((e) => (e as num).toInt()).toList();
    } catch (_) {
      _days = {};
      _total = [0, 0];
    }
  }

  static String dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// [down] and [up] are the engine's totals for the current session (bytes).
  void feed(String state, int down, int up) {
    if (state != 'CONNECTED') {
      if (_lastDown != 0 || _lastUp != 0) _save(force: true);
      _lastDown = 0;
      _lastUp = 0;
      return;
    }
    // A new session starts again from 0.
    final dd = down >= _lastDown ? down - _lastDown : down;
    final du = up >= _lastUp ? up - _lastUp : up;
    _lastDown = down;
    _lastUp = up;
    if (dd <= 0 && du <= 0) return;
    final k = dayKey(DateTime.now());
    final d = _days.putIfAbsent(k, () => [0, 0]);
    d[0] += dd;
    d[1] += du;
    _total[0] += dd;
    _total[1] += du;
    _save();
  }

  void _save({bool force = false}) {
    final p = _p;
    if (p == null) return;
    final now = DateTime.now();
    if (!force && now.difference(_savedAt) < const Duration(seconds: 10)) return;
    _savedAt = now;
    if (_days.length > 62) {
      final keys = _days.keys.toList()..sort();
      for (final k in keys.take(_days.length - 62)) {
        _days.remove(k);
      }
    }
    p.setString(_kDays, jsonEncode(_days));
    p.setString(_kTotal, jsonEncode(_total));
  }

  /// [down, up] for one day.
  List<int> day(DateTime d) => List.of(_days[dayKey(d)] ?? const [0, 0]);

  List<int> month(DateTime d) {
    final pre = '${d.year}-${d.month.toString().padLeft(2, '0')}-';
    var a = 0, b = 0;
    _days.forEach((k, v) {
      if (k.startsWith(pre)) {
        a += v[0];
        b += v[1];
      }
    });
    return [a, b];
  }

  List<int> get total => List.of(_total);

  /// Bytes (down+up) for the last 7 days, oldest first, with the dates.
  List<MapEntry<DateTime, int>> last7() {
    final now = DateTime.now();
    return List.generate(7, (i) {
      final d = DateTime(now.year, now.month, now.day).subtract(Duration(days: 6 - i));
      final v = day(d);
      return MapEntry(d, v[0] + v[1]);
    });
  }

  static String fmt(int bytes) {
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / 1048576).toStringAsFixed(bytes < 10 * 1048576 ? 1 : 0)} MB';
    return '${(bytes / 1073741824).toStringAsFixed(2)} GB';
  }
}
