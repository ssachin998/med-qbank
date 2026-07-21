# Performance plan

## Data access

- SQLite foreign keys are enabled.
- Subject/module/topic, attempts, revisions, bookmarks, importer staging, and source-document columns are indexed.
- Question/explanation search uses FTS5 with database triggers that update it whenever a question changes.
- The question repository now bulk-loads all option rows for a session. It avoids one option query per question and chunks `IN` lookups below SQLite's bind-variable limit.

## 50,000+ question target

- Do not materialize all questions in a screen. Use topic-level queries and future paginated search results.
- Keep question images as file paths rather than database blobs.
- Run imports in controlled batches and always use transactions.
- Profile on a physical mid-range Android device using Flutter DevTools: first session load, search latency, import throughput, and memory usage.
- Suggested acceptance targets: topic session launch under 250 ms after warm-up; FTS result display under 300 ms for typical keyword searches; no UI isolate blocking during PDF extraction/OCR.

## Release validation

```bash
flutter pub get
flutter analyze
flutter test
flutter build appbundle --release
```

The current workspace lacks Flutter/Dart, so these commands must run on a local development machine or CI runner.
