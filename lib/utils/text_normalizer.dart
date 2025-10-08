import 'package:string_similarity/string_similarity.dart';
import 'package:fuzzywuzzy/fuzzywuzzy.dart';

/// Utilities for normalizing Persian text for consistent search and display.
class TextNormalizer {
  static const String zeroWidthNonJoiner = '\u200c';
  static const String zeroWidthJoiner = '\u200d';
  static const String halfSpace = '\u200f';
  static const String rightToLeftMark = '\u200f';
  static const String leftToRightMark = '\u200e';

  /// Converts Arabic and Persian digits to Persian and removes extra half-spaces.
  static String normalizeForSearch(String input) {
    String s = input;

    // Normalize digits to Persian
    const arabicIndic = {
      '٠': '۰',
      '١': '۱',
      '٢': '۲',
      '٣': '۳',
      '٤': '۴',
      '٥': '۵',
      '٦': '۶',
      '٧': '۷',
      '٨': '۸',
      '٩': '۹',
    };
    const english = {
      '0': '۰',
      '1': '۱',
      '2': '۲',
      '3': '۳',
      '4': '۴',
      '5': '۵',
      '6': '۶',
      '7': '۷',
      '8': '۸',
      '9': '۹',
    };

    for (final e in arabicIndic.entries) {
      s = s.replaceAll(e.key, e.value);
    }
    for (final e in english.entries) {
      s = s.replaceAll(e.key, e.value);
    }

    // Remove zero-width characters for search index
    s = s.replaceAll(zeroWidthNonJoiner, ' ');
    s = s.replaceAll(zeroWidthJoiner, '');
    s = s.replaceAll(halfSpace, ' ');
    s = s.replaceAll(rightToLeftMark, '');
    s = s.replaceAll(leftToRightMark, '');

    // Normalize Persian-specific characters
    s = _normalizePersianCharacters(s);

    // Collapse multiple whitespaces
    s = s.replaceAll(RegExp(r"\s+"), ' ').trim();
    return s;
  }

  /// Normalize Persian-specific characters for better matching
  static String _normalizePersianCharacters(String input) {
    String s = input;

    // Normalize different forms of Persian letters
    const persianNormalizations = {
      'ي': 'ی',
      'ك': 'ک',
      'ة': 'ه',
      'ۀ': 'ه',
      'أ': 'ا',
      'إ': 'ا',
      'آ': 'ا',
      'ؤ': 'و',
      'ئ': 'ی',
      'ء': '',
      'ٱ': 'ا',
      'ٲ': 'ا',
      'ٳ': 'ا',
      'ٵ': 'ا',
      'ٶ': 'و',
      'ٷ': 'و',
      'ٸ': 'ی',
      'ٹ': 'ت',
      'ٺ': 'ت',
      'ٻ': 'ب',
      'ټ': 'ت',
      'ٽ': 'ت',
      'پ': 'پ',
      'ٿ': 'ت',
      'ڀ': 'ب',
      'ځ': 'ح',
      'ڂ': 'ح',
      'ڃ': 'ج',
      'ڄ': 'ج',
      'څ': 'ج',
      'چ': 'چ',
      'ڇ': 'ج',
      'ڈ': 'د',
      'ډ': 'د',
      'ڊ': 'د',
      'ڋ': 'د',
      'ڌ': 'د',
      'ڍ': 'د',
      'ڎ': 'د',
      'ڏ': 'د',
      'ڐ': 'د',
      'ڑ': 'ر',
      'ڒ': 'ر',
      'ړ': 'ر',
      'ڔ': 'ر',
      'ڕ': 'ر',
      'ږ': 'ر',
      'ڗ': 'ر',
      'ژ': 'ژ',
      'ڙ': 'ر',
      'ښ': 'س',
      'ڛ': 'س',
      'ڜ': 'س',
      'ڝ': 'ص',
      'ڞ': 'ص',
      'ڟ': 'ط',
      'ڠ': 'ع',
      'ڡ': 'ف',
      'ڢ': 'ف',
      'ڣ': 'ف',
      'ڤ': 'ف',
      'ڥ': 'ف',
      'ڦ': 'ف',
      'ڧ': 'ق',
      'ڨ': 'ق',
      'ک': 'ک',
      'ڪ': 'ک',
      'ګ': 'ک',
      'ڬ': 'ک',
      'ڭ': 'ک',
      'ڮ': 'ک',
      'گ': 'گ',
      'ڰ': 'گ',
      'ڱ': 'گ',
      'ڲ': 'گ',
      'ڳ': 'گ',
      'ڴ': 'گ',
      'ڵ': 'ل',
      'ڶ': 'ل',
      'ڷ': 'ل',
      'ڸ': 'ل',
      'ڹ': 'ن',
      'ں': 'ن',
      'ڻ': 'ن',
      'ڼ': 'ن',
      'ڽ': 'ن',
      'ھ': 'ه',
      'ڿ': 'ه',
      'ہ': 'ه',
      'ۂ': 'ه',
      'ۃ': 'ه',
      'ۄ': 'و',
      'ۅ': 'و',
      'ۆ': 'و',
      'ۇ': 'و',
      'ۈ': 'و',
      'ۉ': 'و',
      'ۊ': 'و',
      'ۋ': 'و',
      'ی': 'ی',
      'ۍ': 'ی',
      'ێ': 'ی',
      'ۏ': 'ی',
    };

    for (final entry in persianNormalizations.entries) {
      s = s.replaceAll(entry.key, entry.value);
    }

    return s;
  }

  /// Advanced normalization for fuzzy search
  static String normalizeForFuzzySearch(String input) {
    String s = normalizeForSearch(input);

    // Remove diacritics and marks
    s = s.replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0671]'), '');

    // Normalize common Persian variations
    s = s.replaceAll(RegExp(r'[ۀة]'), 'ه');
    s = s.replaceAll(RegExp(r'[يی]'), 'ی');
    s = s.replaceAll(RegExp(r'[كک]'), 'ک');

    return s.toLowerCase().trim();
  }

  /// Create search-friendly query with fuzzy matching support
  static String createSearchQuery(String input) {
    String s = normalizeForFuzzySearch(input);

    // Handle multi-word queries
    final words = s.split(' ').where((word) => word.isNotEmpty).toList();

    // Create variations for fuzzy matching
    final variations = <String>[];
    for (final word in words) {
      variations.add(word);

      // Add common Persian word variations
      if (word.length > 2) {
        // Add without last character (common typo)
        variations.add(word.substring(0, word.length - 1));

        // Add with common character substitutions
        final substituted =
            word.replaceAll('ی', 'ي').replaceAll('ک', 'ك').replaceAll('ه', 'ة');
        if (substituted != word) {
          variations.add(substituted);
        }
      }
    }

    return variations.join(' ');
  }

  /// Calculate similarity between two strings for fuzzy matching
  static double calculateSimilarity(String str1, String str2) {
    final normalized1 = normalizeForFuzzySearch(str1);
    final normalized2 = normalizeForFuzzySearch(str2);

    if (normalized1.isEmpty || normalized2.isEmpty) return 0.0;

    // Use our own implementation for better Persian text handling
    return _calculateLevenshteinSimilarity(normalized1, normalized2);
  }

  /// Advanced fuzzy search with multiple algorithms
  static double calculateAdvancedSimilarity(String str1, String str2) {
    final normalized1 = normalizeForFuzzySearch(str1);
    final normalized2 = normalizeForFuzzySearch(str2);

    if (normalized1.isEmpty || normalized2.isEmpty) return 0.0;

    // Use multiple similarity algorithms and take the best result
    final jaroWinkler =
        StringSimilarity.compareTwoStrings(normalized1, normalized2);
    final levenshtein =
        _calculateLevenshteinSimilarity(normalized1, normalized2);
    final jaccard = _calculateJaccardSimilarity(normalized1, normalized2);

    // Use fuzzywuzzy for additional accuracy
    final fuzzyRatio = ratio(normalized1, normalized2) / 100.0;
    final fuzzyPartialRatio = partialRatio(normalized1, normalized2) / 100.0;
    final fuzzyTokenSortRatio =
        tokenSortRatio(normalized1, normalized2) / 100.0;
    final fuzzyTokenSetRatio = tokenSetRatio(normalized1, normalized2) / 100.0;

    // Return the maximum similarity score from all algorithms
    final scores = [
      jaroWinkler,
      levenshtein,
      jaccard,
      fuzzyRatio,
      fuzzyPartialRatio,
      fuzzyTokenSortRatio,
      fuzzyTokenSetRatio
    ];

    return scores.reduce((a, b) => a > b ? a : b);
  }

  /// Calculate Levenshtein distance similarity
  static double _calculateLevenshteinSimilarity(String str1, String str2) {
    final distance = _levenshteinDistance(str1, str2);
    final maxLength = str1.length > str2.length ? str1.length : str2.length;
    if (maxLength == 0) return 1.0;
    return 1.0 - (distance / maxLength);
  }

  /// Calculate Jaccard similarity
  static double _calculateJaccardSimilarity(String str1, String str2) {
    final set1 = str1.split('').toSet();
    final set2 = str2.split('').toSet();

    final intersection = set1.intersection(set2).length;
    final union = set1.union(set2).length;

    if (union == 0) return 0.0;
    return intersection / union;
  }

  /// Calculate Levenshtein distance between two strings
  static int _levenshteinDistance(String str1, String str2) {
    final matrix = List.generate(
      str1.length + 1,
      (i) => List.generate(str2.length + 1, (j) => 0),
    );

    for (int i = 0; i <= str1.length; i++) {
      matrix[i][0] = i;
    }
    for (int j = 0; j <= str2.length; j++) {
      matrix[0][j] = j;
    }

    for (int i = 1; i <= str1.length; i++) {
      for (int j = 1; j <= str2.length; j++) {
        final cost = str1[i - 1] == str2[j - 1] ? 0 : 1;
        matrix[i][j] = [
          matrix[i - 1][j] + 1, // deletion
          matrix[i][j - 1] + 1, // insertion
          matrix[i - 1][j - 1] + cost, // substitution
        ].reduce((a, b) => a < b ? a : b);
      }
    }

    return matrix[str1.length][str2.length];
  }

  /// Create search variations for better matching
  static List<String> createSearchVariations(String query) {
    final variations = <String>{};
    final normalized = normalizeForFuzzySearch(query);

    // Add original query
    variations.add(normalized);

    // Add word-by-word variations
    final words = normalized.split(' ').where((w) => w.isNotEmpty).toList();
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

    // Add fuzzy variations for each word
    for (final word in words) {
      if (word.length > 2) {
        // Add without last character (common typo)
        variations.add(word.substring(0, word.length - 1));

        // Add with common character substitutions
        final substituted =
            word.replaceAll('ی', 'ي').replaceAll('ک', 'ك').replaceAll('ه', 'ة');
        if (substituted != word) {
          variations.add(substituted);
        }
      }
    }

    return variations.toList();
  }

  /// Check if text contains query with fuzzy matching
  static bool containsFuzzy(String text, String query,
      {double threshold = 0.8}) {
    final normalizedText = normalizeForFuzzySearch(text);
    final variations = createSearchVariations(query);

    for (final variation in variations) {
      if (normalizedText.contains(variation)) {
        return true;
      }

      // Check fuzzy similarity
      final words = normalizedText.split(' ');
      for (final word in words) {
        if (calculateAdvancedSimilarity(word, variation) >= threshold) {
          return true;
        }
      }
    }

    return false;
  }

  /// Find all fuzzy matches in text
  static List<FuzzyMatch> findFuzzyMatches(String text, String query,
      {double threshold = 0.8}) {
    final matches = <FuzzyMatch>[];
    final normalizedText = normalizeForFuzzySearch(text);
    final variations = createSearchVariations(query);

    for (final variation in variations) {
      // Exact matches
      int startIndex = 0;
      while (true) {
        final index = normalizedText.indexOf(variation, startIndex);
        if (index == -1) break;

        matches.add(FuzzyMatch(
          start: index,
          end: index + variation.length,
          text: variation,
          similarity: 1.0,
        ));

        startIndex = index + 1;
      }

      // Fuzzy matches
      final words = normalizedText.split(' ');
      int wordIndex = 0;
      for (final word in words) {
        final similarity = calculateAdvancedSimilarity(word, variation);
        if (similarity >= threshold) {
          final start = normalizedText.indexOf(word, wordIndex);
          if (start != -1) {
            matches.add(FuzzyMatch(
              start: start,
              end: start + word.length,
              text: word,
              similarity: similarity,
            ));
          }
        }
        wordIndex += word.length + 1; // +1 for space
      }
    }

    // Remove overlapping matches and sort by similarity
    matches.sort((a, b) => b.similarity.compareTo(a.similarity));
    return _removeOverlappingMatches(matches);
  }

  /// Remove overlapping matches, keeping the best ones
  static List<FuzzyMatch> _removeOverlappingMatches(List<FuzzyMatch> matches) {
    final result = <FuzzyMatch>[];

    for (final match in matches) {
      bool hasOverlap = false;
      for (final existing in result) {
        if (match.start < existing.end && match.end > existing.start) {
          hasOverlap = true;
          break;
        }
      }

      if (!hasOverlap) {
        result.add(match);
      }
    }

    return result;
  }

  /// Parse complex search queries with AND/OR logic
  static SearchQuery parseSearchQuery(String query) {
    final normalizedQuery = normalizeForFuzzySearch(query);

    // Check for AND/OR operators
    if (normalizedQuery.contains(' AND ')) {
      final terms =
          normalizedQuery.split(' AND ').map((t) => t.trim()).toList();
      return SearchQuery(
        terms: terms,
        logic: SearchLogic.and,
        originalQuery: query,
      );
    } else if (normalizedQuery.contains(' OR ')) {
      final terms = normalizedQuery.split(' OR ').map((t) => t.trim()).toList();
      return SearchQuery(
        terms: terms,
        logic: SearchLogic.or,
        originalQuery: query,
      );
    } else if (normalizedQuery.contains(' ')) {
      // Multi-word query without explicit operators - treat as AND
      final terms =
          normalizedQuery.split(' ').where((t) => t.isNotEmpty).toList();
      return SearchQuery(
        terms: terms,
        logic: SearchLogic.and,
        originalQuery: query,
      );
    } else {
      // Single word query
      return SearchQuery(
        terms: [normalizedQuery],
        logic: SearchLogic.single,
        originalQuery: query,
      );
    }
  }

  /// Check if text matches a complex search query
  static bool matchesSearchQuery(String text, SearchQuery searchQuery) {
    final normalizedText = normalizeForFuzzySearch(text);

    switch (searchQuery.logic) {
      case SearchLogic.single:
        return containsFuzzy(normalizedText, searchQuery.terms.first);
      case SearchLogic.and:
        return searchQuery.terms
            .every((term) => containsFuzzy(normalizedText, term));
      case SearchLogic.or:
        return searchQuery.terms
            .any((term) => containsFuzzy(normalizedText, term));
    }
  }

  /// Extract Persian words from text for indexing
  static List<String> extractPersianWords(String text) {
    final normalized = normalizeForFuzzySearch(text);
    final words = normalized
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .where((word) => _isPersianWord(word))
        .toList();

    return words;
  }

  /// Check if a word contains Persian characters
  static bool _isPersianWord(String word) {
    // Persian Unicode ranges
    final persianRegex = RegExp(
        r'[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF]');
    return persianRegex.hasMatch(word);
  }

  /// Create search index for efficient searching
  static Map<String, List<int>> createSearchIndex(List<String> documents) {
    final index = <String, List<int>>{};

    for (int i = 0; i < documents.length; i++) {
      final words = extractPersianWords(documents[i]);
      for (final word in words) {
        index.putIfAbsent(word, () => []).add(i);
      }
    }

    return index;
  }

  /// Search using inverted index for better performance
  static List<int> searchWithIndex(
      Map<String, List<int>> index, SearchQuery query) {
    switch (query.logic) {
      case SearchLogic.single:
        return index[query.terms.first] ?? [];
      case SearchLogic.and:
        if (query.terms.isEmpty) return [];
        var result = index[query.terms.first] ?? <int>[];
        for (int i = 1; i < query.terms.length; i++) {
          final termResults = index[query.terms[i]] ?? <int>[];
          result =
              result.where((docId) => termResults.contains(docId)).toList();
        }
        return result;
      case SearchLogic.or:
        final result = <int>{};
        for (final term in query.terms) {
          final termResults = index[term] ?? <int>[];
          result.addAll(termResults);
        }
        return result.toList();
    }
  }
}

/// Represents a parsed search query
class SearchQuery {
  final List<String> terms;
  final SearchLogic logic;
  final String originalQuery;

  const SearchQuery({
    required this.terms,
    required this.logic,
    required this.originalQuery,
  });

  @override
  String toString() {
    return 'SearchQuery(terms: $terms, logic: $logic)';
  }
}

/// Search logic types
enum SearchLogic {
  single,
  and,
  or,
}

/// Represents a fuzzy match result
class FuzzyMatch {
  final int start;
  final int end;
  final String text;
  final double similarity;

  const FuzzyMatch({
    required this.start,
    required this.end,
    required this.text,
    required this.similarity,
  });

  @override
  String toString() {
    return 'FuzzyMatch(start: $start, end: $end, text: "$text", similarity: $similarity)';
  }
}
