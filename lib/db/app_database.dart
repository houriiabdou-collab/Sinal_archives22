import 'package:sqflite/sqflite.dart';

/// Base SQLite avec migrations. Pour changer le schema :
/// augmenter [version] et ajouter une etape dans [_steps].
class AppDatabase {
  AppDatabase._();

  static const int version = 3;
  static late Database db;

  static final Map<int, Future<void> Function(Database)> _steps = {
    2: _toV2,
    3: _toV3,
  };

  static Future<void> open() async {
    db = await openDatabase(
      '${await getDatabasesPath()}/sinal.db',
      version: version,
      onConfigure: (d) => d.execute('PRAGMA foreign_keys = ON'),
      onCreate: (d, v) async {
        await d.execute(
            'CREATE TABLE IF NOT EXISTS settings (name TEXT PRIMARY KEY, value TEXT NOT NULL)');
        await _migrate(d, 1, v);
      },
      onUpgrade: (d, from, to) => _migrate(d, from, to),
    );
  }

  static Future<void> _migrate(Database d, int from, int to) async {
    for (var v = from + 1; v <= to; v++) {
      final step = _steps[v];
      if (step != null) {
        await step(d);
      }
    }
  }

  static Future<void> _toV2(Database d) async {
    await d.execute('''
      CREATE TABLE services (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT,
        name TEXT NOT NULL UNIQUE
      )''');
    await d.execute('''
      CREATE TABLE boxes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL UNIQUE,
        title TEXT NOT NULL,
        service_id INTEGER REFERENCES services(id),
        year_from INTEGER,
        year_to INTEGER,
        doc_type TEXT,
        location TEXT,
        status TEXT NOT NULL DEFAULT 'actif',
        folder_count INTEGER NOT NULL DEFAULT 0,
        mixed INTEGER NOT NULL DEFAULT 0,
        notes TEXT,
        created_at TEXT NOT NULL
      )''');
    await d.execute('''
      CREATE TABLE box_contents (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        box_id INTEGER NOT NULL REFERENCES boxes(id) ON DELETE CASCADE,
        service_id INTEGER REFERENCES services(id),
        doc_type TEXT,
        year INTEGER,
        folder_count INTEGER NOT NULL DEFAULT 0
      )''');
    await d.execute('''
      CREATE TABLE folders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        box_id INTEGER NOT NULL REFERENCES boxes(id),
        code TEXT UNIQUE,
        title TEXT NOT NULL,
        service_id INTEGER REFERENCES services(id),
        year INTEGER,
        doc_type TEXT,
        retention_years INTEGER,
        notes TEXT,
        created_at TEXT NOT NULL
      )''');
    await d.execute('''
      CREATE TABLE audit_log (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        at TEXT NOT NULL,
        action TEXT NOT NULL,
        detail TEXT
      )''');
    await d.execute('CREATE INDEX idx_boxes_service ON boxes(service_id)');
    await d.execute('CREATE INDEX idx_folders_box ON folders(box_id)');
  }

  static Future<void> _toV3(Database d) async {
    await d.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT NOT NULL UNIQUE,
        display_name TEXT NOT NULL,
        role TEXT NOT NULL CHECK(role IN ('Admin','Archiviste','Viewer')),
        pin_hash TEXT NOT NULL,
        pin_salt TEXT NOT NULL,
        pin_kdf TEXT NOT NULL,
        active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )''');
    await d.execute('''
      CREATE TABLE documents (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL UNIQUE,
        title TEXT NOT NULL,
        box_id INTEGER REFERENCES boxes(id) ON DELETE SET NULL,
        folder_id INTEGER REFERENCES folders(id) ON DELETE SET NULL,
        service_id INTEGER REFERENCES services(id),
        doc_type TEXT NOT NULL,
        date_from TEXT,
        date_to TEXT,
        retention_years INTEGER,
        retention_end TEXT,
        status TEXT NOT NULL DEFAULT 'actif',
        digital_available INTEGER NOT NULL DEFAULT 0,
        notes TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )''');
    await d.execute('''
      CREATE TABLE movements (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        item_type TEXT NOT NULL CHECK(item_type IN ('boite','dossier','document')),
        item_id INTEGER NOT NULL,
        item_code TEXT NOT NULL,
        direction TEXT NOT NULL CHECK(direction IN ('sortie','retour')),
        recipient TEXT NOT NULL,
        reason TEXT NOT NULL,
        moved_at TEXT NOT NULL,
        due_at TEXT,
        returned_at TEXT,
        status TEXT NOT NULL DEFAULT 'sorti',
        created_by TEXT,
        notes TEXT
      )''');
    await d.execute('''
      CREATE TABLE digital_assets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        document_id INTEGER REFERENCES documents(id) ON DELETE CASCADE,
        file_name TEXT NOT NULL,
        file_path TEXT NOT NULL,
        mime_type TEXT,
        file_size INTEGER NOT NULL DEFAULT 0,
        checksum TEXT,
        created_at TEXT NOT NULL
      )''');
    await d.execute('''
      CREATE TABLE retention_rules (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        service_id INTEGER REFERENCES services(id),
        doc_type TEXT NOT NULL,
        retention_years INTEGER NOT NULL CHECK(retention_years >= 0),
        legal_basis TEXT,
        active INTEGER NOT NULL DEFAULT 1,
        UNIQUE(service_id, doc_type)
      )''');
    await d.execute('''
      CREATE TABLE disposal_proposals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        document_id INTEGER REFERENCES documents(id) ON DELETE SET NULL,
        box_id INTEGER REFERENCES boxes(id) ON DELETE SET NULL,
        proposal_number TEXT NOT NULL UNIQUE,
        reason TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'proposed',
        proposed_by TEXT,
        approved_by TEXT,
        approved_at TEXT,
        minute_number TEXT,
        minute_path TEXT,
        performed_at TEXT,
        created_at TEXT NOT NULL
      )''');
    await d.execute('CREATE INDEX idx_documents_code ON documents(code)');
    await d.execute('CREATE INDEX idx_documents_box ON documents(box_id)');
    await d.execute('CREATE INDEX idx_documents_service ON documents(service_id)');
    await d.execute('CREATE INDEX idx_movements_status ON movements(status)');
    await d.execute('CREATE INDEX idx_disposal_status ON disposal_proposals(status)');
  }

  static Future<Map<String, String>> loadSettings() async {
    final rows = await db.query('settings');
    return {
      for (final r in rows) r['name'] as String: r['value'] as String,
    };
  }

  static Future<void> saveSettings(Map<String, String> values) async {
    final batch = db.batch();
    values.forEach((k, v) => batch.insert(
        'settings', {'name': k, 'value': v},
        conflictAlgorithm: ConflictAlgorithm.replace));
    await batch.commit(noResult: true);
  }

  static Future<void> log(String action, [String detail = '']) =>
      db.insert('audit_log', {
        'at': DateTime.now().toIso8601String(),
        'action': action,
        'detail': detail,
      });
}
