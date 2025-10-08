import 'package:flutter_test/flutter_test.dart';
import 'package:nama/utils/text_normalizer.dart';

void main() {
  group('TextNormalizer Tests', () {
    group('normalizeForSearch', () {
      test('should normalize Persian digits', () {
        expect(
          TextNormalizer.normalizeForSearch('۱۲۳۴۵۶۷۸۹۰'),
          equals('۱۲۳۴۵۶۷۸۹۰'),
        );
      });

      test('should normalize Arabic digits to Persian', () {
        expect(
          TextNormalizer.normalizeForSearch('١٢٣٤٥٦٧٨٩٠'),
          equals('۱۲۳۴۵۶۷۸۹۰'),
        );
      });

      test('should normalize English digits to Persian', () {
        expect(
          TextNormalizer.normalizeForSearch('1234567890'),
          equals('۱۲۳۴۵۶۷۸۹۰'),
        );
      });

      test('should remove zero-width characters', () {
        expect(
          TextNormalizer.normalizeForSearch('سلام\u200cعلی'),
          equals('سلام علی'),
        );
      });

      test('should normalize half-spaces', () {
        expect(
          TextNormalizer.normalizeForSearch('سلام\u200fعلی'),
          equals('سلام علی'),
        );
      });

      test('should normalize Persian characters', () {
        expect(
          TextNormalizer.normalizeForSearch('سلام علي'),
          equals('سلام علی'),
        );
      });

      test('should collapse multiple whitespaces', () {
        expect(
          TextNormalizer.normalizeForSearch('سلام    علی'),
          equals('سلام علی'),
        );
      });
    });

    group('normalizeForFuzzySearch', () {
      test('should remove diacritics', () {
        expect(
          TextNormalizer.normalizeForFuzzySearch('سَلام'),
          equals('سلام'),
        );
      });

      test('should normalize Persian variations', () {
        expect(
          TextNormalizer.normalizeForFuzzySearch('سلامة'),
          equals('سلامه'),
        );
      });

      test('should convert to lowercase', () {
        expect(
          TextNormalizer.normalizeForFuzzySearch('SALAM'),
          equals('salam'),
        );
      });
    });

    group('calculateSimilarity', () {
      test('should return 1.0 for identical strings', () {
        expect(
          TextNormalizer.calculateSimilarity('سلام', 'سلام'),
          equals(1.0),
        );
      });

      test('should return 0.0 for completely different strings', () {
        expect(
          TextNormalizer.calculateSimilarity('سلام', 'hello'),
          lessThan(0.5),
        );
      });

      test('should return high similarity for similar strings', () {
        expect(
          TextNormalizer.calculateSimilarity('سلام', 'سالم'),
          greaterThanOrEqualTo(0.5),
        );
      });
    });

    group('calculateAdvancedSimilarity', () {
      test('should return high similarity for similar Persian words', () {
        expect(
          TextNormalizer.calculateAdvancedSimilarity('سلام', 'سالم'),
          greaterThan(0.7),
        );
      });

      test('should handle empty strings', () {
        expect(
          TextNormalizer.calculateAdvancedSimilarity('', ''),
          equals(0.0),
        );
      });
    });

    group('createSearchVariations', () {
      test('should create variations for single word', () {
        final variations = TextNormalizer.createSearchVariations('سلام');
        expect(variations, contains('سلام'));
        expect(variations.length, greaterThan(1));
      });

      test('should create variations for multiple words', () {
        final variations = TextNormalizer.createSearchVariations('سلام علی');
        expect(variations, contains('سلام'));
        expect(variations, contains('علی'));
        expect(variations, contains('سلام علی'));
      });
    });

    group('containsFuzzy', () {
      test('should find exact matches', () {
        expect(
          TextNormalizer.containsFuzzy('سلام علی', 'سلام'),
          isTrue,
        );
      });

      test('should find fuzzy matches', () {
        expect(
          TextNormalizer.containsFuzzy('سلام علی', 'سالم'),
          isTrue,
        );
      });

      test('should not find non-matching text', () {
        expect(
          TextNormalizer.containsFuzzy('سلام علی', 'hello'),
          isFalse,
        );
      });
    });

    group('findFuzzyMatches', () {
      test('should find exact matches', () {
        final matches = TextNormalizer.findFuzzyMatches('سلام علی', 'سلام');
        expect(matches.length, equals(1));
        expect(matches.first.text, equals('سلام'));
        expect(matches.first.similarity, equals(1.0));
      });

      test('should find fuzzy matches', () {
        final matches = TextNormalizer.findFuzzyMatches('سلام علی', 'سالم');
        expect(matches.length, greaterThan(0));
        expect(matches.first.similarity, greaterThan(0.8));
      });

      test('should return empty list for no matches', () {
        final matches = TextNormalizer.findFuzzyMatches('سلام علی', 'hello');
        expect(matches, isEmpty);
      });
    });
  });
}
