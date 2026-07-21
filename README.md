# MedQBank — Offline Medical QBank

A Flutter Android-first personal medical QBank. The app stores only user-imported content; this repository contains **no commercial/copyrighted question bank content**. The figures and labels in the Phase 1 UI are non-question demo metadata used to demonstrate layout.

## Phase 1 delivered

- Flutter app shell with Material 3 light/dark themes
- Bottom navigation: Home, Subjects, Revision, Analytics, Profile
- Subject → module → topic navigation and responsive study dashboard
- SQLite database bootstrap with normalized offline schema, foreign keys, indexes, migrations, and default bookmark folders
- Clean feature/core/shared folder foundation plus Riverpod and GoRouter integration
- Topic action affordances connected to the Question Engine in Phase 2

## Phase 2 delivered

- SQLite-backed question repository that loads only user-imported, active questions
- Practice engine with answer selection, immediate feedback, correct answer, explanation/reference reveal, attempts, timer, and swipe navigation
- Test engine with timer, question palette, deferred answers/explanations, review navigation, optional negative-marking configuration support, and persisted test sessions
- Dedicated results summary: score, accuracy, correct/incorrect/skipped, average time, session summary, and next-study actions
- Empty-state protection: no bundled question content; topics without owner-imported questions clearly guide the user to the future Admin importer

## Phase 3 delivered

- Behaviour-driven revision repository that builds queues from wrong answers, flags, and bookmarks, with 1/3/7/30-day review intervals
- Bookmark folders, favorite toggling from the question screen, bookmark search, and a saved-question browser
- Flagging from the question screen and inclusion of flags in the revision queue
- Local FTS5 index and fast search for question stems, explanations, references, topics, modules, and subjects
- Search filters for correctness state, bookmark/flag state, recent activity, and difficulty
- Database-driven analytics: overall accuracy, study time, subject accuracy, 28-day heatmap, strong/weak subject insight
- Progress-only JSON export foundation. Export excludes imported PDF/question content and is retained in the app documents directory.

## Phase 4 delivered

- Admin-only local PDF import flow reachable from **Profile → Import PDF content**
- File picker restricted to PDF, selectable-text extraction via `syncfusion_flutter_pdf`, and conservative local question-pattern parsing
- Detection for numbered questions, A–E options, answer keys, explanations, references, module/topic labels, and all-caps topic headings
- Theory-page exclusion by default, with an explicit **Include theory pages** review option
- Persistent staging tables (`import_jobs`, `import_drafts`) so parsed content is reviewed before becoming study content
- Editable preview for module, topic, question, answer key, explanation, inclusion state, and import validity
- Transactional import into Subject → Module → Topic → Question → Option tables; FTS/search triggers index newly saved questions automatically
- Scanned-PDF OCR abstraction through the `com.medqbank/importer` Android method channel. Its host adapter must render PDF pages and invoke an on-device OCR provider; this keeps OCR offline and avoids uploading PDF content.

### Android OCR host contract

For scanned PDFs, implement `ocrPdf` on the Android method channel `com.medqbank/importer`. It receives `{ "path": "/local/file.pdf" }` and must return a single string of page text. The Dart importer automatically falls back to this adapter when a PDF has no usable text layer. The app deliberately refuses to send user PDFs to a cloud OCR/AI service.

## Phase 5 delivered

- Bulk question/session loading removes N+1 option queries; option records are fetched in indexed chunks below SQLite bind limits.
- Database version 4 adds source-document and importer-job indexes for large imports.
- Tablet adaptive navigation now switches from bottom navigation to a labelled navigation rail at 720px+ widths.
- Progress restore validates the private backup format, restores only progress records whose questions still exist locally, and reports restored/skipped records.
- Reset Progress clears attempts, tests, bookmarks, flags, and revision schedules without deleting imported content.
- Added parser unit tests and a `docs/performance.md` release/performance checklist.
- Added `tool/bootstrap_android.sh` to generate Android platform boilerplate on a Flutter-enabled development machine.

## Quality gates before release

Run these on a machine with Flutter installed:

```bash
flutter pub get
flutter analyze
flutter test
flutter build appbundle --release
```

See `docs/performance.md` for 50,000+ question profiling and release acceptance targets.


## Setup

1. Install a current stable Flutter SDK (Dart `>=3.3`).
2. From this directory run:
   ```bash
   flutter pub get
   flutter run
   ```
3. For Android, ensure an emulator or physical device is available.

## Architecture direction

- `core/database`: SQLite schema, migrations, and connection lifecycle
- `core/di`: app-level dependencies and state
- `features/*`: isolated presentation and future domain/data layers
- `shared`: reusable UI and non-persistent presentation models

Database data resides in the application documents directory and remains offline. Repository, importer, OCR, and AI extraction are deliberately deferred to their specified later phases.

## Roadmap

- **Phase 2:** question entities/repositories, practice and test engine, palettes, answer/explanation flow, result summary
- **Phase 3:** attempts-driven analytics, bookmarks, search/filtering, revision scheduler, backups
- **Phase 4:** gated admin PDF importer, selectable-PDF extraction, OCR pipeline, review/correction UI, image/table support
- **Phase 5:** performance profiling at 50k+ questions, indexes/search tuning, tests, accessibility, polish
