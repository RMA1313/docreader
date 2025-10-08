import '../models/document.dart';

/// Contract for document persistence operations used by use cases.
abstract class DocumentRepository {
  Future<int> add(Document document);
  Future<void> update(Document document);
  Future<void> delete(int id);
  Future<Document?> getById(int id);
  Future<List<Document>> getAll();
  Future<List<Document>> search(String query, {List<int>? withinIds});
}

/// Adds a new document to the repository.
class AddDocument {
  final DocumentRepository repository;
  const AddDocument(this.repository);

  Future<int> call(Document document) => repository.add(document);
} 