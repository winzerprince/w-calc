import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_settings.dart';
import 'update_fetch_native.dart'
    if (dart.library.js_interop) 'update_fetch_web.dart'
    as fetch;

/// Published version number, written by `tool/deploy_web.sh`.
const versionUrl = 'https://w-calc.0xwinzer.com/version.json';

/// Compares two versions like `0.14.0-beta`: numbers first, then a release
/// beats its pre-release, then pre-release tags alphabetically.
/// An unparsable [a] is never newer (returns -1 or 0).
int compareVersions(String a, String b) {
  final pa = _parse(a), pb = _parse(b);
  if (pa == null) return -1;
  if (pb == null) return 0;
  for (var i = 0; i < 3; i++) {
    final c = pa.$1[i].compareTo(pb.$1[i]);
    if (c != 0) return c;
  }
  final ta = pa.$2, tb = pb.$2;
  if (ta == tb) return 0;
  if (ta.isEmpty) return 1;
  if (tb.isEmpty) return -1;
  return ta.compareTo(tb);
}

(List<int>, String)? _parse(String v) {
  final m = RegExp(r'^(\d+)\.(\d+)\.(\d+)(?:-([\w.]+))?').firstMatch(v.trim());
  if (m == null) return null;
  return ([for (var i = 1; i <= 3; i++) int.parse(m[i]!)], m[4] ?? '');
}

/// The `version` field of version.json, or null.
String? parseLatest(String body) {
  try {
    final m = jsonDecode(body);
    final v = m is Map ? m['version'] : null;
    return v is String && _parse(v) != null ? v : null;
  } on Object {
    return null;
  }
}

/// Is a newer W-Calc published? Asks [versionUrl] at most once a day
/// (Android only; the web version is always current). Sends nothing but
/// the request itself.
class UpdateCheck extends ChangeNotifier {
  UpdateCheck({this.current = appVersion});

  /// The app-wide check (tests may replace it).
  static UpdateCheck instance = UpdateCheck();

  static const _key = 'wcalc.update.v1';
  static const _interval = Duration(hours: 20);

  /// This build's version.
  final String current;
  String? _latest;

  /// The newest published version known, or null.
  String? get latest => _latest;

  /// True when [latest] is newer than this build.
  bool get available =>
      _latest != null &&
      _parse(current) != null &&
      compareVersions(_latest!, current) > 0;

  /// Whether this platform checks at all.
  static bool get supported => !kIsWeb;

  @visibleForTesting
  void debugSetLatest(String? v) {
    _latest = v;
    notifyListeners();
  }

  /// Startup: restores the last answer, then checks if it is due.
  Future<void> start(AppSettings settings) async {
    if (!supported) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      final m = raw == null ? null : jsonDecode(raw);
      if (m is Map) {
        final v = m['latest'];
        if (v is String) _latest = v;
        notifyListeners();
        final t = m['checked'];
        if (t is int &&
            DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(t)) <
                _interval) {
          return;
        }
      }
    } on Object {
      // Unreadable: check again.
    }
    if (settings.checkUpdates) await check();
  }

  /// Asks for the published version now. Null when it could not be reached.
  Future<String?> check() async {
    if (!supported || _parse(current) == null) return null;
    final body = await fetch.fetchText(versionUrl);
    final v = body == null ? null : parseLatest(body);
    if (v == null) return null;
    _latest = v;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode({
          'latest': v,
          'checked': DateTime.now().millisecondsSinceEpoch,
        }),
      );
    } on Object {
      // Not saved: asks again next start.
    }
    return v;
  }
}
