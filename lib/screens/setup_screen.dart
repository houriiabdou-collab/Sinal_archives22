import 'package:flutter/material.dart';

import '../app.dart';
import '../db/app_database.dart';
import '../security/pin_hasher.dart';
import '../widgets/common.dart';
import '../widgets/pin_pad.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen(this.app, {super.key});
  final AppState app;

  @override
  State<SetupScreen> createState() => _SetupState();
}

class _SetupState extends State<SetupScreen> {
  String entry = '';
  String? firstPin;
  String? recovery;
  String? error;
  bool busy = false;

  void submit() {
    if (entry.length < 4) {
      setState(() => error = 'short');
      return;
    }
    if (firstPin == null) {
      setState(() {
        firstPin = entry;
        entry = '';
        error = null;
      });
    } else if (firstPin == entry) {
      setState(() {
        recovery = PinHasher.randomDigits(8);
        error = null;
      });
    } else {
      setState(() {
        firstPin = null;
        entry = '';
        error = 'mismatch';
      });
    }
  }

  Future<void> finish() async {
    if (busy) return;
    setState(() => busy = true);
    final salt = PinHasher.randomDigits(16);
    const v = PinHasher.currentVersion;
    final pinHash = await PinHasher.hashAsync(firstPin!, salt, v);
    final recoveryHash = await PinHasher.hashAsync(recovery!, salt, v);
    await widget.app.save({
      'salt': salt,
      'pin': pinHash,
      'pinKdf': v,
      'recovery': recoveryHash,
      'recoveryKdf': v,
      'fails': '0',
    });
    await AppDatabase.log('setup', 'PIN créé');
    widget.app.open();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.app.t;
    if (recovery != null) {
      return PinShell(app: widget.app, children: [
        Text(t('recovery'), style: titleStyle),
        const SizedBox(height: 16),
        Text(recovery!,
            style: const TextStyle(
                fontSize: 36, letterSpacing: 4, color: blue)),
        const SizedBox(height: 16),
        Text(t('recoveryHelp'), textAlign: TextAlign.center),
        const SizedBox(height: 24),
        FilledButton(
            onPressed: busy ? null : finish, child: Text(t('noted'))),
      ]);
    }
    return PinShell(app: widget.app, children: [
      Text(t(firstPin == null ? 'create' : 'confirm'), style: titleStyle),
      Text(t('pinHint')),
      PinPad(
        value: entry,
        maxLength: 6,
        onChanged: (v) => setState(() {
          entry = v;
          error = null;
        }),
        onSubmit: submit,
      ),
      if (error != null)
        Text(t(error!), style: const TextStyle(color: Colors.red)),
    ]);
  }
}
