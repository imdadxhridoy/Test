import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/ads.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/analytics.dart';
import 'core/config.dart';
import 'core/l10n.dart';
import 'core/router.dart';
import 'core/storage.dart';
import 'core/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store.init();
  await Analytics.init();
  runApp(const ProviderScope(child: App()));
  // Ads start after the first frame so launch is never blocked by consent/ad loading.
  AdService.instance.init();
}

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Locale?>(
        valueListenable: localeNotifier,
        builder: (_, locale, __) => MaterialApp.router(
        title: appTitle,
        locale: locale,
        supportedLocales: [for (final l in supportedLangs) Locale(l)],
        localizationsDelegates: const [
          AppL10n.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        debugShowCheckedModeBanner: false,
        theme: darkTheme,
        darkTheme: darkTheme,
        themeMode: ThemeMode.dark,
        routerConfig: router,
      ));
}
