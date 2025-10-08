import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:nama/data/hive_document_repository.dart';
import 'package:nama/domain/models/document.dart';
import 'package:nama/domain/models/document.g.dart';
import 'package:nama/domain/models/occurrence.dart';

void main() {
  group('HiveDocumentRepository Tests', () {
    late HiveDocumentRepository repository;

    setUpAll(() async {
      await Hive.initFlutter();
      Hive.registerAdapter(DocumentAdapter());
    });

    setUp(() async {
      repository = HiveDocumentRepository();
      // Clear any existing data
      final box = await Hive.openBox<Document>('documents');
      await box.clear();
    });

    tearDown(() async {
      final box = await Hive.openBox<Document>('documents');
      await box.clear();
    });

    group('Document CRUD Operations', () {
      test('should add a document', () async {
        final document = Document(
          title: 'تست سند',
          content: 'این یک سند تست است',
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
          updatedAtMs: DateTime.now().millisecondsSinceEpoch,
        );

        final id = await repository.add(document);
        expect(id, isA<int>());
        expect(id, greaterThan(0));
      });

      test('should get document by id', () async {
        final document = Document(
          title: 'تست سند',
          content: 'این یک سند تست است',
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
          updatedAtMs: DateTime.now().millisecondsSinceEpoch,
        );

        final id = await repository.add(document);
        final retrieved = await repository.getById(id);

        expect(retrieved, isNotNull);
        expect(retrieved!.title, equals(document.title));
        expect(retrieved.content, equals(document.content));
      });

      test('should update a document', () async {
        final document = Document(
          title: 'تست سند',
          content: 'این یک سند تست است',
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
          updatedAtMs: DateTime.now().millisecondsSinceEpoch,
        );

        final id = await repository.add(document);
        final updatedDocument = document.copyWith(
          id: id,
          title: 'سند به‌روزرسانی شده',
          content: 'محتوای جدید',
        );

        await repository.update(updatedDocument);
        final retrieved = await repository.getById(id);

        expect(retrieved!.title, equals('سند به‌روزرسانی شده'));
        expect(retrieved.content, equals('محتوای جدید'));
      });

      test('should delete a document', () async {
        final document = Document(
          title: 'تست سند',
          content: 'این یک سند تست است',
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
          updatedAtMs: DateTime.now().millisecondsSinceEpoch,
        );

        final id = await repository.add(document);
        await repository.delete(id);
        final retrieved = await repository.getById(id);

        expect(retrieved, isNull);
      });

      test('should get all documents', () async {
        final document1 = Document(
          title: 'سند اول',
          content: 'محتوای اول',
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
          updatedAtMs: DateTime.now().millisecondsSinceEpoch,
        );

        final document2 = Document(
          title: 'سند دوم',
          content: 'محتوای دوم',
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
          updatedAtMs: DateTime.now().millisecondsSinceEpoch,
        );

        await repository.add(document1);
        await repository.add(document2);
        final documents = await repository.getAll();

        expect(documents.length, equals(2));
      });
    });

    group('Search Operations', () {
      setUp(() async {
        // Add test documents
        final document1 = Document(
          title: 'سلام دنیا',
          content: 'این یک سند تست است که شامل کلمه سلام می‌باشد',
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
          updatedAtMs: DateTime.now().millisecondsSinceEpoch,
        );

        final document2 = Document(
          title: 'تست دوم',
          content: 'این سند شامل کلمه علی است',
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
          updatedAtMs: DateTime.now().millisecondsSinceEpoch,
        );

        await repository.add(document1);
        await repository.add(document2);
      });

      test('should search documents by query', () async {
        final results = await repository.search('سلام');
        expect(results.length, equals(1));
        expect(results.first.title, equals('سلام دنیا'));
      });

      test('should return empty results for non-matching query', () async {
        final results = await repository.search('غیرموجود');
        expect(results, isEmpty);
      });

      test('should search with highlights', () async {
        final result = await repository.searchWithHighlights('سلام');
        final documents = result['documents'] as List<Document>;
        final highlights =
            result['highlights'] as Map<int, List<Map<String, int>>>;

        expect(documents.length, equals(1));
        expect(highlights.isNotEmpty, isTrue);
      });

      test('should get word repetition counts', () async {
        final counts = await repository.getWordRepetitionCounts('سلام');
        expect(counts.isNotEmpty, isTrue);
      });
    });

    group('Occurrence Search', () {
      setUp(() async {
        // Add test document with multiple occurrences
        final document = Document(
          title: 'تست تکرار',
          content: 'سلام علی. سلام احمد. سلام محمد. سلام دوست.',
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
          updatedAtMs: DateTime.now().millisecondsSinceEpoch,
        );

        await repository.add(document);
      });

      test('should find occurrences', () async {
        final occurrences = await repository.findOccurrences('سلام');
        expect(occurrences.length, greaterThan(0));

        for (final occurrence in occurrences) {
          expect(occurrence.documentId, isA<int>());
          expect(occurrence.documentTitle, isNotEmpty);
          expect(occurrence.snippet, isNotEmpty);
          expect(occurrence.relevanceScore, greaterThan(0));
        }
      });

      test('should find occurrences with pagination', () async {
        final result = await repository.findOccurrencesWithPagination('سلام',
            page: 1, pageSize: 2);
        final occurrences = result['occurrences'] as List<Occurrence>;
        final pagination = result['pagination'] as Map<String, dynamic>;

        expect(occurrences.length, lessThanOrEqualTo(2));
        expect(pagination['currentPage'], equals(1));
        expect(pagination['pageSize'], equals(2));
      });
    });

    group('Advanced Search', () {
      setUp(() async {
        // Add test documents
        final document1 = Document(
          title: 'تست فازی',
          content: 'این یک سند تست برای جستجوی فازی است',
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
          updatedAtMs: DateTime.now().millisecondsSinceEpoch,
        );

        final document2 = Document(
          title: 'تست دوم',
          content: 'این سند شامل کلمات مختلف است',
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
          updatedAtMs: DateTime.now().millisecondsSinceEpoch,
        );

        await repository.add(document1);
        await repository.add(document2);
      });

      test('should perform advanced search', () async {
        final occurrences = await repository.advancedSearch('تست');
        expect(occurrences.length, greaterThan(0));

        for (final occurrence in occurrences) {
          expect(occurrence.documentId, isA<int>());
          expect(occurrence.relevanceScore, greaterThan(0));
        }
      });

      test('should perform regex search', () async {
        final occurrences = await repository.searchWithRegex('تست.*');
        expect(occurrences.length, greaterThan(0));
      });

      test('should perform multi-word search', () async {
        final occurrences = await repository.multiWordSearch('تست سند');
        expect(occurrences.length, greaterThan(0));
      });

      test('should get search suggestions', () async {
        final suggestions = await repository.getSearchSuggestions('تست');
        expect(suggestions, isNotEmpty);
        expect(suggestions.first, contains('تست'));
      });
    });
  });
}
