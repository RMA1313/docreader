import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/hive_document_repository.dart';
import '../../domain/models/document.dart';

// Repository provider
final documentRepositoryProvider = Provider<DocumentRepository>((ref) {
  return HiveDocumentRepository();
});

// Documents list provider
final documentsProvider =
    StateNotifierProvider<DocumentsNotifier, AsyncValue<List<Document>>>((ref) {
  return DocumentsNotifier(ref)..load();
});

class DocumentsNotifier extends StateNotifier<AsyncValue<List<Document>>> {
  final Ref ref;
  DocumentsNotifier(this.ref) : super(const AsyncValue.loading());

  Future<void> load() async {
    state = const AsyncValue.loading();
    try {
      final repo = ref.read(documentRepositoryProvider);
      final all = await repo.getAll();
      state = AsyncValue.data(all);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> add(Document document) async {
    try {
      final repo = ref.read(documentRepositoryProvider);
      await repo.add(document);
      await load();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> update(Document document) async {
    try {
      final repo = ref.read(documentRepositoryProvider);
      await repo.update(document);
      await load();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> remove(int id) async {
    try {
      final repo = ref.read(documentRepositoryProvider);
      await repo.delete(id);
      await load();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> removeAll() async {
    try {
      final repo = ref.read(documentRepositoryProvider);
      final all = await repo.getAll();
      for (final d in all) {
        if (d.id != null) {
          await repo.delete(d.id!);
        }
      }
      await load();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}
