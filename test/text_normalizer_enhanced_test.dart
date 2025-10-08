import 'package:flutter_test/flutter_test.dart';
import 'package:nama/utils/text_normalizer.dart';

void main() {
  group('TextNormalizer Tests', () {
    test('normalizeForSearch should normalize Persian characters', () {
      // Test Persian character normalization
      expect(
        TextNormalizer.normalizeForSearch('سلام عليكم'),
        equals('سلام علیکم'),
      );

      // Test digit normalization
      expect(
        TextNormalizer.normalizeForSearch('123'),
        equals('۱۲۳'),
      );

      // Test Arabic digit normalization
      expect(
        TextNormalizer.normalizeForSearch('١٢٣'),
        equals('۱۲۳'),
      );
    });

    test('normalizeForFuzzySearch should handle advanced normalization', () {
      final input = 'سلام عليكم 123';
      final result = TextNormalizer.normalizeForFuzzySearch(input);

      expect(result, equals('سلام علیکم ۱۲۳'));
    });

    test('calculateSimilarity should return correct similarity scores', () {
      // Test exact match
      expect(
        TextNormalizer.calculateSimilarity('سلام', 'سلام'),
        equals(1.0),
      );

      // Test partial match
      final similarity = TextNormalizer.calculateSimilarity('سلام', 'سلا');
      expect(similarity, greaterThan(0.5));
      expect(similarity, lessThan(1.0));

      // Test no match
      expect(
        TextNormalizer.calculateSimilarity('سلام', 'خداحافظ'),
        lessThan(0.5),
      );
    });

    test('calculateAdvancedSimilarity should use multiple algorithms', () {
      final similarity =
          TextNormalizer.calculateAdvancedSimilarity('سلام', 'سلا');
      expect(similarity, greaterThan(0.0));
      expect(similarity, lessThanOrEqualTo(1.0));
    });

    test('parseSearchQuery should handle different query types', () {
      // Test single word
      final singleQuery = TextNormalizer.parseSearchQuery('سلام');
      expect(singleQuery.terms, equals(['سلام']));
      expect(singleQuery.logic, equals(SearchLogic.single));

      // Test AND query
      final andQuery = TextNormalizer.parseSearchQuery('سلام AND خداحافظ');
      expect(andQuery.terms, equals(['سلام', 'خداحافظ']));
      expect(andQuery.logic, equals(SearchLogic.and));

      // Test OR query
      final orQuery = TextNormalizer.parseSearchQuery('سلام OR خداحافظ');
      expect(orQuery.terms, equals(['سلام', 'خداحافظ']));
      expect(orQuery.logic, equals(SearchLogic.or));

      // Test multi-word (defaults to AND)
      final multiQuery = TextNormalizer.parseSearchQuery('سلام خداحافظ');
      expect(multiQuery.terms, equals(['سلام', 'خداحافظ']));
      expect(multiQuery.logic, equals(SearchLogic.and));
    });

    test('matchesSearchQuery should correctly match queries', () {
      final text = 'سلام دوستان خداحافظ';

      // Test single word match
      final singleQuery = TextNormalizer.parseSearchQuery('سلام');
      expect(TextNormalizer.matchesSearchQuery(text, singleQuery), isTrue);

      // Test AND query match
      final andQuery = TextNormalizer.parseSearchQuery('سلام AND خداحافظ');
      expect(TextNormalizer.matchesSearchQuery(text, andQuery), isTrue);

      // Test AND query no match
      final andQueryNoMatch =
          TextNormalizer.parseSearchQuery('سلام AND غیرموجود');
      expect(TextNormalizer.matchesSearchQuery(text, andQueryNoMatch), isFalse);

      // Test OR query match
      final orQuery = TextNormalizer.parseSearchQuery('سلام OR غیرموجود');
      expect(TextNormalizer.matchesSearchQuery(text, orQuery), isTrue);
    });

    test('extractPersianWords should extract Persian words correctly', () {
      final text = 'سلام دوستان 123 انگلیسی';
      final words = TextNormalizer.extractPersianWords(text);

      expect(words, contains('سلام'));
      expect(words, contains('دوستان'));
      expect(words, isNot(contains('123')));
      expect(words, isNot(contains('انگلیسی')));
    });

    test('findFuzzyMatches should find matches with threshold', () {
      final text = 'سلام دوستان خداحافظ';
      final matches =
          TextNormalizer.findFuzzyMatches(text, 'سلام', threshold: 0.8);

      expect(matches, isNotEmpty);
      expect(matches.first.text, equals('سلام'));
      expect(matches.first.similarity, greaterThanOrEqualTo(0.8));
    });

    test('createSearchIndex should create proper index', () {
      final documents = ['سلام دوستان', 'خداحافظ دوستان'];
      final index = TextNormalizer.createSearchIndex(documents);

      expect(index['سلام'], contains(0));
      expect(index['دوستان'], containsAll([0, 1]));
      expect(index['خداحافظ'], contains(1));
    });

    test('searchWithIndex should work with different query types', () {
      final documents = ['سلام دوستان', 'خداحافظ دوستان'];
      final index = TextNormalizer.createSearchIndex(documents);

      // Test single word search
      final singleQuery = TextNormalizer.parseSearchQuery('سلام');
      final singleResults = TextNormalizer.searchWithIndex(index, singleQuery);
      expect(singleResults, contains(0));

      // Test AND search
      final andQuery = TextNormalizer.parseSearchQuery('سلام AND دوستان');
      final andResults = TextNormalizer.searchWithIndex(index, andQuery);
      expect(andResults, contains(0));

      // Test OR search
      final orQuery = TextNormalizer.parseSearchQuery('سلام OR خداحافظ');
      final orResults = TextNormalizer.searchWithIndex(index, orQuery);
      expect(orResults, containsAll([0, 1]));
    });
  });

  group('FuzzyMatch Tests', () {
    test('FuzzyMatch should have correct properties', () {
      final match = FuzzyMatch(
        start: 0,
        end: 4,
        text: 'سلام',
        similarity: 1.0,
      );

      expect(match.start, equals(0));
      expect(match.end, equals(4));
      expect(match.text, equals('سلام'));
      expect(match.similarity, equals(1.0));
    });

    test('FuzzyMatch toString should work correctly', () {
      final match = FuzzyMatch(
        start: 0,
        end: 4,
        text: 'سلام',
        similarity: 1.0,
      );

      expect(match.toString(), contains('سلام'));
      expect(match.toString(), contains('1.0'));
    });
  });

  group('SearchQuery Tests', () {
    test('SearchQuery should have correct properties', () {
      final query = SearchQuery(
        terms: ['سلام', 'خداحافظ'],
        logic: SearchLogic.and,
        originalQuery: 'سلام AND خداحافظ',
      );

      expect(query.terms, equals(['سلام', 'خداحافظ']));
      expect(query.logic, equals(SearchLogic.and));
      expect(query.originalQuery, equals('سلام AND خداحافظ'));
    });

    test('SearchQuery toString should work correctly', () {
      final query = SearchQuery(
        terms: ['سلام'],
        logic: SearchLogic.single,
        originalQuery: 'سلام',
      );

      expect(query.toString(), contains('سلام'));
      expect(query.toString(), contains('single'));
    });
  });
}
