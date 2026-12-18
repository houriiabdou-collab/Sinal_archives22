import 'dart:async';

import 'package:flutter/material.dart';

import '../app.dart';
import '../widgets/common.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen(this.app, {super.key});
  final AppState app;

  @override
  State<SplashScreen> createState() => _SplashState();
}

class _SplashState extends State<SplashScreen> {
  Timer? timer;

  @override
  void initState() {
    super.initState();
    timer = Timer(const Duration(milliseconds: 1800), widget.app.endSplash);
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: blueGradient,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(28),
              decoration: const BoxDecoration(
                  shape: BoxShape.circle, color: Colors.white24),
              child: const Icon(Icons.inventory_2,
                  size: 80, color: Colors.white),
            ),
            const SizedBox(height: 24),
            const Text('SINAL',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 44,
                    fontWeight: FontWeight.w800)),
            const Text('ARCHIVES',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 3)),
            const SizedBox(height: 8),
            Text(widget.app.t('tagline'),
                style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 48),
            const SizedBox(
              width: 200,
              child: LinearProgressIndicator(
                  color: Colors.white, backgroundColor: Colors.white24),
            ),
            const SizedBox(height: 12),
            Text(widget.app.t('loading'),
                style: const TextStyle(color: Colors.white)),
          ],
        ),
      ),
    );
  }
}
