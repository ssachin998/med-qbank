import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../domain/bookmark_models.dart';

class BookmarkRepository {
  BookmarkRepository(this._database);
  final AppDatabase _database;
  static const _uuid = Uuid();
  static const favoritesFolderId = 'system-favorites';

  Future<List<BookmarkFolder>> folders() async {
    final rows = await _database.db.rawQuery('''
      SELECT f.id, f.name, f.color_value, COUNT(b.id) AS bookmark_count
      FROM bookmark_folders f LEFT JOIN bookmarks b ON b.folder_id = f.id
      GROUP BY f.id ORDER BY f.sort_order, f.name COLLATE NOCASE
    ''');
    return rows
        .map((row) => BookmarkFolder(
              id: row['id']! as String,
              name: row['name']! as String,
              colorValue: row['color_value'] as int?,
              count: row['bookmark_count']! as int,
            ))
        .toList(growable: false);
  }

  Future<bool> isBookmarked(String questionId,
      {String folderId = favoritesFolderId}) async {
    final result = Sqflite.firstIntValue(await _database.db.rawQuery(
      'SELECT COUNT(*) FROM bookmarks WHERE question_id = ? AND folder_id = ?',
      [questionId, folderId],
    ));
    return (result ?? 0) > 0;
  }

  Future<void> toggleFavorite(String questionId) async {
    final exists = await isBookmarked(questionId);
    if (exists) {
      await _database.db.delete('bookmarks',
          where: 'question_id = ? AND folder_id = ?',
          whereArgs: [questionId, favoritesFolderId]);
    } else {
      await _database.db.insert('bookmarks', {
        'id': _uuid.v4(),
        'question_id': questionId,
        'folder_id': favoritesFolderId,
        'created_at': DateTime.now().millisecondsSinceEpoch
      });
    }
  }

  Future<void> toggleFlag(String questionId) async {
    final existing = await _database.db.query('question_flags',
        where: 'question_id = ?', whereArgs: [questionId], limit: 1);
    if (existing.isEmpty) {
      await _database.db.insert('question_flags', {
        'question_id': questionId,
        'flagged_at': DateTime.now().millisecondsSinceEpoch
      });
    } else {
      await _database.db.delete('question_flags',
          where: 'question_id = ?', whereArgs: [questionId]);
    }
  }

  Future<List<BookmarkQuestion>> questions(
      {String? folderId, String query = ''}) async {
    final values = <Object?>[];
    final filters = <String>[];
    if (folderId != null) {
      filters.add('b.folder_id = ?');
      values.add(folderId);
    }
    if (query.trim().isNotEmpty) {
      filters.add('q.stem LIKE ?');
      values.add('%${query.trim()}%');
    }
    final rows = await _database.db.rawQuery('''
      SELECT b.id AS bookmark_id, q.id AS question_id, q.stem, t.name AS topic_name,
        f.name AS folder_name, b.created_at
      FROM bookmarks b
      JOIN questions q ON q.id = b.question_id
      LEFT JOIN topics t ON t.id = q.topic_id
      LEFT JOIN bookmark_folders f ON f.id = b.folder_id
      ${filters.isEmpty ? '' : 'WHERE ${filters.join(' AND ')}'}
      ORDER BY b.created_at DESC
    ''', values);
    return rows
        .map((row) => BookmarkQuestion(
              bookmarkId: row['bookmark_id']! as String,
              questionId: row['question_id']! as String,
              stem: row['stem']! as String,
              topicName: (row['topic_name'] as String?) ?? 'Uncategorized',
              folderName: (row['folder_name'] as String?) ?? 'Unfiled',
              createdAt: DateTime.fromMillisecondsSinceEpoch(
                  row['created_at']! as int),
            ))
        .toList(growable: false);
  }
}
