import 'package:hive/hive.dart';
import 'package:logger/logger.dart';
import '../domain/models/document.dart';
import '../domain/models/occurrence.dart';
import '../utils/text_normalizer.dart';

abstract class DocumentRepository {
  Future<int> add(Document document);
  Future<void> update(Document document);
  Future<void> delete(int id);
  Future<Document?> getById(int id);
  Future<List<Document>> getAll();
  Future<List<Document>> search(String query, {List<int>? withinIds});
  Future<Map<String, dynamic>> searchWithHighlights(String query,
      {List<int>? withinIds});
  Future<Map<String, int>> getWordRepetitionCounts(String query,
      {List<int>? withinIds});
  Future<List<Occurrence>> findOccurrences(String query,
      {int limit = 100, int offset = 0});
  Future<Map<String, dynamic>> findOccurrencesWithPagination(String query,
      {int page = 1, int pageSize = 20});

  // Advanced search methods
  Future<List<Occurrence>> advancedSearch(
    String query, {
    int limit = 20,
    int offset = 0,
    double fuzzyThreshold = 0.8,
    bool exactMatchesOnly = true,
  });
  Future<List<Occurrence>> searchWithRegex(
    String pattern, {
    int limit = 20,
    int offset = 0,
    bool caseSensitive = false,
  });
  Future<List<Occurrence>> multiWordSearch(
    String query, {
    bool useAndLogic = true,
    int limit = 20,
    int offset = 0,
  });
  Future<List<String>> getSearchSuggestions(String partialQuery,
      {int limit = 10});
}

class HiveDocumentRepository implements DocumentRepository {
  static const String boxName = 'documents';
  static const String indexBoxName = 'search_index';
  final _logger = Logger();

  // In-memory search index for better performance
  Map<String, List<int>>? _searchIndex;
  bool _indexNeedsUpdate = true;

  Future<Box<Document>> get _box async => Hive.openBox<Document>(boxName);
  Future<Box<Map<String, List<int>>>> get _indexBox async =>
      Hive.openBox<Map<String, List<int>>>(indexBoxName);

  @override
  Future<int> add(Document document) async {
    final box = await _box;
    final maxId =
        box.values.fold<int>(0, (m, d) => (d.id ?? 0) > m ? (d.id ?? 0) : m);
    final id = maxId + 1;
    final now = DateTime.now().millisecondsSinceEpoch;
    final normalized = TextNormalizer.normalizeForSearch(document.content);
    final doc = document.copyWith(
      id: id,
      content: normalized,
      createdAtMs: document.createdAtMs == 0 ? now : document.createdAtMs,
      updatedAtMs: now,
    );
    await box.put(id, doc);
    _indexNeedsUpdate = true; // Mark index for update
    return id;
  }

  @override
  Future<void> update(Document document) async {
    final box = await _box;
    if (document.id == null) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final normalized = TextNormalizer.normalizeForSearch(document.content);
    await box.put(
        document.id, document.copyWith(content: normalized, updatedAtMs: now));
    _indexNeedsUpdate = true; // Mark index for update
  }

  @override
  Future<void> delete(int id) async {
    final box = await _box;
    await box.delete(id);
    _indexNeedsUpdate = true; // Mark index for update
  }

  @override
  Future<Document?> getById(int id) async {
    final box = await _box;
    return box.get(id);
  }

  @override
  Future<List<Document>> getAll() async {
    final box = await _box;
    final list = box.values.toList();
    list.sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
    return list;
  }

  @override
  Future<List<Document>> search(String query, {List<int>? withinIds}) async {
    final q = TextNormalizer.normalizeForSearch(query);
    final box = await _box;
    Iterable<Document> list = box.values;
    if (withinIds != null && withinIds.isNotEmpty) {
      list = list.where((d) => d.id != null && withinIds.contains(d.id));
    }
    if (q.isEmpty) {
      final all = list.toList()
        ..sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
      return all;
    }
    final lowerQ = q.toLowerCase();
    final results = list.where((d) {
      final hay = ('${d.title} ${d.content}').toLowerCase();
      return hay.contains(lowerQ);
    }).toList()
      ..sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
    return results;
  }

  @override
  Future<Map<String, dynamic>> searchWithHighlights(String query,
      {List<int>? withinIds}) async {
    final q = TextNormalizer.normalizeForSearch(query);
    final box = await _box;
    Iterable<Document> list = box.values;
    if (withinIds != null && withinIds.isNotEmpty) {
      list = list.where((d) => d.id != null && withinIds.contains(d.id));
    }

    if (q.isEmpty) {
      final all = list.toList()
        ..sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
      return {'documents': all, 'highlights': <int, List<Map<String, int>>>{}};
    }

    final lowerQ = q.toLowerCase();
    final results = <Document>[];
    final highlights = <int, List<Map<String, int>>>{};

    for (final doc in list) {
      final hay = ('${doc.title} ${doc.content}').toLowerCase();
      if (hay.contains(lowerQ)) {
        results.add(doc);

        // Find highlight positions (limit to first 3 matches)
        final docHighlights = <Map<String, int>>[];
        int startIndex = 0;
        int matchCount = 0;

        while (matchCount < 3) {
          final index = hay.indexOf(lowerQ, startIndex);
          if (index == -1) break;

          docHighlights.add({
            'start': index,
            'end': index + lowerQ.length,
          });

          startIndex = index + 1;
          matchCount++;
        }

        if (doc.id != null) {
          highlights[doc.id!] = docHighlights;
        }
      }
    }

    results.sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
    return {'documents': results, 'highlights': highlights};
  }

  @override
  Future<Map<String, int>> getWordRepetitionCounts(String query,
      {List<int>? withinIds}) async {
    _logger.d('Getting word repetition counts for query: "$query"');

    final q = TextNormalizer.normalizeForSearch(query);
    final box = await _box;
    Iterable<Document> list = box.values;
    if (withinIds != null && withinIds.isNotEmpty) {
      list = list.where((d) => d.id != null && withinIds.contains(d.id));
    }

    if (q.isEmpty) {
      _logger.d('Empty query, returning empty counts');
      return {};
    }

    final lowerQ = q.toLowerCase();
    final counts = <String, int>{};

    for (final doc in list) {
      final content = '${doc.title} ${doc.content}'.toLowerCase();
      final matches = content.split(lowerQ).length - 1;
      if (matches > 0 && doc.id != null) {
        counts[doc.id.toString()] = matches;
        _logger.d('Document ${doc.id}: found $matches matches for "$query"');
      }
    }

    _logger.i('Word repetition counts: $counts');
    return counts;
  }

  @override
  Future<List<Occurrence>> findOccurrences(String query,
      {int limit = 100, int offset = 0}) async {
    _logger.i(
        'Finding occurrences for query: "$query" (limit: $limit, offset: $offset)');

    if (query.trim().isEmpty) {
      _logger.d('Empty query, returning empty results');
      return [];
    }

    final startTime = DateTime.now();
    final box = await _box;
    final allDocuments = box.values.toList();

    final occurrences = <Occurrence>[];
    final normalizedQuery = TextNormalizer.normalizeForFuzzySearch(query);
    final searchVariations = _generateSearchVariations(normalizedQuery);

    _logger.d('Search variations: $searchVariations');

    for (final doc in allDocuments) {
      if (doc.id == null) continue;

      final content = '${doc.title} ${doc.content}';
      final normalizedContent = TextNormalizer.normalizeForFuzzySearch(content);

      // Find all matches for each variation
      for (final variation in searchVariations) {
        final matches = _findAllMatches(normalizedContent, variation);

        for (final match in matches) {
          final relevanceScore = _calculateRelevanceScore(
            variation,
            normalizedContent.substring(match.start, match.end),
            match.start,
            content.length,
          );

          final occurrence = Occurrence.fromMatch(
            documentId: doc.id!,
            documentTitle: doc.title,
            fullContent: content,
            query: variation,
            matchStart: match.start,
            matchEnd: match.end,
            totalMatchesInDocument: matches.length,
            relevanceScore: relevanceScore,
          );

          occurrences.add(occurrence);
        }
      }
    }

    // Remove duplicates and sort by relevance
    final uniqueOccurrences = _removeDuplicateOccurrences(occurrences);
    uniqueOccurrences
        .sort((a, b) => b.relevanceScore.compareTo(a.relevanceScore));

    final endTime = DateTime.now();
    final duration = endTime.difference(startTime);

    _logger.i(
        'Found ${uniqueOccurrences.length} occurrences in ${duration.inMilliseconds}ms');

    // Apply pagination
    final startIndex = offset;
    final endIndex = (startIndex + limit).clamp(0, uniqueOccurrences.length);

    return uniqueOccurrences.sublist(
      startIndex.clamp(0, uniqueOccurrences.length),
      endIndex,
    );
  }

  @override
  Future<Map<String, dynamic>> findOccurrencesWithPagination(String query,
      {int page = 1, int pageSize = 20}) async {
    _logger.i(
        'Finding occurrences with pagination: query="$query", page=$page, pageSize=$pageSize');

    final offset = (page - 1) * pageSize;
    final occurrences =
        await findOccurrences(query, limit: pageSize, offset: offset);

    // Get total count for pagination info
    final totalCount = await _getTotalOccurrenceCount(query);
    final totalPages = (totalCount / pageSize).ceil();

    return {
      'occurrences': occurrences,
      'pagination': {
        'currentPage': page,
        'totalPages': totalPages,
        'totalCount': totalCount,
        'pageSize': pageSize,
        'hasNextPage': page < totalPages,
        'hasPreviousPage': page > 1,
      }
    };
  }

  /// Generate search variations for fuzzy matching
  List<String> _generateSearchVariations(String query) {
    final variations = <String>{query};

    // Add original query
    variations.add(query);

    // Add word-by-word variations
    final words = query.split(' ').where((w) => w.isNotEmpty).toList();
    if (words.length > 1) {
      // Add each word individually
      for (final word in words) {
        variations.add(word);
      }

      // Add partial phrases
      for (int i = 0; i < words.length - 1; i++) {
        final phrase = words.sublist(i, i + 2).join(' ');
        variations.add(phrase);
      }
    }

    // Add fuzzy variations
    for (final word in words) {
      if (word.length > 2) {
        // Add without last character
        variations.add(word.substring(0, word.length - 1));

        // Add common Persian character substitutions
        final substituted =
            word.replaceAll('ی', 'ي').replaceAll('ک', 'ك').replaceAll('ه', 'ة');
        if (substituted != word) {
          variations.add(substituted);
        }
      }
    }

    return variations.toList();
  }

  /// Find all matches of a pattern in text
  List<_MatchResult> _findAllMatches(String text, String pattern) {
    final matches = <_MatchResult>[];
    final regex = RegExp(RegExp.escape(pattern), caseSensitive: false);

    final allMatches = regex.allMatches(text);
    for (final match in allMatches) {
      matches.add(_MatchResult(match.start, match.end));
    }

    return matches;
  }

  /// Calculate relevance score for ranking
  double _calculateRelevanceScore(
      String query, String match, int position, int totalLength) {
    double score = 1.0;

    // Exact match bonus
    if (query.toLowerCase() == match.toLowerCase()) {
      score += 2.0;
    }

    // Position bonus (earlier matches are more relevant)
    final positionRatio = position / totalLength;
    score += (1.0 - positionRatio) * 0.5;

    // Length bonus (longer matches are more relevant)
    final lengthRatio = match.length / query.length;
    if (lengthRatio > 1.0) {
      score += 0.3;
    }

    // Fuzzy similarity bonus
    final similarity = TextNormalizer.calculateSimilarity(query, match);
    score += similarity * 1.5;

    return score;
  }

  /// Remove duplicate occurrences
  List<Occurrence> _removeDuplicateOccurrences(List<Occurrence> occurrences) {
    final seen = <String>{};
    final unique = <Occurrence>[];

    for (final occurrence in occurrences) {
      final key =
          '${occurrence.documentId}_${occurrence.position}_${occurrence.matchedText}';
      if (!seen.contains(key)) {
        seen.add(key);
        unique.add(occurrence);
      }
    }

    return unique;
  }

  /// Get total count of occurrences for pagination
  Future<int> _getTotalOccurrenceCount(String query) async {
    final allOccurrences =
        await findOccurrences(query, limit: 10000, offset: 0);
    return allOccurrences.length;
  }

  /// Advanced search with fuzzy matching, ranking, and exact results only
  @override
  Future<List<Occurrence>> advancedSearch(
    String query, {
    int limit = 20,
    int offset = 0,
    double fuzzyThreshold = 0.8,
    bool exactMatchesOnly = true,
  }) async {
    _logger.i('Advanced search: "$query" (limit: $limit, offset: $offset)');

    if (query.trim().isEmpty) {
      _logger.d('Empty query, returning empty results');
      return [];
    }

    final startTime = DateTime.now();
    final box = await _box;
    final allDocuments = box.values.toList();

    final occurrences = <Occurrence>[];

    // Parse complex search query
    final searchQuery = TextNormalizer.parseSearchQuery(query);
    _logger.d('Parsed search query: $searchQuery');

    for (final doc in allDocuments) {
      if (doc.id == null) continue;

      final content = '${doc.title} ${doc.content}';
      final normalizedContent = TextNormalizer.normalizeForFuzzySearch(content);

      // Check if document matches the search query
      if (!TextNormalizer.matchesSearchQuery(content, searchQuery)) {
        continue;
      }

      // Find fuzzy matches for each term
      final allMatches = <FuzzyMatch>[];
      for (final term in searchQuery.terms) {
        final fuzzyMatches = TextNormalizer.findFuzzyMatches(
          normalizedContent,
          term,
          threshold: fuzzyThreshold,
        );
        allMatches.addAll(fuzzyMatches);
      }

      // Filter for exact matches only if requested
      final matches = exactMatchesOnly
          ? allMatches.where((m) => m.similarity >= 0.95).toList()
          : allMatches;

      for (final match in matches) {
        final relevanceScore = _calculateAdvancedRelevanceScore(
          searchQuery.originalQuery,
          match.text,
          match.start,
          content.length,
          match.similarity,
        );

        final occurrence = Occurrence.fromMatch(
          documentId: doc.id!,
          documentTitle: doc.title,
          fullContent: content,
          query: match.text,
          matchStart: match.start,
          matchEnd: match.end,
          totalMatchesInDocument: matches.length,
          relevanceScore: relevanceScore,
        );

        occurrences.add(occurrence);
      }
    }

    // Remove duplicates and sort by relevance
    final uniqueOccurrences = _removeDuplicateOccurrences(occurrences);
    uniqueOccurrences
        .sort((a, b) => b.relevanceScore.compareTo(a.relevanceScore));

    final endTime = DateTime.now();
    final duration = endTime.difference(startTime);

    _logger.i(
        'Advanced search found ${uniqueOccurrences.length} occurrences in ${duration.inMilliseconds}ms');

    // Apply pagination
    final startIndex = offset;
    final endIndex = (startIndex + limit).clamp(0, uniqueOccurrences.length);

    return uniqueOccurrences.sublist(
      startIndex.clamp(0, uniqueOccurrences.length),
      endIndex,
    );
  }

  /// Calculate advanced relevance score with multiple factors
  double _calculateAdvancedRelevanceScore(
    String query,
    String match,
    int position,
    int totalLength,
    double similarity,
  ) {
    double score = similarity; // Base similarity score

    // Exact match bonus
    if (query.toLowerCase() == match.toLowerCase()) {
      score += 2.0;
    }

    // Position bonus (earlier matches are more relevant)
    final positionRatio = position / totalLength;
    score += (1.0 - positionRatio) * 0.5;

    // Length bonus (longer matches are more relevant)
    final lengthRatio = match.length / query.length;
    if (lengthRatio > 1.0) {
      score += 0.3;
    }

    // Title match bonus
    if (position < 100) {
      // Assuming title is in first 100 characters
      score += 1.0;
    }

    // Word boundary bonus
    if (match.startsWith(' ') || match.endsWith(' ')) {
      score += 0.2;
    }

    return score;
  }

  /// Search with regex support
  @override
  Future<List<Occurrence>> searchWithRegex(
    String pattern, {
    int limit = 20,
    int offset = 0,
    bool caseSensitive = false,
  }) async {
    _logger.i('Regex search: "$pattern" (limit: $limit, offset: $offset)');

    if (pattern.trim().isEmpty) {
      return [];
    }

    final box = await _box;
    final allDocuments = box.values.toList();
    final occurrences = <Occurrence>[];

    try {
      final regex = RegExp(pattern, caseSensitive: caseSensitive);

      for (final doc in allDocuments) {
        if (doc.id == null) continue;

        final content = '${doc.title} ${doc.content}';
        final matches = regex.allMatches(content);

        for (final match in matches) {
          final occurrence = Occurrence.fromMatch(
            documentId: doc.id!,
            documentTitle: doc.title,
            fullContent: content,
            query: match.group(0) ?? '',
            matchStart: match.start,
            matchEnd: match.end,
            totalMatchesInDocument: matches.length,
            relevanceScore: 1.0,
          );

          occurrences.add(occurrence);
        }
      }

      // Sort by position
      occurrences.sort((a, b) => a.position.compareTo(b.position));

      // Apply pagination
      final startIndex = offset;
      final endIndex = (startIndex + limit).clamp(0, occurrences.length);

      return occurrences.sublist(
        startIndex.clamp(0, occurrences.length),
        endIndex,
      );
    } catch (e) {
      _logger.e('Regex search error: $e');
      return [];
    }
  }

  /// Multi-word search with AND/OR logic
  @override
  Future<List<Occurrence>> multiWordSearch(
    String query, {
    bool useAndLogic = true,
    int limit = 20,
    int offset = 0,
  }) async {
    _logger.i('Multi-word search: "$query" (AND: $useAndLogic)');

    if (query.trim().isEmpty) {
      return [];
    }

    // Parse the search query to handle complex logic
    final searchQuery = TextNormalizer.parseSearchQuery(query);
    _logger.d('Parsed multi-word query: $searchQuery');

    final box = await _box;
    final allDocuments = box.values.toList();
    final occurrences = <Occurrence>[];

    for (final doc in allDocuments) {
      if (doc.id == null) continue;

      final content = '${doc.title} ${doc.content}';
      final normalizedContent = TextNormalizer.normalizeForFuzzySearch(content);

      // Use the parsed search query logic
      bool matches = false;
      final wordMatches = <String, List<FuzzyMatch>>{};

      switch (searchQuery.logic) {
        case SearchLogic.single:
          final fuzzyMatches = TextNormalizer.findFuzzyMatches(
            normalizedContent,
            searchQuery.terms.first,
            threshold: 0.8,
          );
          wordMatches[searchQuery.terms.first] = fuzzyMatches;
          matches = fuzzyMatches.isNotEmpty;
          break;
        case SearchLogic.and:
          matches = true;
          for (final word in searchQuery.terms) {
            final fuzzyMatches = TextNormalizer.findFuzzyMatches(
              normalizedContent,
              word,
              threshold: 0.8,
            );
            wordMatches[word] = fuzzyMatches;
            matches = matches && fuzzyMatches.isNotEmpty;
          }
          break;
        case SearchLogic.or:
          matches = false;
          for (final word in searchQuery.terms) {
            final fuzzyMatches = TextNormalizer.findFuzzyMatches(
              normalizedContent,
              word,
              threshold: 0.8,
            );
            wordMatches[word] = fuzzyMatches;
            matches = matches || fuzzyMatches.isNotEmpty;
          }
          break;
      }

      if (matches) {
        // Create occurrences for all matches
        for (final word in searchQuery.terms) {
          final matches = wordMatches[word] ?? [];
          for (final match in matches) {
            final relevanceScore = _calculateAdvancedRelevanceScore(
              query,
              match.text,
              match.start,
              content.length,
              match.similarity,
            );

            final occurrence = Occurrence.fromMatch(
              documentId: doc.id!,
              documentTitle: doc.title,
              fullContent: content,
              query: match.text,
              matchStart: match.start,
              matchEnd: match.end,
              totalMatchesInDocument: matches.length,
              relevanceScore: relevanceScore,
            );

            occurrences.add(occurrence);
          }
        }
      }
    }

    // Remove duplicates and sort by relevance
    final uniqueOccurrences = _removeDuplicateOccurrences(occurrences);
    uniqueOccurrences
        .sort((a, b) => b.relevanceScore.compareTo(a.relevanceScore));

    // Apply pagination
    final startIndex = offset;
    final endIndex = (startIndex + limit).clamp(0, uniqueOccurrences.length);

    return uniqueOccurrences.sublist(
      startIndex.clamp(0, uniqueOccurrences.length),
      endIndex,
    );
  }

  /// Get search suggestions based on existing content
  @override
  Future<List<String>> getSearchSuggestions(String partialQuery,
      {int limit = 10}) async {
    _logger.i('Getting search suggestions for: "$partialQuery"');

    if (partialQuery.trim().isEmpty) {
      return [];
    }

    final box = await _box;
    final allDocuments = box.values.toList();
    final suggestions = <String, int>{};

    final normalizedQuery =
        TextNormalizer.normalizeForFuzzySearch(partialQuery);

    for (final doc in allDocuments) {
      final content = '${doc.title} ${doc.content}';
      final normalizedContent = TextNormalizer.normalizeForFuzzySearch(content);

      // Find words that start with the partial query
      final words = normalizedContent.split(' ');
      for (final word in words) {
        if (word.toLowerCase().startsWith(normalizedQuery.toLowerCase()) &&
            word.length > partialQuery.length) {
          suggestions[word] = (suggestions[word] ?? 0) + 1;
        }
      }
    }

    // Sort by frequency and return top suggestions
    final sortedSuggestions = suggestions.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sortedSuggestions.take(limit).map((e) => e.key).toList();
  }

  /// Build search index for better performance
  Future<void> _buildSearchIndex() async {
    if (!_indexNeedsUpdate && _searchIndex != null) return;

    _logger.i('Building search index...');
    final startTime = DateTime.now();

    final box = await _box;
    final allDocuments = box.values.toList();

    // Extract text content from all documents
    final documentTexts =
        allDocuments.map((doc) => '${doc.title} ${doc.content}').toList();

    // Build inverted index
    _searchIndex = TextNormalizer.createSearchIndex(documentTexts);

    // Save index to Hive for persistence
    try {
      final indexBox = await _indexBox;
      await indexBox.put('main_index', _searchIndex!);
    } catch (e) {
      _logger.w('Failed to save search index: $e');
    }

    _indexNeedsUpdate = false;
    final duration = DateTime.now().difference(startTime);
    _logger.i(
        'Search index built in ${duration.inMilliseconds}ms with ${_searchIndex!.length} terms');
  }

  /// Load search index from Hive
  Future<void> _loadSearchIndex() async {
    if (_searchIndex != null) return;

    try {
      final indexBox = await _indexBox;
      _searchIndex = indexBox.get('main_index');
      if (_searchIndex == null) {
        _logger.d('No existing search index found, will build new one');
        _indexNeedsUpdate = true;
      } else {
        _logger.d('Loaded search index with ${_searchIndex!.length} terms');
      }
    } catch (e) {
      _logger.w('Failed to load search index: $e');
      _indexNeedsUpdate = true;
    }
  }

  /// Search using inverted index for better performance
  Future<List<int>> _searchWithIndex(String query) async {
    await _loadSearchIndex();
    await _buildSearchIndex();

    final searchQuery = TextNormalizer.parseSearchQuery(query);
    return TextNormalizer.searchWithIndex(_searchIndex!, searchQuery);
  }

  /// Optimized search method using index
  Future<List<Occurrence>> optimizedSearch(
    String query, {
    int limit = 20,
    int offset = 0,
    double fuzzyThreshold = 0.8,
  }) async {
    _logger.i('Optimized search: "$query" (limit: $limit, offset: $offset)');

    if (query.trim().isEmpty) {
      return [];
    }

    final startTime = DateTime.now();

    // Get document IDs that match the query using index
    final matchingDocIds = await _searchWithIndex(query);
    _logger.d('Found ${matchingDocIds.length} matching documents via index');

    if (matchingDocIds.isEmpty) {
      return [];
    }

    final box = await _box;
    final occurrences = <Occurrence>[];
    final searchQuery = TextNormalizer.parseSearchQuery(query);

    // Only search in matching documents for better performance
    for (final docId in matchingDocIds) {
      final doc = box.get(docId);
      if (doc == null) continue;

      final content = '${doc.title} ${doc.content}';
      final normalizedContent = TextNormalizer.normalizeForFuzzySearch(content);

      // Find fuzzy matches for each term
      final allMatches = <FuzzyMatch>[];
      for (final term in searchQuery.terms) {
        final fuzzyMatches = TextNormalizer.findFuzzyMatches(
          normalizedContent,
          term,
          threshold: fuzzyThreshold,
        );
        allMatches.addAll(fuzzyMatches);
      }

      for (final match in allMatches) {
        final relevanceScore = _calculateAdvancedRelevanceScore(
          searchQuery.originalQuery,
          match.text,
          match.start,
          content.length,
          match.similarity,
        );

        final occurrence = Occurrence.fromMatch(
          documentId: doc.id!,
          documentTitle: doc.title,
          fullContent: content,
          query: match.text,
          matchStart: match.start,
          matchEnd: match.end,
          totalMatchesInDocument: allMatches.length,
          relevanceScore: relevanceScore,
        );

        occurrences.add(occurrence);
      }
    }

    // Remove duplicates and sort by relevance
    final uniqueOccurrences = _removeDuplicateOccurrences(occurrences);
    uniqueOccurrences
        .sort((a, b) => b.relevanceScore.compareTo(a.relevanceScore));

    final endTime = DateTime.now();
    final duration = endTime.difference(startTime);

    _logger.i(
        'Optimized search found ${uniqueOccurrences.length} occurrences in ${duration.inMilliseconds}ms');

    // Apply pagination
    final startIndex = offset;
    final endIndex = (startIndex + limit).clamp(0, uniqueOccurrences.length);

    return uniqueOccurrences.sublist(
      startIndex.clamp(0, uniqueOccurrences.length),
      endIndex,
    );
  }
}

/// Helper class for match results
class _MatchResult {
  final int start;
  final int end;

  const _MatchResult(this.start, this.end);
}
