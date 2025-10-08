import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../../domain/models/occurrence.dart';

/// Bookmark model
@HiveType(typeId: 2)
class Bookmark {
  @HiveField(0)
  final int id;
  @HiveField(1)
  final int documentId;
  @HiveField(2)
  final String documentTitle;
  @HiveField(3)
  final String searchQuery;
  @HiveField(4)
  final String snippet;
  @HiveField(5)
  final int position;
  @HiveField(6)
  final int createdAtMs;
  @HiveField(7)
  final String? notes;

  const Bookmark({
    required this.id,
    required this.documentId,
    required this.documentTitle,
    required this.searchQuery,
    required this.snippet,
    required this.position,
    required this.createdAtMs,
    this.notes,
  });

  Bookmark copyWith({
    int? id,
    int? documentId,
    String? documentTitle,
    String? searchQuery,
    String? snippet,
    int? position,
    int? createdAtMs,
    String? notes,
  }) {
    return Bookmark(
      id: id ?? this.id,
      documentId: documentId ?? this.documentId,
      documentTitle: documentTitle ?? this.documentTitle,
      searchQuery: searchQuery ?? this.searchQuery,
      snippet: snippet ?? this.snippet,
      position: position ?? this.position,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      notes: notes ?? this.notes,
    );
  }

  /// Create bookmark from occurrence
  factory Bookmark.fromOccurrence(Occurrence occurrence, String searchQuery) {
    return Bookmark(
      id: DateTime.now().millisecondsSinceEpoch,
      documentId: occurrence.documentId,
      documentTitle: occurrence.documentTitle,
      searchQuery: searchQuery,
      snippet: occurrence.snippet,
      position: occurrence.position,
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
    );
  }

  @override
  String toString() {
    return 'Bookmark(id: $id, documentId: $documentId, query: $searchQuery)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Bookmark &&
        other.id == id &&
        other.documentId == documentId &&
        other.position == position;
  }

  @override
  int get hashCode {
    return id.hashCode ^ documentId.hashCode ^ position.hashCode;
  }
}

/// Manual Hive adapter for Bookmark to avoid code generation
class BookmarkAdapter extends TypeAdapter<Bookmark> {
  @override
  final int typeId = 2;

  @override
  Bookmark read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};
    for (int i = 0; i < numOfFields; i++) {
      fields[reader.readByte()] = reader.read();
    }
    return Bookmark(
      id: fields[0] as int,
      documentId: fields[1] as int,
      documentTitle: fields[2] as String,
      searchQuery: fields[3] as String,
      snippet: fields[4] as String,
      position: fields[5] as int,
      createdAtMs: fields[6] as int,
      notes: fields[7] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, Bookmark obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.documentId)
      ..writeByte(2)
      ..write(obj.documentTitle)
      ..writeByte(3)
      ..write(obj.searchQuery)
      ..writeByte(4)
      ..write(obj.snippet)
      ..writeByte(5)
      ..write(obj.position)
      ..writeByte(6)
      ..write(obj.createdAtMs)
      ..writeByte(7)
      ..write(obj.notes);
  }
}

/// Bookmark repository
abstract class BookmarkRepository {
  Future<int> add(Bookmark bookmark);
  Future<void> update(Bookmark bookmark);
  Future<void> delete(int id);
  Future<Bookmark?> getById(int id);
  Future<List<Bookmark>> getAll();
  Future<List<Bookmark>> getByDocumentId(int documentId);
  Future<List<Bookmark>> getBySearchQuery(String query);
}

/// Hive bookmark repository
class HiveBookmarkRepository implements BookmarkRepository {
  static const String boxName = 'bookmarks';

  Future<Box<Bookmark>> get _box async => Hive.openBox<Bookmark>(boxName);

  @override
  Future<int> add(Bookmark bookmark) async {
    final box = await _box;
    final maxId = box.values.fold<int>(0, (m, b) => b.id > m ? b.id : m);
    final id = maxId + 1;
    final newBookmark = bookmark.copyWith(id: id);
    await box.put(id, newBookmark);
    return id;
  }

  @override
  Future<void> update(Bookmark bookmark) async {
    final box = await _box;
    await box.put(bookmark.id, bookmark);
  }

  @override
  Future<void> delete(int id) async {
    final box = await _box;
    await box.delete(id);
  }

  @override
  Future<Bookmark?> getById(int id) async {
    final box = await _box;
    return box.get(id);
  }

  @override
  Future<List<Bookmark>> getAll() async {
    final box = await _box;
    final list = box.values.toList();
    list.sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));
    return list;
  }

  @override
  Future<List<Bookmark>> getByDocumentId(int documentId) async {
    final box = await _box;
    return box.values.where((b) => b.documentId == documentId).toList();
  }

  @override
  Future<List<Bookmark>> getBySearchQuery(String query) async {
    final box = await _box;
    return box.values
        .where((b) => b.searchQuery.toLowerCase().contains(query.toLowerCase()))
        .toList();
  }
}

/// Bookmark repository provider
final bookmarkRepositoryProvider = Provider<BookmarkRepository>((ref) {
  return HiveBookmarkRepository();
});

/// Bookmarks provider
final bookmarksProvider =
    StateNotifierProvider<BookmarksNotifier, AsyncValue<List<Bookmark>>>((ref) {
  return BookmarksNotifier(ref)..load();
});

class BookmarksNotifier extends StateNotifier<AsyncValue<List<Bookmark>>> {
  final Ref ref;

  BookmarksNotifier(this.ref) : super(const AsyncValue.loading());

  Future<void> load() async {
    state = const AsyncValue.loading();
    try {
      final repo = ref.read(bookmarkRepositoryProvider);
      final bookmarks = await repo.getAll();
      state = AsyncValue.data(bookmarks);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> add(Bookmark bookmark) async {
    try {
      final repo = ref.read(bookmarkRepositoryProvider);
      await repo.add(bookmark);
      await load();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> update(Bookmark bookmark) async {
    try {
      final repo = ref.read(bookmarkRepositoryProvider);
      await repo.update(bookmark);
      await load();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> delete(int id) async {
    try {
      final repo = ref.read(bookmarkRepositoryProvider);
      await repo.delete(id);
      await load();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> addFromOccurrence(
      Occurrence occurrence, String searchQuery) async {
    final bookmark = Bookmark.fromOccurrence(occurrence, searchQuery);
    await add(bookmark);
  }

  Future<bool> isBookmarked(int documentId, int position) async {
    final repo = ref.read(bookmarkRepositoryProvider);
    final bookmarks = await repo.getByDocumentId(documentId);
    return bookmarks.any((b) => b.position == position);
  }
}
