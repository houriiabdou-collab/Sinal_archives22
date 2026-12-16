import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:sqflite/sqflite.dart';

late Database db;

const blue = Color(0xFF0D47A1);

const texts = <String, List<String>>{
  'app': ['SINAL ARCHIVES', 'SINAL ARCHIVES'],
  'create': ['أنشئ رمز PIN', 'Créez votre code PIN'],
  'pin': ['الرمز (4 إلى 6 أرقام)', 'Code (4 à 6 chiffres)'],
  'confirm': ['أعد كتابة الرمز', 'Confirmez le code'],
  'next': ['التالي', 'Suivant'],
  'mismatch': ['الرمز قصير أو غير متطابق', 'Code trop court ou différent'],
  'recovery': ['رمز الاسترجاع', 'Code de récupération'],
  'recoveryHelp': [
    'اكتبه في ورقة. تحتاجه إذا نسيت رمز PIN.',
    'Notez-le sur papier. Il sert si vous oubliez le PIN.'
  ],
  'noted': ['كتبته', "C'est noté"],
  'unlock': ['دخول', 'Entrer'],
  'enterPin': ['أدخل رمز PIN', 'Code PIN'],
  'enterRecovery': ['أدخل رمز الاسترجاع', 'Code de récupération'],
  'wrong': ['رمز خاطئ', 'Code incorrect'],
  'wait': ['محاولات كثيرة، انتظر 30 ثانية', 'Attendez 30 secondes'],
  'forgot': ['نسيت الرمز؟', 'Code oublié ?'],
  'back': ['رجوع', 'Retour'],
  'home': ['لوحة التحكم', 'Tableau de bord'],
  'soon': ['قريبا', 'Bientôt'],
  'inventory': ['جرد الأرشيف', 'Inventaire'],
  'boxes': ['الملفات والعلب', 'Dossiers et boîtes'],
  'numbering': ['التصنيف والترقيم', 'Classement et numérotation'],
  'services': ['المصالح', 'Services'],
  'digital': ['الأرشيف الرقمي', 'Archives numériques'],
  'movements': ['الدخول والخروج', 'Entrées et sorties'],
  'disposal': ['الإتلاف والتقارير والنسخ', 'Élimination et rapports'],
};

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  db = await openDatabase(
    '${await getDatabasesPath()}/sinal.db',
    version: 1,
    onCreate: (d, v) => d.execute(
        'CREATE TABLE settings (name TEXT PRIMARY KEY, value TEXT NOT NULL)'),
  );
  final rows = await db.query('settings');
  runApp(SinalApp({
    for (final r in rows) r['name'] as String: r['value'] as String,
  }));
}

String randomDigits(int n) {
  final r = Random.secure();
  return List.generate(n, (_) => r.nextInt(10)).join();
}

String hashOf(String text, String salt) {
  List<int> bytes = utf8.encode('$salt$text');
  for (var i = 0; i < 10000; i++) {
    bytes = sha256.convert(bytes).bytes;
  }
  return base64Encode(bytes);
}

Widget page(List<Widget> children) => Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(children: children),
      ),
    );

Widget codeField(TextEditingController c, String label, {int max = 6}) =>
    Padding(
      padding: const EdgeInsets.only(top: 12),
      child: TextField(
        controller: c,
        obscureText: true,
        maxLength: max,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
            labelText: label, border: const OutlineInputBorder()),
      ),
    );

class SinalApp extends StatefulWidget {
  const SinalApp(this.settings, {super.key});
  final Map<String, String> settings;

  @override
  State<SinalApp> createState() => AppState();
}

class AppState extends State<SinalApp> with WidgetsBindingObserver {
  late String lang = widget.settings['lang'] ?? 'ar';
  bool unlocked = false;

  Map<String, String> get settings => widget.settings;
  String t(String key) => texts[key]![lang == 'ar' ? 0 : 1];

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

  void lock() => setState(() => unlocked = false);
  void open() => setState(() => unlocked = true);
  void forgetPin() => setState(() => settings.remove('pin'));

  Future<void> save(Map<String, String> values) async {
    final batch = db.batch();
    values.forEach((k, v) => batch.insert(
        'settings', {'name': k, 'value': v},
        conflictAlgorithm: ConflictAlgorithm.replace));
    await batch.commit(noResult: true);
    settings.addAll(values);
  }

  void toggleLang() {
    setState(() => lang = lang == 'ar' ? 'fr' : 'ar');
    save({'lang': lang});
  }

  AppBar bar(String title, {bool canLock = false}) => AppBar(
        title: Text(t(title)),
        actions: [
          TextButton(
            onPressed: toggleLang,
            child: Text(lang == 'ar' ? 'Français' : 'العربية',
                style: const TextStyle(color: Colors.white)),
          ),
          if (canLock)
            IconButton(onPressed: lock, icon: const Icon(Icons.lock)),
        ],
      );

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
      home: !settings.containsKey('pin')
          ? SetupScreen(this)
          : unlocked
              ? HomeScreen(this)
              : LockScreen(this),
    );
  }
}

class SetupScreen extends StatefulWidget {
  const SetupScreen(this.app, {super.key});
  final AppState app;

  @override
  State<SetupScreen> createState() => _SetupState();
}

class _SetupState extends State<SetupScreen> {
  final pin = TextEditingController();
  final confirm = TextEditingController();
  String? recovery;
  String? error;

  void next() {
    final ok = pin.text.length >= 4 && pin.text == confirm.text;
    setState(() {
      error = ok ? null : 'mismatch';
      if (ok) recovery = randomDigits(8);
    });
  }

  Future<void> finish() async {
    final salt = randomDigits(16);
    await widget.app.save({
      'salt': salt,
      'pin': hashOf(pin.text, salt),
      'recovery': hashOf(recovery!, salt),
      'fails': '0',
    });
    widget.app.open();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.app.t;
    const big = TextStyle(fontSize: 22);
    return Scaffold(
      appBar: widget.app.bar('app'),
      body: page([
        if (recovery == null) ...[
          Text(t('create'), style: big),
          codeField(pin, t('pin')),
          codeField(confirm, t('confirm')),
          if (error != null)
            Text(t(error!), style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 16),
          FilledButton(onPressed: next, child: Text(t('next'))),
        ] else ...[
          Text(t('recovery'), style: big),
          const SizedBox(height: 16),
          Text(recovery!,
              style: const TextStyle(fontSize: 36, letterSpacing: 4)),
          const SizedBox(height: 16),
          Text(t('recoveryHelp'), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: finish, child: Text(t('noted'))),
        ],
      ]),
    );
  }
}

class LockScreen extends StatefulWidget {
  const LockScreen(this.app, {super.key});
  final AppState app;

  @override
  State<LockScreen> createState() => _LockState();
}

class _LockState extends State<LockScreen> {
  final code = TextEditingController();
  bool recovering = false;
  String? error;

  Future<void> submit() async {
    final app = widget.app;
    final s = app.settings;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now < int.parse(s['lockedUntil'] ?? '0')) {
      setState(() => error = 'wait');
      return;
    }
    if (hashOf(code.text, s['salt']!) ==
        s[recovering ? 'recovery' : 'pin']) {
      await app.save({'fails': '0'});
      if (recovering) {
        app.forgetPin();
      } else {
        app.open();
      }
      return;
    }
    final fails = int.parse(s['fails'] ?? '0') + 1;
    final blocked = fails % 5 == 0;
    await app.save({
      'fails': '$fails',
      if (blocked) 'lockedUntil': '${now + 30000}',
    });
    if (!mounted) return;
    code.clear();
    setState(() => error = blocked ? 'wait' : 'wrong');
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.app.t;
    return Scaffold(
      appBar: widget.app.bar('app'),
      body: page([
        const Icon(Icons.lock, size: 64, color: blue),
        codeField(code, t(recovering ? 'enterRecovery' : 'enterPin'),
            max: recovering ? 8 : 6),
        if (error != null)
          Text(t(error!), style: const TextStyle(color: Colors.red)),
        const SizedBox(height: 16),
        FilledButton(onPressed: submit, child: Text(t('unlock'))),
        TextButton(
          onPressed: () => setState(() {
            recovering = !recovering;
            error = null;
            code.clear();
          }),
          child: Text(t(recovering ? 'back' : 'forgot')),
        ),
      ]),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen(this.app, {super.key});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    const modules = {
      'inventory': Icons.list_alt,
      'boxes': Icons.inventory_2,
      'numbering': Icons.tag,
      'services': Icons.apartment,
      'digital': Icons.description,
      'movements': Icons.swap_horiz,
      'disposal': Icons.assessment,
    };
    return Scaffold(
      appBar: app.bar('home', canLock: true),
      body: GridView.count(
        crossAxisCount: 2,
        padding: const EdgeInsets.all(12),
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        children: [
          for (final m in modules.entries)
            Card(
              child: InkWell(
                onTap: () => ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(app.t('soon')))),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(m.value, size: 44, color: blue),
                      const SizedBox(height: 8),
                      Text(app.t(m.key), textAlign: TextAlign.center),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
