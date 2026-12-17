import 'package:flutter/material.dart';

import 'app.dart';
import 'db/app_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppDatabase.open();
  final settings = await AppDatabase.loadSettings();
  runApp(SinalApp(settings));
}
