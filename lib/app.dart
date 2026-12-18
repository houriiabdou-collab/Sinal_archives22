import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'db/app_database.dart';
import 'l10n/strings.dart';
import 'screens/home_screen.dart';
import 'screens/lock_screen.dart';
import 'screens/setup_screen.dart';
import 'screens/splash_screen.dart';
import 'widgets/common.dart';

class SinalApp extends StatefulWidget {
  const SinalApp(this.settings, {super.key});
  final Map<String, String> settings;

  @override
  State<SinalApp> createState() => AppState();
}

class AppState extends State<SinalApp> with WidgetsBindingObserver {
  late String lang = widget.settings['lang'] ?? 'ar';
  bool unlocked = false;
  bool splashDone = false;

  Map<String, String> get settings => widget.settings;
  String t(String key) =>
      texts[key]?[lang == 'ar' ? 0 : 1] ?? key;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) lock();
  }

  void endSplash() => setState(() => splashDone = true);
  void lock() => setState(() => unlocked = false);
  void open() => setState(() => unlocked = true);
  void forgetPin() => setState(() => settings.remove('pin'));

  Future<void> save(Map<String, String> values) async {
    await AppDatabase.saveSettings(values);
    settings.addAll(values);
  }

  void toggleLang() {
    setState(() => lang = lang == 'ar' ? 'fr' : 'ar');
    save({'lang': lang});
  }

  AppBar bar(String title,
          {bool canLock = false, VoidCallback? onSettings}) =>
      AppBar(
        title: Text(t(title)),
        actions: [
          if (onSettings != null)
            IconButton(
              tooltip: t('settings'),
              onPressed: onSettings,
              icon: const Icon(Icons.settings),
            ),
          TextButton(
            onPressed: toggleLang,
            child: Text(lang == 'ar' ? 'Français' : 'العربية',
                style: const TextStyle(color: Colors.white)),
          ),
          if (canLock)
            IconButton(onPressed: lock, icon: const Icon(Icons.lock)),
        ],
      );

  Widget currentScreen() {
    if (!splashDone) return SplashScreen(this);
    if (!settings.containsKey('pin')) return SetupScreen(this);
    return unlocked ? HomeScreen(this) : LockScreen(this);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SINAL ARCHIVES',
      debugShowCheckedModeBanner: false,
      locale: Locale(lang),
      supportedLocales: const [Locale('ar'), Locale('fr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: blue),
        appBarTheme: const AppBarTheme(
            backgroundColor: blue, foregroundColor: Colors.white),
      ),
      home: currentScreen(),
    );
  }
}
