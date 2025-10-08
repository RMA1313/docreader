import '../models/document.dart';
import '../models/filter_model.dart';
import '../models/search_result.dart';
import 'add_document.dart';

/// Searches documents using repository FTS capabilities.
class SearchDocuments {
  final DocumentRepository repository;
  const SearchDocuments(this.repository);

  /// Executes search across all or specific document ids, then applies filters and ranking.
  Future<List<SearchResult>> call(
    String query, {
    List<int>? withinIds,
    FilterModel? filters,
  }) async {
    final docs = await repository.search(query, withinIds: withinIds);
    final filtered = _applyFilters(docs, filters);
    final ranked = _rankResults(query, filtered);
    ranked.sort((a, b) => b.relevanceScore.compareTo(a.relevanceScore));
    return ranked;
  }

  List<Document> _applyFilters(List<Document> input, FilterModel? f) {
    if (f == null) return input;
    return input.where((d) {
      final created = DateTime.fromMillisecondsSinceEpoch(d.createdAtMs);
      final inDateFrom = f.dateFrom == null ||
          created.isAfter(f.dateFrom!) ||
          created.isAtSameMomentAs(f.dateFrom!);
      final inDateTo = f.dateTo == null ||
          created.isBefore(f.dateTo!) ||
          created.isAtSameMomentAs(f.dateTo!);
      final typeOk = f.type == null ||
          (d.type ?? '').toLowerCase() == f.type!.toLowerCase();
      final tagsOk = f.tags.isEmpty ||
          f.tags.every((t) =>
              d.tags.map((x) => x.toLowerCase()).contains(t.toLowerCase()));
      return inDateFrom && inDateTo && typeOk && tagsOk;
    }).toList();
  }

  List<SearchResult> _rankResults(String query, List<Document> docs) {
    final q = query.toLowerCase();
    final results = <SearchResult>[];
    for (final d in docs) {
      final titleHits = _countOccurrences(d.title.toLowerCase(), q);
      final bodyHits = _countOccurrences(d.content.toLowerCase(), q);
      final tagOverlap = d.tags
          .where(
              (t) => q.contains(t.toLowerCase()) || t.toLowerCase().contains(q))
          .length;
      final score = titleHits * 3 + bodyHits + tagOverlap.toDouble();
      results.add(SearchResult(
        relevanceScore: score,
        id: d.id,
        title: d.title,
        content: d.content,
        htmlContent: d.htmlContent,
        folder: d.folder,
        tags: d.tags,
        createdAtMs: d.createdAtMs,
        updatedAtMs: d.updatedAtMs,
        type: d.type,
      ));
    }
    return results;
  }

  int _countOccurrences(String haystack, String needle) {
    if (needle.isEmpty) return 0;
    int count = 0;
    int index = 0;
    while (true) {
      index = haystack.indexOf(needle, index);
      if (index == -1) break;
      count++;
      index += needle.length;
    }
    return count;
  }
}
