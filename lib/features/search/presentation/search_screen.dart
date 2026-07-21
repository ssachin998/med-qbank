import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/di/providers.dart';
import '../domain/search_result.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});
  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  SearchFilter _filter = SearchFilter.all;
  AsyncValue<List<QuestionSearchResult>> _results = const AsyncData([]);
  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _search() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () async {
      final query = _controller.text.trim();
      if (query.isEmpty) {
        if (mounted) setState(() => _results = const AsyncData([]));
        return;
      }
      setState(() => _results = const AsyncLoading());
      try {
        final results = await ref
            .read(searchRepositoryProvider)
            .search(query, filter: _filter);
        if (mounted) setState(() => _results = AsyncData(results));
      } catch (error, stack) {
        if (mounted) setState(() => _results = AsyncError(error, stack));
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Search')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        TextField(
            controller: _controller,
            onChanged: (_) => _search(),
            decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search questions and explanations')),
        const SizedBox(height: 12),
        SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final filter in SearchFilter.values)
                Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                        label: Text(filter.name),
                        selected: _filter == filter,
                        onSelected: (_) {
                          setState(() => _filter = filter);
                          _search();
                        }))
            ])),
        const SizedBox(height: 16),
        _results.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => const Text('Search could not be completed.'),
            data: (items) {
              if (_controller.text.trim().isEmpty) {
                return const Text(
                    'Search questions, explanations, topics, modules, and subjects.');
              }
              if (items.isEmpty) {
                return const Text('No matching imported questions found.');
              }
              return Column(children: [
                for (final item in items)
                  Card(
                      child: ListTile(
                          title: Text(item.stem,
                              maxLines: 2, overflow: TextOverflow.ellipsis),
                          subtitle: Text([
                            item.subjectName,
                            item.moduleName,
                            item.topicName
                          ].where((part) => part.isNotEmpty).join(' · '))))
              ]);
            })
      ]));
}
