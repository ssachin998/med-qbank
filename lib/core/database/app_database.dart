import 'dart:developer' as developer;
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

/// SQLite owner for the offline-first app. Repositories will be added in later
/// phases; keeping schema/migrations here makes upgrades explicit and testable.
class AppDatabase {
  static const _name = 'med_qbank.db';
  static const _version = 7;
  Database? _database;

  Future<void> initialize() async {
    if (_database != null) return;
    final Directory directory = await getApplicationDocumentsDirectory();
    try {
      _database = await openDatabase(
        p.join(directory.path, _name),
        version: _version,
        onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: _createSchema,
        onUpgrade: _migrate,
      );
      await _verifySchema(_database!);
    } catch (error, stackTrace) {
      developer.log('SQLite initialization failed',
          name: 'MedQBank.Database', error: error, stackTrace: stackTrace);
      _database = null;
      rethrow;
    }
  }

  Database get db {
    final database = _database;
    if (database == null) {
      throw StateError('AppDatabase has not been initialized.');
    }
    return database;
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }

  Future<void> _verifySchema(Database database) async {
    const requiredTables = {
      'subjects',
      'modules',
      'topics',
      'questions',
      'question_options',
      'attempts',
      'bookmarks',
      'bookmark_folders',
      'question_flags',
      'revision_items',
      'test_sessions',
      'imported_documents',
      'import_jobs',
      'import_drafts',
      'question_search',
      'question_media',
      'question_tables',
    };
    final rows = await database.rawQuery(
        "SELECT name FROM sqlite_master WHERE type IN ('table', 'virtual table')");
    final found = rows.map((row) => row['name'] as String).toSet();
    final missing = requiredTables.difference(found);
    if (missing.isNotEmpty) {
      throw StateError('Database schema is missing: ${missing.join(', ')}');
    }
    final foreignKeyErrors =
        await database.rawQuery('PRAGMA foreign_key_check');
    if (foreignKeyErrors.isNotEmpty) {
      developer.log(
          'SQLite foreign-key check returned ${foreignKeyErrors.length} row(s)',
          name: 'MedQBank.Database');
    }
  }

  /// Removes learning progress but preserves the owner's imported content.
  Future<void> resetProgress() async {
    await db.transaction((txn) async {
      for (final table in [
        'attempts',
        'bookmarks',
        'question_flags',
        'revision_items',
        'test_sessions'
      ]) {
        await txn.delete(table);
      }
    });
  }

  Future<void> _createSchema(Database db, int version) async {
    final batch = db.batch();
    batch.execute('''CREATE TABLE subjects (
      id TEXT PRIMARY KEY, name TEXT NOT NULL, sort_order INTEGER NOT NULL DEFAULT 0,
      color_value INTEGER, icon_key TEXT, created_at INTEGER NOT NULL
    )''');
    batch.execute('''CREATE TABLE modules (
      id TEXT PRIMARY KEY, subject_id TEXT NOT NULL REFERENCES subjects(id) ON DELETE CASCADE,
      name TEXT NOT NULL, sort_order INTEGER NOT NULL DEFAULT 0, created_at INTEGER NOT NULL
    )''');
    batch.execute('''CREATE TABLE topics (
      id TEXT PRIMARY KEY, module_id TEXT NOT NULL REFERENCES modules(id) ON DELETE CASCADE,
      name TEXT NOT NULL, sort_order INTEGER NOT NULL DEFAULT 0, estimated_minutes INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL
    )''');
    batch.execute('''CREATE TABLE questions (
      id TEXT PRIMARY KEY, topic_id TEXT NOT NULL REFERENCES topics(id) ON DELETE CASCADE,
      stem TEXT NOT NULL, explanation TEXT, reference_text TEXT, difficulty INTEGER NOT NULL DEFAULT 2,
      image_path TEXT, source_document_id TEXT, is_active INTEGER NOT NULL DEFAULT 1,
      created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL
    )''');
    batch.execute('''CREATE TABLE question_options (
      id TEXT PRIMARY KEY, question_id TEXT NOT NULL REFERENCES questions(id) ON DELETE CASCADE,
      option_key TEXT NOT NULL, option_text TEXT NOT NULL, image_path TEXT,
      is_correct INTEGER NOT NULL DEFAULT 0, sort_order INTEGER NOT NULL,
      UNIQUE(question_id, option_key)
    )''');
    batch.execute('''CREATE TABLE attempts (
      id TEXT PRIMARY KEY, question_id TEXT NOT NULL REFERENCES questions(id) ON DELETE CASCADE,
      selected_option_id TEXT REFERENCES question_options(id), mode TEXT NOT NULL,
      is_correct INTEGER, elapsed_seconds INTEGER NOT NULL DEFAULT 0, attempted_at INTEGER NOT NULL,
      test_session_id TEXT
    )''');
    batch.execute('''CREATE TABLE bookmarks (
      id TEXT PRIMARY KEY, question_id TEXT NOT NULL REFERENCES questions(id) ON DELETE CASCADE,
      folder_id TEXT REFERENCES bookmark_folders(id), note TEXT, created_at INTEGER NOT NULL,
      UNIQUE(question_id, folder_id)
    )''');
    batch.execute('''CREATE TABLE bookmark_folders (
      id TEXT PRIMARY KEY, name TEXT NOT NULL UNIQUE, color_value INTEGER, sort_order INTEGER NOT NULL DEFAULT 0
    )''');
    batch.execute('''CREATE TABLE question_flags (
      question_id TEXT PRIMARY KEY REFERENCES questions(id) ON DELETE CASCADE,
      note TEXT, flagged_at INTEGER NOT NULL
    )''');
    batch.execute('''CREATE TABLE revision_items (
      id TEXT PRIMARY KEY, question_id TEXT NOT NULL REFERENCES questions(id) ON DELETE CASCADE,
      source TEXT NOT NULL, due_at INTEGER NOT NULL, interval_days INTEGER NOT NULL DEFAULT 1,
      repetitions INTEGER NOT NULL DEFAULT 0, last_reviewed_at INTEGER,
      UNIQUE(question_id, source)
    )''');
    batch.execute('''CREATE TABLE test_sessions (
      id TEXT PRIMARY KEY, name TEXT, mode TEXT NOT NULL, started_at INTEGER NOT NULL,
      finished_at INTEGER, duration_seconds INTEGER, negative_marking REAL NOT NULL DEFAULT 0
    )''');
    batch.execute('''CREATE TABLE imported_documents (
      id TEXT PRIMARY KEY, file_name TEXT NOT NULL, file_path TEXT NOT NULL,
      status TEXT NOT NULL, imported_at INTEGER, created_at INTEGER NOT NULL
    )''');
    for (final sql in _indexes) {
      batch.execute(sql);
    }
    _addSearchSchema(batch);
    _addImporterSchema(batch);
    _addJsonImportSchema(batch);
    await batch.commit(noResult: true);
    await _seedSystemFolders(db);
  }

  static const _indexes = [
    'CREATE INDEX idx_modules_subject ON modules(subject_id, sort_order)',
    'CREATE INDEX idx_topics_module ON topics(module_id, sort_order)',
    'CREATE INDEX idx_questions_topic ON questions(topic_id)',
    'CREATE INDEX idx_options_question ON question_options(question_id, sort_order)',
    'CREATE INDEX idx_attempts_question_time ON attempts(question_id, attempted_at DESC)',
    'CREATE INDEX idx_attempts_time ON attempts(attempted_at DESC)',
    'CREATE INDEX idx_revision_due ON revision_items(due_at)',
    'CREATE INDEX idx_bookmarks_question ON bookmarks(question_id)',
    'CREATE INDEX idx_questions_source_document ON questions(source_document_id)',
  ];

  Future<void> _seedSystemFolders(Database db) async {
    final batch = db.batch();
    const folders = ['Important', 'Revision', 'Doubts', 'Favorites'];
    for (var i = 0; i < folders.length; i++) {
      batch.insert('bookmark_folders', {
        'id': 'system-${folders[i].toLowerCase()}',
        'name': folders[i],
        'sort_order': i,
      });
    }
    await batch.commit(noResult: true);
  }

  void _addSearchSchema(Batch batch) {
    // FTS4 is available on a wider range of Android SQLite versions than FTS5,
    // including older devices commonly used for offline study.
    batch.execute(
        'CREATE VIRTUAL TABLE question_search USING fts4(question_id UNINDEXED, stem, explanation, reference_text)');
    batch.execute(
        '''CREATE TRIGGER questions_search_insert AFTER INSERT ON questions BEGIN
      INSERT INTO question_search(question_id, stem, explanation, reference_text)
      VALUES (new.id, new.stem, COALESCE(new.explanation, ''), COALESCE(new.reference_text, ''));
    END''');
    batch.execute(
        '''CREATE TRIGGER questions_search_update AFTER UPDATE OF stem, explanation, reference_text ON questions BEGIN
      DELETE FROM question_search WHERE question_id = old.id;
      INSERT INTO question_search(question_id, stem, explanation, reference_text)
      VALUES (new.id, new.stem, COALESCE(new.explanation, ''), COALESCE(new.reference_text, ''));
    END''');
    batch.execute(
        '''CREATE TRIGGER questions_search_delete AFTER DELETE ON questions BEGIN
      DELETE FROM question_search WHERE question_id = old.id;
    END''');
  }

  void _addImporterSchema(Batch batch) {
    batch.execute('''CREATE TABLE import_jobs (
      id TEXT PRIMARY KEY, document_id TEXT NOT NULL REFERENCES imported_documents(id) ON DELETE CASCADE,
      status TEXT NOT NULL, include_theory INTEGER NOT NULL DEFAULT 0,
      used_ocr INTEGER NOT NULL DEFAULT 0, created_at INTEGER NOT NULL, completed_at INTEGER
    )''');
    batch.execute('''CREATE TABLE import_drafts (
      id TEXT PRIMARY KEY, job_id TEXT NOT NULL REFERENCES import_jobs(id) ON DELETE CASCADE,
      ordinal INTEGER NOT NULL, module_name TEXT, topic_name TEXT, stem TEXT NOT NULL,
      options_json TEXT NOT NULL, correct_key TEXT, explanation TEXT, reference_text TEXT,
      confidence REAL NOT NULL DEFAULT 0, include_in_import INTEGER NOT NULL DEFAULT 1
    )''');
    batch.execute(
        'CREATE INDEX idx_import_drafts_job ON import_drafts(job_id, ordinal)');
    batch.execute(
        'CREATE INDEX idx_import_jobs_document ON import_jobs(document_id)');
  }

  void _addJsonImportSchema(Batch batch) {
    batch.execute('''CREATE TABLE question_media (
      id TEXT PRIMARY KEY, question_id TEXT NOT NULL REFERENCES questions(id) ON DELETE CASCADE,
      role TEXT NOT NULL, local_path TEXT NOT NULL, source_path TEXT NOT NULL,
      sort_order INTEGER NOT NULL DEFAULT 0
    )''');
    batch.execute('''CREATE TABLE question_tables (
      id TEXT PRIMARY KEY, question_id TEXT NOT NULL REFERENCES questions(id) ON DELETE CASCADE,
      table_json TEXT NOT NULL, sort_order INTEGER NOT NULL DEFAULT 0
    )''');
    batch.execute(
        'CREATE INDEX idx_question_media_question ON question_media(question_id, sort_order)');
    batch.execute(
        'CREATE INDEX idx_question_tables_question ON question_tables(question_id, sort_order)');
  }

  Future<void> _migrate(Database db, int from, int to) async {
    // Add forward-only migrations here. Never modify a migration already shipped.
    if (from < 1) await _createSchema(db, to);
    if (from < 2) {
      final batch = db.batch();
      _addSearchSchema(batch);
      batch.execute(
          '''INSERT INTO question_search(question_id, stem, explanation, reference_text)
        SELECT id, stem, COALESCE(explanation, ''), COALESCE(reference_text, '') FROM questions''');
      await batch.commit(noResult: true);
    }
    if (from < 3) {
      final batch = db.batch();
      _addImporterSchema(batch);
      await batch.commit(noResult: true);
    }
    if (from < 4) {
      final batch = db.batch();
      batch.execute(
          'CREATE INDEX idx_questions_source_document ON questions(source_document_id)');
      batch.execute(
          'CREATE INDEX idx_import_jobs_document ON import_jobs(document_id)');
      await batch.commit(noResult: true);
    }
    if (from < 6) {
      await _migrateImportDraftOrdinals(db);
    }
    if (from < 7) {
      final batch = db.batch();
      _addJsonImportSchema(batch);
      await batch.commit(noResult: true);
    }
  }

  /// Question numbers commonly restart at 1 for every chapter. The original
  /// UNIQUE(job_id, ordinal) constraint therefore rejected valid multi-chapter
  /// PDFs during staging with SQLite constraint errors.
  Future<void> _migrateImportDraftOrdinals(Database db) async {
    await db.transaction((txn) async {
      await txn.execute('ALTER TABLE import_drafts RENAME TO import_drafts_v5');
      await txn.execute('''CREATE TABLE import_drafts (
        id TEXT PRIMARY KEY, job_id TEXT NOT NULL REFERENCES import_jobs(id) ON DELETE CASCADE,
        ordinal INTEGER NOT NULL, module_name TEXT, topic_name TEXT, stem TEXT NOT NULL,
        options_json TEXT NOT NULL, correct_key TEXT, explanation TEXT, reference_text TEXT,
        confidence REAL NOT NULL DEFAULT 0, include_in_import INTEGER NOT NULL DEFAULT 1
      )''');
      await txn.execute('''INSERT INTO import_drafts(
        id, job_id, ordinal, module_name, topic_name, stem, options_json,
        correct_key, explanation, reference_text, confidence, include_in_import
      ) SELECT id, job_id, ordinal, module_name, topic_name, stem, options_json,
        correct_key, explanation, reference_text, confidence, include_in_import
        FROM import_drafts_v5''');
      await txn.execute('DROP TABLE import_drafts_v5');
      await txn.execute(
          'CREATE INDEX idx_import_drafts_job ON import_drafts(job_id, ordinal)');
    });
  }
}
