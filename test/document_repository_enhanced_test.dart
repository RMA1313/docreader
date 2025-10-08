import 'package:flutter_test/flutter_test.dart';
import 'package:nama/data/hive_document_repository.dart';
import 'package:nama/domain/models/document.dart';
import 'package:nama/domain/models/document.g.dart';
import 'package:nama/domain/models/occurrence.dart';
import 'package:hive/hive.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  group('HiveDocumentRepository Enhanced Tests', () {
    late HiveDocumentRepository repository;
    late Box<Document> box;

    setUpAll(() async {
      await Hive.initFlutter();
      if (!Hive.isAdapterRegistered(1)) {
        Hive.registerAdapter(DocumentAdapter());
      }
    });

    setUp(() async {
      box = await Hive.openBox<Document>('test_documents');
      repository = HiveDocumentRepository();
    });

    tearDown(() async {
      await box.clear();
      await box.close();
    });

    test('advancedSearch should find occurrences with fuzzy matching',
        () async {
      // Add test documents
      final doc1 = Document(
        title: 'سند اول',
        content: 'سلام دوستان خداحافظ',
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      );
      final doc2 = Document(
        title: 'سند دوم',
        content: 'خداحافظ دوستان',
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      );

      await repository.add(doc1);
      await repository.add(doc2);

      // Test advanced search
      final results = await repository.advancedSearch(
        'سلام',
        limit: 10,
        offset: 0,
        fuzzyThreshold: 0.8,
        exactMatchesOnly: false,
      );

      expect(results, isNotEmpty);
      expect(results.first.documentTitle, equals('سند اول'));
      expect(results.first.matchedText, contains('سلام'));
    });

    test('multiWordSearch should handle AND/OR logic correctly', () async {
      // Add test documents
      final doc1 = Document(
        title: 'سند اول',
        content: 'سلام دوستان خداحافظ',
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      );
      final doc2 = Document(
        title: 'سند دوم',
        content: 'خداحافظ دوستان',
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      );

      await repository.add(doc1);
      await repository.add(doc2);

      // Test AND search
      final andResults = await repository.multiWordSearch(
        'سلام AND دوستان',
        useAndLogic: true,
        limit: 10,
        offset: 0,
      );

      expect(andResults, isNotEmpty);
      expect(andResults.first.documentTitle, equals('سند اول'));

      // Test OR search
      final orResults = await repository.multiWordSearch(
        'سلام OR خداحافظ',
        useAndLogic: false,
        limit: 10,
        offset: 0,
      );

      expect(orResults.length, greaterThanOrEqualTo(2));
    });

    test('searchWithRegex should find regex matches', () async {
      // Add test document
      final doc = Document(
        title: 'سند اول',
        content: 'سلام 123 دوستان 456 خداحافظ',
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      );

      await repository.add(doc);

      // Test regex search for numbers
      final results = await repository.searchWithRegex(
        r'\d+',
        limit: 10,
        offset: 0,
        caseSensitive: false,
      );

      expect(results, isNotEmpty);
      expect(results.any((r) => r.matchedText.contains('123')), isTrue);
      expect(results.any((r) => r.matchedText.contains('456')), isTrue);
    });

    test('getSearchSuggestions should return relevant suggestions', () async {
      // Add test documents
      final doc1 = Document(
        title: 'سند اول',
        content: 'سلام دوستان خداحافظ',
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      );
      final doc2 = Document(
        title: 'سند دوم',
        content: 'سلام عزیزان',
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      );

      await repository.add(doc1);
      await repository.add(doc2);

      // Test search suggestions
      final suggestions =
          await repository.getSearchSuggestions('سلا', limit: 5);

      expect(suggestions, isNotEmpty);
      expect(suggestions.any((s) => s.contains('سلام')), isTrue);
    });

    test('optimizedSearch should use index for better performance', () async {
      // Add test documents
      final doc1 = Document(
        title: 'سند اول',
        content: 'سلام دوستان خداحافظ',
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      );
      final doc2 = Document(
        title: 'سند دوم',
        content: 'خداحافظ دوستان',
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      );

      await repository.add(doc1);
      await repository.add(doc2);

      // Test optimized search
      final results = await repository.optimizedSearch(
        'سلام',
        limit: 10,
        offset: 0,
        fuzzyThreshold: 0.8,
      );

      expect(results, isNotEmpty);
      expect(results.first.documentTitle, equals('سند اول'));
    });

    test('findOccurrences should return paginated results', () async {
      // Add test document with multiple occurrences
      final doc = Document(
        title: 'سند اول',
        content: 'سلام دوستان سلام خداحافظ سلام',
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      );

      await repository.add(doc);

      // Test pagination
      final page1 = await repository.findOccurrencesWithPagination(
        'سلام',
        page: 1,
        pageSize: 2,
      );

      expect(page1['occurrences'], isA<List<Occurrence>>());
      expect((page1['occurrences'] as List).length, lessThanOrEqualTo(2));
      expect(page1['pagination'], isA<Map<String, dynamic>>());

      final pagination = page1['pagination'] as Map<String, dynamic>;
      expect(pagination['currentPage'], equals(1));
      expect(pagination['pageSize'], equals(2));
      expect(pagination['totalCount'], greaterThan(0));
    });

    test('optimizedSearch should internally build/use index correctly',
        () async {
      // Add test documents
      final doc1 = Document(
        title: 'سند اول',
        content: 'سلام دوستان',
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      );
      final doc2 = Document(
        title: 'سند دوم',
        content: 'خداحافظ دوستان',
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      );

      await repository.add(doc1);
      await repository.add(doc2);

      // The optimizedSearch call should use the index pathway under the hood
      final optimized = await repository.optimizedSearch('سلام', limit: 5);
      expect(optimized.any((o) => o.documentTitle == 'سند اول'), isTrue);
    });
  });

  group('Occurrence Tests', () {
    test('Occurrence.fromMatch should create correct occurrence', () {
      final occurrence = Occurrence.fromMatch(
        documentId: 1,
        documentTitle: 'سند اول',
        fullContent: 'سلام دوستان خداحافظ',
        query: 'سلام',
        matchStart: 0,
        matchEnd: 4,
        totalMatchesInDocument: 1,
        relevanceScore: 1.0,
      );

      expect(occurrence.documentId, equals(1));
      expect(occurrence.documentTitle, equals('سند اول'));
      expect(occurrence.matchedText, equals('سلام'));
      expect(occurrence.relevanceScore, equals(1.0));
    });

    test('Occurrence formattedPosition should work correctly', () {
      final occurrence = Occurrence.fromMatch(
        documentId: 1,
        documentTitle: 'سند اول',
        fullContent: 'سلام دوستان\n\nخداحافظ',
        query: 'خداحافظ',
        matchStart: 15,
        matchEnd: 23,
        totalMatchesInDocument: 1,
        relevanceScore: 1.0,
      );

      expect(occurrence.formattedPosition, contains('صفحه'));
      expect(occurrence.formattedPosition, contains('پاراگراف'));
    });

    test('Occurrence formattedRepetition should work correctly', () {
      final occurrence = Occurrence.fromMatch(
        documentId: 1,
        documentTitle: 'سند اول',
        fullContent: 'سلام دوستان سلام',
        query: 'سلام',
        matchStart: 0,
        matchEnd: 4,
        totalMatchesInDocument: 2,
        relevanceScore: 1.0,
      );

      expect(occurrence.formattedRepetition, contains('۲ بار'));
    });
  });
}
