import 'add_document.dart';

/// Deletes a document by id.
class DeleteDocument {
  final DocumentRepository repository;
  const DeleteDocument(this.repository);

  Future<void> call(int id) => repository.delete(id);
} 