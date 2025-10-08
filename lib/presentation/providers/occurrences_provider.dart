import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/occurrence.dart';
import 'document_provider.dart';

final occurrencesProvider =
    StateNotifierProvider<OccurrencesNotifier, AsyncValue<List<Occurrence>>>(
        (ref) {
  return OccurrencesNotifier(ref);
});

final occurrencesPaginationProvider = StateNotifierProvider<
    OccurrencesPaginationNotifier, AsyncValue<Map<String, dynamic>>>((ref) {
  return OccurrencesPaginationNotifier(ref);
});

class OccurrencesNotifier extends StateNotifier<AsyncValue<List<Occurrence>>> {
  final Ref ref;
  OccurrencesNotifier(this.ref) : super(const AsyncValue.data([]));

  Timer? _debounce;

  void updateQuery(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      state = const AsyncValue.loading();
      try {
        final repo = ref.read(documentRepositoryProvider);
        final occurrences = await repo.findOccurrences(query, limit: 100);
        state = AsyncValue.data(occurrences);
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

class OccurrencesPaginationNotifier
    extends StateNotifier<AsyncValue<Map<String, dynamic>>> {
  final Ref ref;
  OccurrencesPaginationNotifier(this.ref)
      : super(const AsyncValue.data({'occurrences': [], 'pagination': {}}));

  Timer? _debounce;
  int _currentPage = 1;
  final int _pageSize = 20;

  void updateQuery(String query, {int? page}) {
    _currentPage = page ?? 1;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      state = const AsyncValue.loading();
      try {
        final repo = ref.read(documentRepositoryProvider);
        final result = await repo.findOccurrencesWithPagination(
          query,
          page: _currentPage,
          pageSize: _pageSize,
        );
        state = AsyncValue.data(result);
      } catch (e, st) {
        state = AsyncValue.error(e, st);
      }
    });
  }

  void loadNextPage(String query) {
    _currentPage++;
    updateQuery(query, page: _currentPage);
  }

  void loadPreviousPage(String query) {
    if (_currentPage > 1) {
      _currentPage--;
      updateQuery(query, page: _currentPage);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
