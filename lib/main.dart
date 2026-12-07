import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/app_settings.dart';
import 'app/calc_model.dart';
import 'app/history_store.dart';
import 'app/update_check.dart';
import 'ui/calculator_screen.dart';
import 'ui/finish.dart';
import 'ui/neon.dart';
import 'ui/skin.dart';

void main() {
  _registerFontLicences();
  final settings = AppSettings();
  runApp(WCalcApp(settings: settings));
  settings.load().then((_) {
    HistoryStore.instance.load(persist: settings.saveHistory);
    UpdateCheck.instance.start(settings);
    // Web: ?skin=midnight&model=grid previews a theme / model without saving.
    final q = Uri.base.queryParameters;
    if (q['skin'] != null || q['model'] != null) {
      final model = q['model'] == null ? null : CalcModel.byId(q['model']);
      settings.preview(skinId: q['skin'] ?? model?.skinId, modelId: q['model']);
    }
  });
}

/// Bundled OFL fonts appear in the in-app licence list.
void _registerFontLicences() {
  LicenseRegistry.addLicense(() async* {
    final ofl = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(['Barlow Semi Condensed'], ofl);
    yield LicenseEntryWithLineBreaks([
      'Patrick Hand',
    ], await rootBundle.loadString('assets/fonts/OFL-PatrickHand.txt'));
    yield const LicenseEntryWithLineBreaks(
      ['Noto Sans Math (subset)'],
      'Copyright 2022 The Noto Project Authors. Licensed under the SIL Open Font License, Version 1.1.',
    );
  });
}

class WCalcApp extends StatelessWidget {
  WCalcApp({super.key, AppSettings? settings})
    : settings = settings ?? AppSettings();

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return SettingsScope(
      settings: settings,
      child: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => ModelScope(
          model: CalcModel.byId(settings.modelId),
          child: SkinScope(
            skin: CalcSkin.byId(settings.skinId),
            child: FinishScope(
              finish: CalcFinish.byId(settings.finishId),
              child: NeonClock(
                child: MaterialApp(
                  title: 'W-Calc',
                  debugShowCheckedModeBanner: false,
                  theme: ThemeData(
                    fontFamily: 'Barlow',
                    fontFamilyFallback: const ['WCalcSymbols'],
                    colorScheme: ColorScheme.fromSeed(
                      seedColor: const Color(0xFF2B2F3A),
                    ),
                  ),
                  home: const CalculatorScreen(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
