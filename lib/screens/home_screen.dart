import 'package:flutter/material.dart';

import '../app.dart';
import '../widgets/common.dart';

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
