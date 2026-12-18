import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import 'app_database.dart';

class ArchiveRepository {
  ArchiveRepository._();

  static Database get _db => AppDatabase.db;

  static Future<int> createService({
    required String code,
    required String name,
  }) async {
    final id = await _db.insert('services', {'code': code, 'name': name});
    await AppDatabase.log('service_created', '$code - $name');
    return id;
  }

  static Future<int> createBox({
    required String code,
    required String title,
    int? serviceId,
    int? yearFrom,
    int? yearTo,
    String? docType,
    String? location,
    String? notes,
  }) async {
    final now = DateTime.now().toIso8601String();
    final id = await _db.insert('boxes', {
      'code': code,
      'title': title,
      'service_id': serviceId,
      'year_from': yearFrom,
      'year_to': yearTo,
      'doc_type': docType,
      'location': location,
      'notes': notes,
      'created_at': now,
    });
    await AppDatabase.log('box_created', '$code - $title');
    return id;
  }

  static Future<int> createFolder({
    required int boxId,
    required String code,
    required String title,
    int? serviceId,
    int? year,
    String? docType,
    int? retentionYears,
    String? notes,
  }) async {
    final id = await _db.insert('folders', {
      'box_id': boxId,
      'code': code,
      'title': title,
      'service_id': serviceId,
      'year': year,
      'doc_type': docType,
      'retention_years': retentionYears,
      'notes': notes,
      'created_at': DateTime.now().toIso8601String(),
    });
    await AppDatabase.log('folder_created', '$code - $title');
    return id;
  }

  static Future<int> createDocument({
    required String code,
    required String title,
    int? boxId,
    int? folderId,
    int? serviceId,
    required String docType,
    String? dateFrom,
    String? dateTo,
    int? retentionYears,
    String? notes,
  }) async {
    final now = DateTime.now().toIso8601String();
    final retentionEnd = retentionYears == null
        ? null
        : DateTime.tryParse(dateTo ?? dateFrom ?? now)
            ?.add(Duration(days: retentionYears * 365))
            .toIso8601String();
    final id = await _db.insert('documents', {
      'code': code,
      'title': title,
      'box_id': boxId,
      'folder_id': folderId,
      'service_id': serviceId,
      'doc_type': docType,
      'date_from': dateFrom,
      'date_to': dateTo,
      'retention_years': retentionYears,
      'retention_end': retentionEnd,
      'notes': notes,
      'created_at': now,
      'updated_at': now,
    });
    await AppDatabase.log('document_created', '$code - $title');
    return id;
  }

  static Future<int> createMovement({
    required String itemType,
    required int itemId,
    required String itemCode,
    required String recipient,
    required String reason,
    String? dueAt,
  }) async {
    final id = await _db.insert('movements', {
      'item_type': itemType,
      'item_id': itemId,
      'item_code': itemCode,
      'direction': 'sortie',
      'recipient': recipient,
      'reason': reason,
      'moved_at': DateTime.now().toIso8601String(),
      'due_at': dueAt,
      'status': 'sorti',
    });
    await AppDatabase.log('movement_created', '$itemCode vers $recipient');
    return id;
  }

  static Future<int> returnMovement(int movementId) async {
    await _db.update(
      'movements',
      {
        'direction': 'retour',
        'returned_at': DateTime.now().toIso8601String(),
        'status': 'retourne',
      },
      where: 'id = ?',
      whereArgs: [movementId],
    );
    await AppDatabase.log('movement_returned', 'Mouvement $movementId');
    return movementId;
  }

  static Future<int> proposeDisposal({
    required int? documentId,
    required int? boxId,
    required String reason,
    required String proposedBy,
  }) async {
    final id = await _db.insert('disposal_proposals', {
      'document_id': documentId,
      'box_id': boxId,
      'proposal_number':
          'PRO-${DateTime.now().millisecondsSinceEpoch}',
      'reason': reason,
      'status': 'proposed',
      'proposed_by': proposedBy,
      'created_at': DateTime.now().toIso8601String(),
    });
    await AppDatabase.log('disposal_proposed', 'Proposition $id');
    return id;
  }

  static Future<void> approveDisposal({
    required int proposalId,
    required String approvedBy,
  }) async {
    await _db.update(
      'disposal_proposals',
      {
        'status': 'approved',
        'approved_by': approvedBy,
        'approved_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [proposalId],
    );
    await AppDatabase.log('disposal_approved', 'Proposition $proposalId');
  }

  static Future<List<Map<String, Object?>>> services() =>
      _db.query('services', orderBy: 'name');

  static Future<List<Map<String, Object?>>> boxes({String? query}) =>
      _db.query(
        'boxes',
        where: query == null || query.isEmpty ? null : 'code LIKE ? OR title LIKE ?',
        whereArgs: query == null || query.isEmpty ? null : ['%$query%', '%$query%'],
        orderBy: 'created_at DESC',
      );

  static Future<List<Map<String, Object?>>> folders({int? boxId}) =>
      _db.query(
        'folders',
        where: boxId == null ? null : 'box_id = ?',
        whereArgs: boxId == null ? null : [boxId],
        orderBy: 'code',
      );

  static Future<List<Map<String, Object?>>> documents({String? query}) =>
      _db.query(
        'documents',
        where: query == null || query.isEmpty ? null : 'code LIKE ? OR title LIKE ?',
        whereArgs: query == null || query.isEmpty ? null : ['%$query%', '%$query%'],
        orderBy: 'created_at DESC',
      );

  static Future<List<Map<String, Object?>>> movements({String? status}) =>
      _db.query(
        'movements',
        where: status == null ? null : 'status = ?',
        whereArgs: status == null ? null : [status],
        orderBy: 'moved_at DESC',
      );

  static Future<List<Map<String, Object?>>> disposalProposals() =>
      _db.query('disposal_proposals', orderBy: 'created_at DESC');

  static Future<List<Map<String, Object?>>> dueForDisposal() => _db.rawQuery('''
    SELECT d.*, s.name AS service_name
    FROM documents d
    LEFT JOIN services s ON s.id = d.service_id
    WHERE d.status = 'actif'
      AND d.retention_end IS NOT NULL
      AND d.retention_end <= ?
      AND NOT EXISTS (
        SELECT 1 FROM disposal_proposals p
        WHERE p.document_id = d.id
          AND p.status != 'performed'
      )
    ORDER BY d.retention_end
  ''', [DateTime.now().toIso8601String()]);

  static Future<String> backupJson() async {
    const tables = [
      'settings',
      'services',
      'boxes',
      'box_contents',
      'folders',
      'documents',
      'digital_assets',
      'movements',
      'retention_rules',
      'disposal_proposals',
      'audit_log',
    ];
    final backup = <String, Object?>{'schema_version': version, 'created_at': DateTime.now().toIso8601String()};
    for (final table in tables) {
      backup[table] = await _db.query(table);
    }
    return const JsonEncoder.withIndent('  ').convert(backup);
  }

  static int get version => AppDatabase.version;

  static Future<void> restoreJson(String json) async {
    final backup = jsonDecode(json) as Map<String, dynamic>;
    final restorableTables = [
      'settings',
      'services',
      'boxes',
      'box_contents',
      'folders',
      'documents',
      'digital_assets',
      'movements',
      'retention_rules',
      'disposal_proposals',
      'audit_log',
    ];
    await _db.transaction((txn) async {
      for (final table in restorableTables) {
        final rows = backup[table];
        if (rows is! List) continue;
        for (final row in rows) {
          if (row is Map) {
            await txn.insert(table, Map<String, Object?>.from(row),
                conflictAlgorithm: ConflictAlgorithm.ignore);
          }
        }
      }
    });
  }
}
