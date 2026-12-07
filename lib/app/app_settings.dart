import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App preferences (not calculator state): feedback and appearance.
class AppSettings extends ChangeNotifier {
  AppSettings({
    this.vibration = true,
    this.keySound = false,
    this.skinId = 'classic',
    this.modelId = 'plus',
    this.finishId = 'classic',
    this.saveHistory = true,
    this.appearance = 'system',
    this.textScale = 1.0,
    this.checkUpdates = true,
  });

  /// Android: look for a newer version once a day (menu shows a red dot).
  bool checkUpdates;

  /// Menus and pages: 'system', 'light' or 'dark' (calculator themes are
  /// separate).
  String appearance;

  /// Text size of menus and pages (0.85–1.5).
  double textScale;

  /// Keep calculation history on the device between sessions.
  bool saveHistory;

  static const _key = 'wcalc.app.v1';

  /// Short vibration on each key press.
  bool vibration;

  /// System click sound on each key press.
  bool keySound;

  /// Selected [CalcSkin] id.
  String skinId;

  /// Selected calculator model id (see CalcModel).
  String modelId;

  /// Surface finish of body and keys (see CalcFinish).
  String finishId;

  /// Tours already shown (first-run help).
  final Set<String> seenTours = {};

  /// True once saved preferences have been read (tours wait for it so they
  /// do not reappear on every start).
  bool loaded = false;

  void markTourSeen(String id) {
    if (seenTours.add(id)) _save();
  }

  /// Settings ▸ Tours: show every tour again on its next visit.
  void resetTours() {
    seenTours.clear();
    _save();
    notifyListeners();
  }

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) {
        loaded = true;
        notifyListeners();
        return;
      }
      final m = jsonDecode(raw);
      if (m is! Map) return;
      vibration = m['vibration'] != false;
      keySound = m['keySound'] == true;
      final skin = m['skin'];
      if (skin is String) skinId = skin;
      final model = m['model'];
      if (model is String) modelId = model;
      final finish = m['finish'];
      if (finish is String) finishId = finish;
      saveHistory = m['saveHistory'] != false;
      checkUpdates = m['checkUpdates'] != false;
      final ap = m['appearance'];
      if (ap is String) appearance = ap;
      final ts = m['textScale'];
      if (ts is num) textScale = ts.toDouble().clamp(0.85, 1.5);
      final tours = m['tours'];
      if (tours is List) seenTours.addAll(tours.whereType<String>());
      loaded = true;
      notifyListeners();
    } on Object {
      // Unreadable preferences: keep defaults.
      loaded = true;
    }
  }

  void update({
    bool? vibration,
    bool? keySound,
    String? skinId,
    String? modelId,
    String? finishId,
    bool? saveHistory,
    String? appearance,
    double? textScale,
    bool? checkUpdates,
  }) {
    this.vibration = vibration ?? this.vibration;
    this.keySound = keySound ?? this.keySound;
    this.skinId = skinId ?? this.skinId;
    this.modelId = modelId ?? this.modelId;
    this.finishId = finishId ?? this.finishId;
    this.saveHistory = saveHistory ?? this.saveHistory;
    this.appearance = appearance ?? this.appearance;
    this.textScale = textScale ?? this.textScale;
    this.checkUpdates = checkUpdates ?? this.checkUpdates;
    notifyListeners();
    _save();
  }

  /// Applies a skin without saving it (web `?skin=` links).
  void preview({String? skinId, String? modelId}) {
    this.skinId = skinId ?? this.skinId;
    this.modelId = modelId ?? this.modelId;
    notifyListeners();
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode({
          'vibration': vibration,
          'keySound': keySound,
          'skin': skinId,
          'model': modelId,
          'finish': finishId,
          'tours': seenTours.toList(),
          'saveHistory': saveHistory,
          'checkUpdates': checkUpdates,
          'appearance': appearance,
          'textScale': textScale,
        }),
      );
    } on Object {
      // Best effort.
    }
  }
}

/// Gives widgets access to [AppSettings] and rebuilds them when it changes.
class SettingsScope extends InheritedNotifier<AppSettings> {
  const SettingsScope({
    super.key,
    required AppSettings settings,
    required super.child,
  }) : super(notifier: settings);

  static AppSettings of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SettingsScope>()!.notifier!;

  static AppSettings? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SettingsScope>()?.notifier;
}

/// Build-time version, passed by CI with --dart-define=APP_VERSION=…
const appVersion = String.fromEnvironment(
  'APP_VERSION',
  defaultValue: 'development build',
);
