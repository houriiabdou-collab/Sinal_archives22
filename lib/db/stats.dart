import 'package:sqflite/sqflite.dart';

import 'app_database.dart';

Future<Map<String, int>> loadCounts() async {
  final db = AppDatabase.db;
  final boxes = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM boxes')) ??
      0;
  final docs = Sqflite.firstIntValue(await db
          .rawQuery('SELECT COALESCE(SUM(folder_count), 0) FROM boxes')) ??
      0;
  return {'boxes': boxes, 'documents': docs};
}
