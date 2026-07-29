import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../../features/questions/data/question_repository.dart';
import '../../features/bookmarks/data/bookmark_repository.dart';
import '../../features/revision/data/revision_repository.dart';
import '../../features/analytics/data/analytics_repository.dart';
import '../../features/search/data/search_repository.dart';
import '../../features/backup/data/progress_backup_service.dart';
import '../../features/backup/data/progress_restore_service.dart';
import '../../features/importer/data/import_repository.dart';
import '../../features/importer/data/import_service.dart';
import '../../features/subjects/data/catalog_repository.dart';
import '../../features/json_import/data/json_zip_import_repository.dart';
import '../../features/json_import/data/json_zip_reader.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) => AppDatabase());

/// Initializes critical local storage before database-backed screens are shown.
/// A bootstrap error is rendered in-app instead of leaving the Android launch
/// surface visible indefinitely.
final appStartupProvider = FutureProvider<void>(
  (ref) => ref.watch(appDatabaseProvider).initialize(),
);
final questionRepositoryProvider = Provider<QuestionRepository>(
  (ref) => QuestionRepository(ref.watch(appDatabaseProvider)),
);
final bookmarkRepositoryProvider = Provider<BookmarkRepository>(
  (ref) => BookmarkRepository(ref.watch(appDatabaseProvider)),
);
final revisionRepositoryProvider = Provider<RevisionRepository>(
  (ref) => RevisionRepository(ref.watch(appDatabaseProvider)),
);
final analyticsRepositoryProvider = Provider<AnalyticsRepository>(
  (ref) => AnalyticsRepository(ref.watch(appDatabaseProvider)),
);
final searchRepositoryProvider = Provider<SearchRepository>(
  (ref) => SearchRepository(ref.watch(appDatabaseProvider)),
);
final progressBackupServiceProvider = Provider<ProgressBackupService>(
  (ref) => ProgressBackupService(ref.watch(appDatabaseProvider)),
);
final progressRestoreServiceProvider = Provider<ProgressRestoreService>(
  (ref) => ProgressRestoreService(ref.watch(appDatabaseProvider)),
);
final importServiceProvider = Provider<ImportService>((ref) => ImportService());
final importRepositoryProvider = Provider<ImportRepository>(
  (ref) => ImportRepository(ref.watch(appDatabaseProvider)),
);
final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => CatalogRepository(ref.watch(appDatabaseProvider)),
);
final jsonZipReaderProvider = Provider<JsonZipReader>((ref) => JsonZipReader());
final jsonZipImportRepositoryProvider = Provider<JsonZipImportRepository>(
  (ref) => JsonZipImportRepository(ref.watch(appDatabaseProvider)),
);

final settingsProvider =
    StateProvider<AppSettings>((ref) => const AppSettings());

class AppSettings {
  const AppSettings({this.themeMode = ThemeMode.system});
  final ThemeMode themeMode;

  AppSettings copyWith({ThemeMode? themeMode}) =>
      AppSettings(themeMode: themeMode ?? this.themeMode);
}
