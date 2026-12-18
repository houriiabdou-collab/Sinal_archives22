import 'package:sqflite/sqflite.dart';

import 'app_database.dart';

Future<Map<String, int>> loadCounts() async {
  final db = AppDatabase.db;
  final boxes = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM boxes')) ??
      0;
  final folders = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM folders')) ??
      0;
  final documents = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM documents')) ??
      0;
  final services = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM services')) ??
      0;
  final movements = Sqflite.firstIntValue(await db.rawQuery(
          "SELECT COUNT(*) FROM movements WHERE status = 'sorti'")) ??
      0;
  final proposals = Sqflite.firstIntValue(await db.rawQuery(
          "SELECT COUNT(*) FROM disposal_proposals WHERE status = 'proposed'")) ??
      0;
  return {
    'boxes': boxes,
    'folders': folders,
    'documents': documents,
    'services': services,
    'movements': movements,
    'proposals': proposals,
  };
}
