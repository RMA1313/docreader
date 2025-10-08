import 'document.dart';

class SearchResult extends Document {
  final double relevanceScore;

  const SearchResult({
    required this.relevanceScore,
    super.id,
    required super.title,
    required super.content,
    super.htmlContent,
    super.folder,
    super.tags,
    required super.createdAtMs,
    required super.updatedAtMs,
    super.type,
  });

  SearchResult withScore(double score) {
    return SearchResult(
      relevanceScore: score,
      id: id,
      title: title,
      content: content,
      htmlContent: htmlContent,
      folder: folder,
      tags: tags,
      createdAtMs: createdAtMs,
      updatedAtMs: updatedAtMs,
      type: type,
    );
  }
}
