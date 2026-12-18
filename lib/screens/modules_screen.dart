import 'package:flutter/material.dart';

import '../app.dart';
import '../db/archive_repository.dart';
import '../widgets/common.dart';

class ModuleScreen extends StatefulWidget {
  const ModuleScreen(this.app, this.module, {super.key});
  final AppState app;
  final String module;

  @override
  State<ModuleScreen> createState() => _ModuleState();
}

class _ModuleState extends State<ModuleScreen> {
  final queryController = TextEditingController();
  List<Map<String, Object?>> rows = [];
  bool loading = true;
  String query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    queryController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    List<Map<String, Object?>> data;
    switch (widget.module) {
      case 'inventory':
        data = await ArchiveRepository.documents(query: query);
        break;
      case 'boxes':
      case 'numbering':
        data = await ArchiveRepository.boxes(query: query);
        break;
      case 'services':
        data = await ArchiveRepository.services();
        break;
      case 'digital':
        data = await ArchiveRepository.documents(query: query);
        break;
      case 'movements':
        data = await ArchiveRepository.movements();
        break;
      case 'disposal':
        data = await ArchiveRepository.disposalProposals();
        break;
      default:
        data = await ArchiveRepository.folders();
    }
    if (!mounted) return;
    setState(() {
      rows = data;
      loading = false;
    });
  }

  String _title() => widget.app.t(widget.module);

  String _primary(Map<String, Object?> row) {
    if (widget.module == 'services') return '${row['code'] ?? ''} ${row['name'] ?? ''}'.trim();
    if (widget.module == 'movements') {
      return '${row['item_code'] ?? ''} - ${row['recipient'] ?? ''}';
    }
    if (widget.module == 'disposal') {
      return '${row['proposal_number'] ?? ''} - ${row['status'] ?? ''}';
    }
    return '${row['code'] ?? ''} ${row['title'] ?? ''}'.trim();
  }

  String _secondary(Map<String, Object?> row) {
    switch (widget.module) {
      case 'boxes':
      case 'numbering':
        return '${row['location'] ?? ''} | ${row['year_from'] ?? ''}-${row['year_to'] ?? ''}'
            .replaceAll(' - ', ' ');
      case 'services':
        return '${row['name'] ?? ''}';
      case 'movements':
        return '${row['reason'] ?? ''} | ${row['moved_at'] ?? ''}';
      case 'disposal':
        return '${row['reason'] ?? ''}';
      case 'digital':
        final available = row['digital_available'] == 1;
        return '${row['doc_type'] ?? ''} | ${available ? 'numérique' : 'sans fichier'}';
      default:
        return '${row['doc_type'] ?? ''} | ${row['year'] ?? row['date_to'] ?? ''}';
    }
  }

  Future<void> _add() async {
    switch (widget.module) {
      case 'services':
        await _serviceForm();
        break;
      case 'boxes':
      case 'numbering':
        await _boxForm();
        break;
      case 'inventory':
      case 'digital':
        await _documentForm();
        break;
      case 'movements':
        await _movementForm();
        break;
      case 'disposal':
        await _disposalForm();
        break;
      default:
        await _folderForm();
    }
  }

  Future<void> _serviceForm() async {
    final code = TextEditingController();
    final name = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(widget.app.t('services')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: code, decoration: const InputDecoration(labelText: 'Code')),
          TextField(controller: name, decoration: const InputDecoration(labelText: 'Nom')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Créer')),
        ],
      ),
    );
    if (ok == true && name.text.trim().isNotEmpty) {
      await ArchiveRepository.createService(code: code.text.trim(), name: name.text.trim());
      await _load();
    }
  }

  Future<void> _boxForm() async {
    final code = TextEditingController();
    final title = TextEditingController();
    final location = TextEditingController();
    final year = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(widget.app.t('boxes')),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: code, decoration: const InputDecoration(labelText: 'Référence unique')),
            TextField(controller: title, decoration: const InputDecoration(labelText: 'Intitulé')),
            TextField(controller: location, decoration: const InputDecoration(labelText: 'Localisation')),
            TextField(controller: year, keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Année')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Créer')),
        ],
      ),
    );
    if (ok == true && code.text.trim().isNotEmpty && title.text.trim().isNotEmpty) {
      final y = int.tryParse(year.text);
      await ArchiveRepository.createBox(
        code: code.text.trim(),
        title: title.text.trim(),
        yearFrom: y,
        yearTo: y,
        location: location.text.trim(),
      );
      await _load();
    }
  }

  Future<void> _folderForm() async {
    final code = TextEditingController();
    final title = TextEditingController();
    final boxId = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(widget.app.t('boxes')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: boxId, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'ID boîte')),
          TextField(controller: code, decoration: const InputDecoration(labelText: 'Référence dossier')),
          TextField(controller: title, decoration: const InputDecoration(labelText: 'Intitulé')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Créer')),
        ],
      ),
    );
    final b = int.tryParse(boxId.text);
    if (ok == true && b != null && code.text.trim().isNotEmpty && title.text.trim().isNotEmpty) {
      await ArchiveRepository.createFolder(
        boxId: b,
        code: code.text.trim(),
        title: title.text.trim(),
      );
      await _load();
    }
  }

  Future<void> _documentForm() async {
    final code = TextEditingController();
    final title = TextEditingController();
    final type = TextEditingController(text: 'Document');
    final retention = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(widget.app.t('inventory')),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: code, decoration: const InputDecoration(labelText: 'Référence unique')),
            TextField(controller: title, decoration: const InputDecoration(labelText: 'Intitulé')),
            TextField(controller: type, decoration: const InputDecoration(labelText: 'Type')),
            TextField(controller: retention, keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'DUA (années, optionnel)')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Créer')),
        ],
      ),
    );
    if (ok == true && code.text.trim().isNotEmpty && title.text.trim().isNotEmpty) {
      await ArchiveRepository.createDocument(
        code: code.text.trim(),
        title: title.text.trim(),
        docType: type.text.trim(),
        retentionYears: int.tryParse(retention.text),
      );
      await _load();
    }
  }

  Future<void> _movementForm() async {
    final code = TextEditingController();
    final itemId = TextEditingController(text: '1');
    final recipient = TextEditingController();
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(widget.app.t('movements')),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: code, decoration: const InputDecoration(labelText: 'Code boîte/dossier')),
            TextField(controller: itemId, keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'ID élément')),
            TextField(controller: recipient, decoration: const InputDecoration(labelText: 'Destinataire')),
            TextField(controller: reason, decoration: const InputDecoration(labelText: 'Motif')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Enregistrer')),
        ],
      ),
    );
    final id = int.tryParse(itemId.text);
    if (ok == true && id != null && recipient.text.trim().isNotEmpty) {
      await ArchiveRepository.createMovement(
        itemType: 'boite',
        itemId: id,
        itemCode: code.text.trim(),
        recipient: recipient.text.trim(),
        reason: reason.text.trim(),
      );
      await _load();
    }
  }

  Future<void> _disposalForm() async {
    final documentId = TextEditingController();
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(widget.app.t('disposal')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: documentId, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'ID document')),
          TextField(controller: reason, decoration: const InputDecoration(labelText: 'Motif réglementaire')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Proposer')),
        ],
      ),
    );
    final id = int.tryParse(documentId.text);
    if (ok == true && id != null && reason.text.trim().isNotEmpty) {
      await ArchiveRepository.proposeDisposal(
        documentId: id,
        boxId: null,
        reason: reason.text.trim(),
        proposedBy: 'Archiviste',
      );
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final searchable = const {
      'inventory',
      'boxes',
      'numbering',
      'digital',
    }.contains(widget.module);
    return Scaffold(
      backgroundColor: lightBg,
      appBar: AppBar(
        title: Text(_title()),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _add,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          if (searchable)
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: queryController,
                onChanged: (value) {
                  query = value;
                  _load();
                },
                decoration: InputDecoration(
                  hintText: widget.app.t('navSearch'),
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : rows.isEmpty
                    ? Center(child: Text(widget.app.t('soon')))
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.separated(
                          padding: const EdgeInsets.all(12),
                          itemCount: rows.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final row = rows[i];
                            return Card(
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: blue,
                                  foregroundColor: Colors.white,
                                  child: const Icon(Icons.inventory_2),
                                ),
                                title: Text(_primary(row)),
                                subtitle: Text(_secondary(row)),
                                trailing: widget.module == 'movements'
                                    ? IconButton(
                                        tooltip: 'Retour',
                                        onPressed: row['status'] == 'sorti'
                                            ? () async {
                                                await ArchiveRepository
                                                    .returnMovement(row['id'] as int);
                                                await _load();
                                              }
                                            : null,
                                        icon: const Icon(Icons.assignment_return),
                                      )
                                    : widget.module == 'disposal'
                                        ? IconButton(
                                            tooltip: 'Approuver',
                                            onPressed: row['status'] == 'proposed'
                                                ? () async {
                                                    await ArchiveRepository.approveDisposal(
                                                      proposalId: row['id'] as int,
                                                      approvedBy: 'Responsable',
                                                    );
                                                    await _load();
                                                  }
                                                : null,
                                            icon: const Icon(Icons.verified),
                                          )
                                        : null,
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
