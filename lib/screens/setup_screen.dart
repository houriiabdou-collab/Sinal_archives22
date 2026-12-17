import 'package:flutter/material.dart';

import '../app.dart';
import '../db/app_database.dart';
import '../security/pin_hasher.dart';
import '../widgets/common.dart';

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
  bool busy = false;

  @override
  void dispose() {
    pin.dispose();
    confirm.dispose();
    super.dispose();
  }

  void next() {
    final ok = pin.text.length >= 4 && pin.text == confirm.text;
    setState(() {
      error = ok ? null : 'mismatch';
      if (ok) recovery = PinHasher.randomDigits(8);
    });
  }

  Future<void> finish() async {
    if (busy) return;
    setState(() => busy = true);
    final salt = PinHasher.randomDigits(16);
    const v = PinHasher.currentVersion;
    final pinHash = await PinHasher.hashAsync(pin.text, salt, v);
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
          FilledButton(
              onPressed: busy ? null : finish, child: Text(t('noted'))),
        ],
      ]),
    );
  }
}
