import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// كاش محلي بسيط (JSON) فوق shared_preferences.
/// الفكرة: الشاشة تفتح من الكاش فورًا، والطلب الشبكي يجدد في الخلفية.
class Cache {
  static SharedPreferences? _prefs;
  static String _scope = 'anon';
  /// رفع الرقم يبطّل أي كاش قديم على أجهزة المستخدمين
  static const int version = 2;

  static Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  /// كل مستخدم له مساحة منفصلة عشان مفيش بيانات حد تظهر لحد.
  static void setScope(String scope) {
    if (scope.isEmpty || scope == _scope) return;
    _scope = scope;
  }

  static String _prefix([String? scope]) => 'mcache:v$version:${scope ?? _scope}:';
  static String _k(String key) => '${_prefix()}$key';

  static bool has(String key) => _prefs?.getString(_k(key)) != null;

  static dynamic get(String key) {
    final raw = _prefs?.getString(_k(key));
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  static void put(String key, Object? value) {
    try {
      _prefs?.setString(_k(key), jsonEncode(value));
    } catch (_) {}
  }

  static void remove(String key) {
    _prefs?.remove(_k(key));
  }

  static void removeWhere(bool Function(String key) test) {
    final p = _prefs;
    if (p == null) return;
    final prefix = _prefix();
    for (final k in p.getKeys().where((k) => k.startsWith(prefix) && test(k.substring(prefix.length))).toList()) {
      p.remove(k);
    }
  }

  static Future<void> clearScope(String scope) async {
    final p = _prefs;
    if (p == null) return;
    final prefix = _prefix(scope);
    for (final k in p.getKeys().where((k) => k.startsWith(prefix)).toList()) {
      await p.remove(k);
    }
  }
}
