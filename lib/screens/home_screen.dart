import 'package:flutter/material.dart';

import '../app.dart';
import '../db/stats.dart';
import '../widgets/common.dart';
import 'modules_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen(this.app, {super.key});
  final AppState app;

  @override
  State<HomeScreen> createState() => _HomeState();
}

class _HomeState extends State<HomeScreen> {
  static const modules = <String, IconData>{
    'inventory': Icons.list_alt,
    'boxes': Icons.inventory_2,
    'numbering': Icons.tag,
    'services': Icons.apartment,
    'digital': Icons.cloud_upload_outlined,
    'movements': Icons.swap_horiz,
    'disposal': Icons.delete_sweep_outlined,
  };

  late final Future<Map<String, int>> counts = loadCounts();
  int tab = 0;

  void soon([String? message]) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(
            content: Text(message == null ? widget.app.t('soon') : message)));
  }

  void openModule(String module) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ModuleScreen(widget.app, module),
    ));
  }

  Widget stat(IconData icon, String label, int? value) => Expanded(
        child: Card(
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(icon, size: 36, color: blue),
                const SizedBox(width: 12),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(value?.toString() ?? '…',
                          style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                              color: navy)),
                      Text(label),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final t = widget.app.t;
    return Scaffold(
      backgroundColor: lightBg,
      appBar: widget.app.bar(
        'app',
        canLock: true,
        onSettings: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => SettingsScreen(widget.app)),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFF1976D2), navy]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${t('hello')} 👋',
                    style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
                const SizedBox(height: 4),
                Text(t('welcome'),
                    style: const TextStyle(color: Colors.white70)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FutureBuilder<Map<String, int>>(
            future: counts,
            builder: (context, snap) {
              final data = snap.data;
              return Row(
                children: [
                  stat(Icons.inventory_2, t('boxesLabel'), data?['boxes']),
                  const SizedBox(width: 8),
                  stat(Icons.description, t('docsLabel'),
                      data?['documents']),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          Text(t('mainModules'), style: titleStyle),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.4,
            children: [
              for (final m in modules.entries)
                Card(
                  color: Colors.white,
                  child: InkWell(
                    onTap: () => openModule(m.key),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(m.value, size: 38, color: blue),
                          const SizedBox(height: 8),
                          Text(t(m.key), textAlign: TextAlign.center),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) {
          setState(() => tab = i);
          if (i == 1) openModule('inventory');
          if (i == 2) openModule('disposal');
          if (i == 3) openModule('services');
        },
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home),
              label: t('navHome')),
          NavigationDestination(
              icon: const Icon(Icons.search), label: t('navSearch')),
          NavigationDestination(
              icon: const Icon(Icons.bar_chart), label: t('navReports')),
          NavigationDestination(
              icon: const Icon(Icons.person_outline),
              label: t('navProfile')),
        ],
      ),
    );
  }
}
