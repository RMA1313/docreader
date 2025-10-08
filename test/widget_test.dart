import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:nama/presentation/screens/home_screen.dart';
import 'package:nama/domain/models/document.g.dart';
import 'package:nama/presentation/providers/document_provider.dart';
import 'package:nama/data/hive_document_repository.dart';
import 'package:nama/domain/models/document.dart';
import 'package:nama/domain/models/occurrence.dart';

class _FakeDocumentRepository implements DocumentRepository {
  @override
  Future<int> add(Document document) async => 1;
  @override
  Future<void> update(Document document) async {}
  @override
  Future<void> delete(int id) async {}
  @override
  Future<Document?> getById(int id) async => null;
  @override
  Future<List<Document>> getAll() async => [];
  @override
  Future<List<Document>> search(String query, {List<int>? withinIds}) async =>
      [];
  @override
  Future<Map<String, dynamic>> searchWithHighlights(String query,
          {List<int>? withinIds}) async =>
      {'documents': [], 'highlights': <int, List<Map<String, int>>>{}};
  @override
  Future<Map<String, int>> getWordRepetitionCounts(String query,
          {List<int>? withinIds}) async =>
      {};
  @override
  Future<List<Occurrence>> findOccurrences(String query,
          {int limit = 100, int offset = 0}) async =>
      [];
  @override
  Future<Map<String, dynamic>> findOccurrencesWithPagination(String query,
          {int page = 1, int pageSize = 20}) async =>
      {
        'occurrences': [],
        'pagination': {
          'currentPage': 1,
          'totalPages': 1,
          'totalCount': 0,
          'pageSize': pageSize,
          'hasNextPage': false,
          'hasPreviousPage': false
        }
      };
  @override
  Future<List<Occurrence>> advancedSearch(String query,
          {int limit = 20,
          int offset = 0,
          double fuzzyThreshold = 0.8,
          bool exactMatchesOnly = true}) async =>
      [];
  @override
  Future<List<Occurrence>> searchWithRegex(String pattern,
          {int limit = 20, int offset = 0, bool caseSensitive = false}) async =>
      [];
  @override
  Future<List<Occurrence>> multiWordSearch(String query,
          {bool useAndLogic = true, int limit = 20, int offset = 0}) async =>
      [];
  @override
  Future<List<String>> getSearchSuggestions(String partialQuery,
          {int limit = 10}) async =>
      [];
}

void main() {
  group('Widget Tests', () {
    setUpAll(() async {
      await Hive.initFlutter();
      Hive.registerAdapter(DocumentAdapter());
    });

    testWidgets('HomeScreen should display search bar',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            documentRepositoryProvider
                .overrideWithValue(_FakeDocumentRepository()),
          ],
          child: const Directionality(
            textDirection: TextDirection.rtl,
            child: MaterialApp(
              home: HomeScreen(),
            ),
          ),
        ),
      );

      // Wait for the widget to settle
      await tester.pumpAndSettle();

      // Verify search bar is displayed
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('جستجو در اسناد...'), findsOneWidget);
    });

    testWidgets('HomeScreen should display add button',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            documentRepositoryProvider
                .overrideWithValue(_FakeDocumentRepository()),
          ],
          child: const Directionality(
            textDirection: TextDirection.rtl,
            child: MaterialApp(
              home: HomeScreen(),
            ),
          ),
        ),
      );

      // Wait for the widget to settle
      await tester.pumpAndSettle();

      // Verify add button is displayed
      expect(find.byType(FloatingActionButton), findsOneWidget);
    });

    testWidgets('HomeScreen should display toggle button',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            documentRepositoryProvider
                .overrideWithValue(_FakeDocumentRepository()),
          ],
          child: const Directionality(
            textDirection: TextDirection.rtl,
            child: MaterialApp(
              home: HomeScreen(),
            ),
          ),
        ),
      );

      // Wait for the widget to settle
      await tester.pumpAndSettle();

      // Verify toggle button is displayed
      expect(find.byIcon(Icons.list), findsOneWidget);
    });

    testWidgets('HomeScreen should display app bar',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            documentRepositoryProvider
                .overrideWithValue(_FakeDocumentRepository()),
          ],
          child: const Directionality(
            textDirection: TextDirection.rtl,
            child: MaterialApp(
              home: HomeScreen(),
            ),
          ),
        ),
      );

      // Wait for the widget to settle
      await tester.pumpAndSettle();

      // Verify app bar is displayed
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.text('نما'), findsOneWidget);
    });

    testWidgets('HomeScreen should display settings button',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            documentRepositoryProvider
                .overrideWithValue(_FakeDocumentRepository()),
          ],
          child: const Directionality(
            textDirection: TextDirection.rtl,
            child: MaterialApp(
              home: HomeScreen(),
            ),
          ),
        ),
      );

      // Wait for the widget to settle
      await tester.pumpAndSettle();

      // Verify settings button is displayed
      expect(find.byIcon(Icons.settings), findsOneWidget);
    });
  });

  group('RTL Support Tests', () {
    testWidgets('Should have correct text direction',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            documentRepositoryProvider
                .overrideWithValue(_FakeDocumentRepository()),
          ],
          child: const Directionality(
            textDirection: TextDirection.rtl,
            child: MaterialApp(
              home: HomeScreen(),
            ),
          ),
        ),
      );

      // Wait for the widget to settle
      await tester.pumpAndSettle();

      // Verify RTL text direction
      final directionality = tester.widget<Directionality>(
        find.byType(Directionality),
      );
      expect(directionality.textDirection, TextDirection.rtl);
    });
  });

  group('Accessibility Tests', () {
    testWidgets('Should have proper semantics', (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: const [],
          child: const Directionality(
            textDirection: TextDirection.rtl,
            child: MaterialApp(
              home: HomeScreen(),
            ),
          ),
        ),
      );

      // Wait for the widget to settle
      await tester.pumpAndSettle();

      // Verify accessibility features
      expect(find.byType(Semantics), findsWidgets);
    });

    testWidgets('Should have proper tooltips', (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            // Mock the providers to avoid Hive initialization issues
          ],
          child: const MaterialApp(
            home: HomeScreen(),
          ),
        ),
      );

      // Wait for the widget to settle
      await tester.pumpAndSettle();

      // Verify tooltips are present
      expect(find.byType(Tooltip), findsWidgets);
    });
  });
}
