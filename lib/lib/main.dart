import 'package:flutter/material.dart';

void main() => runApp(const SinalApp());

class SinalApp extends StatelessWidget {
  const SinalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SINAL ARCHIVES',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF0D47A1)),
      home: Scaffold(
        appBar: AppBar(title: const Text('SINAL ARCHIVES')),
        body: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.inventory_2, size: 80, color: Color(0xFF0D47A1)),
              SizedBox(height: 24),
              Text('Test réussi', style: TextStyle(fontSize: 22)),
              SizedBox(height: 8),
              Text('نجحت التجربة',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(fontSize: 22)),
            ],
          ),
        ),
      ),
    );
  }
}
