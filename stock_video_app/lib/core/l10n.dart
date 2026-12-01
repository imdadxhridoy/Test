import 'package:flutter/material.dart';
import 'storage.dart';
import 'strings.dart';

const supportedLangs = ['en', 'hi', 'bn'];
const langNames = {'en': 'English', 'hi': 'हिन्दी', 'bn': 'বাংলা'};

/// null = follow the device language.
final localeNotifier = ValueNotifier<Locale?>(_initial());

Locale? _initial() {
  final c = Store.language;
  return c == null ? null : Locale(c);
}

void setAppLanguage(String? code) {
  Store.language = code;
  localeNotifier.value = code == null ? null : Locale(code);
}

class AppL10n {
  AppL10n(this.lang);
  final String lang;

  static AppL10n of(BuildContext c) => Localizations.of<AppL10n>(c, AppL10n) ?? AppL10n('en');

  String t(String key, [Map<String, String> args = const {}]) {
    var s = kStrings[lang]?[key] ?? kStrings['en']![key] ?? key;
    args.forEach((k, v) => s = s.replaceAll('{$k}', v));
    return s;
  }

  static const delegate = _Delegate();
}

class _Delegate extends LocalizationsDelegate<AppL10n> {
  const _Delegate();
  @override
  bool isSupported(Locale l) => supportedLangs.contains(l.languageCode);
  @override
  Future<AppL10n> load(Locale l) async => AppL10n(supportedLangs.contains(l.languageCode) ? l.languageCode : 'en');
  @override
  bool shouldReload(_Delegate old) => false;
}

extension TrX on BuildContext {
  String tr(String key, [Map<String, String> args = const {}]) => AppL10n.of(this).t(key, args);
}
