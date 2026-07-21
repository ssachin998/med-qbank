import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../domain/bookmark_models.dart';

final bookmarkFoldersProvider =
    FutureProvider.autoDispose<List<BookmarkFolder>>(
  (ref) => ref.watch(bookmarkRepositoryProvider).folders(),
);
final bookmarkQuestionsProvider =
    FutureProvider.autoDispose.family<List<BookmarkQuestion>, String?>(
  (ref, folderId) =>
      ref.watch(bookmarkRepositoryProvider).questions(folderId: folderId),
);

class BookmarksScreen extends ConsumerStatefulWidget {
  const BookmarksScreen({super.key});
  @override
  ConsumerState<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends ConsumerState<BookmarksScreen> {
  String? _selectedFolder;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final folders = ref.watch(bookmarkFoldersProvider);
    final questions = ref.watch(bookmarkQuestionsProvider(_selectedFolder));
    return Scaffold(
      appBar: AppBar(title: const Text('Bookmarks')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          TextField(
            onChanged: (value) => setState(() => _query = value),
            decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search_rounded),
                hintText: 'Search bookmarked questions'),
          ),
          const SizedBox(height: 18),
          folders.when(
            loading: () => const SizedBox(
                height: 42, child: Center(child: CircularProgressIndicator())),
            error: (_, __) => const SizedBox.shrink(),
            data: (items) => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                ChoiceChip(
                    label: const Text('All'),
                    selected: _selectedFolder == null,
                    onSelected: (_) => setState(() => _selectedFolder = null)),
                const SizedBox(width: 8),
                ...items.map((folder) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                          label: Text('${folder.name} (${folder.count})'),
                          selected: _selectedFolder == folder.id,
                          onSelected: (_) =>
                              setState(() => _selectedFolder = folder.id)),
                    )),
              ]),
            ),
          ),
          const SizedBox(height: 20),
          Text('Saved questions',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          questions.when(
            loading: () => const Padding(
                padding: EdgeInsets.all(30),
                child: Center(child: CircularProgressIndicator())),
            error: (_, __) => const Text('Bookmarks could not be loaded.'),
            data: (items) {
              final filtered = items
                  .where((item) =>
                      item.stem.toLowerCase().contains(_query.toLowerCase()))
                  .toList();
              if (filtered.isEmpty) return const _EmptyBookmarks();
              return Column(children: [
                for (final item in filtered)
                  Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: const Icon(Icons.bookmark_rounded),
                      title: Text(item.stem,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('${item.topicName} · ${item.folderName}'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                    ),
                  ),
              ]);
            },
          ),
        ],
      ),
    );
  }
}

class _EmptyBookmarks extends StatelessWidget {
  const _EmptyBookmarks();
  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.only(top: 45),
        child: Center(
            child: Text(
                'No bookmarks match this view. Save questions while you study to find them here.')),
      );
}
