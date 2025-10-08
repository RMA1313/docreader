import '../models/document.dart';
import 'add_document.dart';

/// Updates an existing document.
class EditDocument {
  final DocumentRepository repository;
  const EditDocument(this.repository);

  Future<void> call(Document document) => repository.update(document);
} 