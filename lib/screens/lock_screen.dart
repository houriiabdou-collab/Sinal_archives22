import 'package:flutter/material.dart';

import '../app.dart';
import '../db/app_database.dart';
import '../security/pin_hasher.dart';
import '../widgets/common.dart';
import '../widgets/pin_pad.dart';

class LockScreen extends StatefulWidget {
  const LockScreen(this.app, {super.key});
  final AppState app;

  @override
  State<LockScreen> createState() => _LockState();
}

class _LockState extends State<LockScreen> {
  String entry = '';
  bool recovering = false;
  bool busy = false;
  String? error;

  Future<void> submit() async {
    if (busy || entry.isEmpty) return;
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
    final code = entry;
    final h = await PinHasher.hashAsync(code, salt, kdf);
    if (!mounted) return;
    if (PinHasher.same(h, s[field] ?? '')) {
      final updates = <String, String>{'fails': '0'};
      // Migration silencieuse de l'ancien PIN vers PBKDF2.
      if (!recovering && kdf != PinHasher.currentVersion) {
        updates['pin'] = await PinHasher.hashAsync(
            code, salt, PinHasher.currentVersion);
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
    setState(() {
      entry = '';
      busy = false;
      error = blocked ? 'wait' : 'wrong';
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.app.t;
    return PinShell(app: widget.app, children: [
      Text(t(recovering ? 'enterRecovery' : 'enterPin'), style: titleStyle),
      PinPad(
        value: entry,
        maxLength: recovering ? 8 : 6,
        enabled: !busy,
        onChanged: (v) => setState(() {
          entry = v;
          error = null;
        }),
        onSubmit: submit,
      ),
      if (error != null)
        Text(t(error!), style: const TextStyle(color: Colors.red)),
      TextButton(
        onPressed: () => setState(() {
          recovering = !recovering;
          error = null;
          entry = '';
        }),
        child: Text(t(recovering ? 'back' : 'forgot')),
      ),
    ]);
  }
}
