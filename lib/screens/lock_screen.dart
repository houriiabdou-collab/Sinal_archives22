import 'package:flutter/material.dart';

import '../app.dart';
import '../db/app_database.dart';
import '../security/pin_hasher.dart';
import '../widgets/common.dart';

class LockScreen extends StatefulWidget {
  const LockScreen(this.app, {super.key});
  final AppState app;

  @override
  State<LockScreen> createState() => _LockState();
}

class _LockState extends State<LockScreen> {
  final code = TextEditingController();
  bool recovering = false;
  bool busy = false;
  String? error;

  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy) return;
    final app = widget.app;
    final s = app.settings;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now < int.parse(s['lockedUntil'] ?? '0')) {
      setState(() => error = 'wait');
      return;
    }
    setState(() => busy = true);
    final field = recovering ? 'recovery' : 'pin';
    final kdf = s['${field}Kdf'] ?? PinHasher.legacyVersion;
    final salt = s['salt']!;
    final h = await PinHasher.hashAsync(code.text, salt, kdf);
    if (!mounted) return;
    if (PinHasher.same(h, s[field] ?? '')) {
      final updates = <String, String>{'fails': '0'};
      // Migration silencieuse de l'ancien PIN vers PBKDF2.
      if (!recovering && kdf != PinHasher.currentVersion) {
        updates['pin'] = await PinHasher.hashAsync(
            code.text, salt, PinHasher.currentVersion);
        updates['pinKdf'] = PinHasher.currentVersion;
      }
      await app.save(updates);
      await AppDatabase.log(recovering ? 'recovery' : 'login');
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
    await AppDatabase.log('login_failed', 'tentative $fails');
    if (!mounted) return;
    code.clear();
    setState(() {
      busy = false;
      error = blocked ? 'wait' : 'wrong';
    });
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
        FilledButton(
            onPressed: busy ? null : submit, child: Text(t('unlock'))),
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
