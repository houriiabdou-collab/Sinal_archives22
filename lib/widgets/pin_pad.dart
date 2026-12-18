import 'package:flutter/material.dart';

import '../app.dart';
import 'common.dart';

class PinPad extends StatelessWidget {
  const PinPad({
    super.key,
    required this.value,
    required this.maxLength,
    required this.onChanged,
    required this.onSubmit,
    this.enabled = true,
  });

  final String value;
  final int maxLength;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmit;
  final bool enabled;

  void _add(String d) {
    if (value.length < maxLength) onChanged(value + d);
  }

  void _back() {
    if (value.isNotEmpty) {
      onChanged(value.substring(0, value.length - 1));
    }
  }

  Widget _key(Widget child, VoidCallback onTap,
      {Color color = Colors.white}) {
    return Padding(
      padding: const EdgeInsets.all(6),
      child: Material(
        color: color,
        elevation: 2,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: enabled ? onTap : null,
          child: SizedBox(width: 76, height: 58, child: Center(child: child)),
        ),
      ),
    );
  }

  Widget _digit(String d) => _key(
        Text(d,
            style: const TextStyle(
                fontSize: 26, fontWeight: FontWeight.w600, color: navy)),
        () => _add(d),
      );

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < maxLength; i++)
                Container(
                  margin: const EdgeInsets.symmetric(
                      horizontal: 6, vertical: 16),
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < value.length ? blue : Colors.transparent,
                    border: Border.all(color: blue, width: 2),
                  ),
                ),
            ],
          ),
          for (final row in const [
            ['1', '2', '3'],
            ['4', '5', '6'],
            ['7', '8', '9'],
          ])
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [for (final d in row) _digit(d)],
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _key(const Icon(Icons.backspace_outlined, color: navy), _back),
              _digit('0'),
              _key(const Icon(Icons.check, color: Colors.white), onSubmit,
                  color: blue),
            ],
          ),
        ],
      ),
    );
  }
}

class PinShell extends StatelessWidget {
  const PinShell({super.key, required this.app, required this.children});

  final AppState app;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    const white = TextStyle(color: Colors.white);
    return Scaffold(
      backgroundColor: navy,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: app.toggleLang,
                child: Text(app.lang == 'ar' ? 'Français' : 'العربية',
                    style: white),
              ),
            ),
            const Icon(Icons.inventory_2, size: 56, color: Colors.white),
            const SizedBox(height: 8),
            const Text('SINAL ARCHIVES',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold)),
            Text(app.t('secure'),
                style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 16),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: lightBg,
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(32)),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(children: children),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
