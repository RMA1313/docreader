import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nama/presentation/providers/occurrences_provider.dart';
import '../../domain/models/document.dart';
import '../../domain/models/occurrence.dart';
import 'document_provider.dart';

final searchQueryProvider = StateProvider<String>((ref) => '');

final searchResultsProvider =
    StateNotifierProvider<SearchNotifier, AsyncValue<List<Document>>>((ref) {
  return SearchNotifier(ref);
});

final searchWithHighlightsProvider = StateNotifierProvider<
    SearchWithHighlightsNotifier, AsyncValue<Map<String, dynamic>>>((ref) {
  return SearchWithHighlightsNotifier(ref);
});

final searchResultCountProvider = StateProvider<int>((ref) => 0);

final wordRepetitionCountsProvider =
    StateNotifierProvider<WordRepetitionNotifier, AsyncValue<Map<String, int>>>(
        (ref) {
  return WordRepetitionNotifier(ref);
});

final occurrencesProvider =
    StateNotifierProvider<OccurrencesNotifier, AsyncValue<List<Occurrence>>>(
        (ref) {
  return OccurrencesNotifier(ref);
});

final occurrencesPaginationProvider = StateNotifierProvider<
    OccurrencesPaginationNotifier, AsyncValue<Map<String, dynamic>>>((ref) {
  return OccurrencesPaginationNotifier(ref);
});

class SearchNotifier extends StateNotifier<AsyncValue<List<Document>>> {
  final Ref ref;
  SearchNotifier(this.ref) : super(const AsyncValue.data([]));

  Timer? _debounce;

  void updateQuery(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () async {
      state = const AsyncValue.loading();
      try {
        final repo = ref.read(documentRepositoryProvider);
        final results = await repo.search(query);
        state = AsyncValue.data(results);
        // Update result count
        ref.read(searchResultCountProvider.notifier).state = results.length;
      } catch (e, st) {
        state = AsyncValue.error(e, st);
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}

class SearchWithHighlightsNotifier
    extends StateNotifier<AsyncValue<Map<String, dynamic>>> {
  final Ref ref;
  SearchWithHighlightsNotifier(this.ref)
      : super(const AsyncValue.data({'documents': [], 'highlights': {}}));

  Timer? _debounce;

  void updateQuery(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () async {
      state = const AsyncValue.loading();
      try {
        final repo = ref.read(documentRepositoryProvider);
        final results = await repo.searchWithHighlights(query);
        state = AsyncValue.data(results);
        // Update result count
        final documents = results['documents'] as List<Document>;
        ref.read(searchResultCountProvider.notifier).state = documents.length;
      } catch (e, st) {
        state = AsyncValue.error(e, st);
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}

class WordRepetitionNotifier
    extends StateNotifier<AsyncValue<Map<String, int>>> {
  final Ref ref;
  WordRepetitionNotifier(this.ref) : super(const AsyncValue.data({}));

  Timer? _debounce;

  void updateQuery(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () async {
      state = const AsyncValue.loading();
      try {
        final repo = ref.read(documentRepositoryProvider);
        final counts = await repo.getWordRepetitionCounts(query);
        state = AsyncValue.data(counts);
      } catch (e, st) {
        state = AsyncValue.error(e, st);
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
