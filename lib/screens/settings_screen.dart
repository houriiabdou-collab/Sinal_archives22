import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../app.dart';
import '../db/archive_repository.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen(this.app, {super.key});
  final AppState app;

  @override
  State<SettingsScreen> createState() => _SettingsState();
}

class _SettingsState extends State<SettingsScreen> {
  bool busy = false;

  Future<void> _backup() async {
    setState(() => busy = true);
    try {
      final json = await ArchiveRepository.backupJson();
      final dir = await getApplicationDocumentsDirectory();
      final file = File(
          '${dir.path}/SINAL-ARCHIVES-backup-${DateTime.now().millisecondsSinceEpoch}.json');
      await file.writeAsString(json);
      await SharePlus.instance.share(ShareParams(
        text: 'Sauvegarde SINAL ARCHIVES',
        files: [XFile(file.path, mimeType: 'application/json')],
      ));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sauvegarde créée')),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _restore() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json'],
      withData: true,
    );
    final bytes = result?.files.single.bytes;
    final path = result?.files.single.path;
    if (bytes == null && path == null) return;
    setState(() => busy = true);
    try {
      final json = bytes != null
          ? String.fromCharCodes(bytes)
          : await File(path!).readAsString();
      await ArchiveRepository.restoreJson(json);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sauvegarde restaurée')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Fichier de sauvegarde invalide')),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _exportCsv() async {
    final boxes = await ArchiveRepository.boxes();
    final docs = await ArchiveRepository.documents();
    final buffer = StringBuffer();
    buffer.writeln('TYPE;REFERENCE;INTITULE;LOCALISATION;DATE');
    for (final box in boxes) {
      buffer.writeln(
          'BOITE;${box['code']};${box['title']};${box['location'] ?? ''};${box['created_at'] ?? ''}');
    }
    for (final doc in docs) {
      buffer.writeln(
          'DOCUMENT;${doc['code']};${doc['title']};${doc['doc_type'] ?? ''};${doc['created_at'] ?? ''}');
    }
    final dir = await getApplicationDocumentsDirectory();
    final file = File(
        '${dir.path}/SINAL-ARCHIVES-inventaire-${DateTime.now().millisecondsSinceEpoch}.csv');
    await file.writeAsString(buffer.toString());
    await SharePlus.instance.share(ShareParams(
      text: 'Registre SINAL ARCHIVES',
      files: [XFile(file.path, mimeType: 'text/csv')],
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: lightBg,
      appBar: AppBar(title: Text(widget.app.t('settings'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.language, color: blue),
              title: Text(widget.app.lang == 'ar' ? 'العربية' : 'Français'),
              trailing: FilledButton(
                onPressed: widget.app.toggleLang,
                child: Text(widget.app.lang == 'ar' ? 'FR' : 'AR'),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.backup, color: blue),
                  title: const Text('Sauvegarde JSON'),
                  subtitle: const Text('Exporte toutes les données locales'),
                  onTap: busy ? null : _backup,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.restore, color: blue),
                  title: const Text('Restaurer une sauvegarde'),
                  subtitle: const Text('Fusion sûre, aucune donnée supprimée'),
                  onTap: busy ? null : _restore,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.table_view, color: blue),
                  title: const Text('Export inventaire CSV'),
                  subtitle: const Text('Boîtes et documents'),
                  onTap: busy ? null : _exportCsv,
                ),
              ],
            ),
          ),
          if (busy)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}
