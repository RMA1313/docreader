class Occurrence {
  final int documentId;
  final String documentTitle;
  final String snippet;
  final int position;
  final int pageNumber;
  final int paragraphNumber;
  final int totalMatchesInDocument;
  final double relevanceScore;
  final String matchedText;
  final int startIndex;
  final int endIndex;

  const Occurrence({
    required this.documentId,
    required this.documentTitle,
    required this.snippet,
    required this.position,
    required this.pageNumber,
    required this.paragraphNumber,
    required this.totalMatchesInDocument,
    required this.relevanceScore,
    required this.matchedText,
    required this.startIndex,
    required this.endIndex,
  });

  /// Create occurrence from search match
  factory Occurrence.fromMatch({
    required int documentId,
    required String documentTitle,
    required String fullContent,
    required String query,
    required int matchStart,
    required int matchEnd,
    required int totalMatchesInDocument,
    required double relevanceScore,
    int snippetLength = 50,
  }) {
    // Calculate page and paragraph numbers
    final contentBeforeMatch = fullContent.substring(0, matchStart);
    final pageNumber = _calculatePageNumber(contentBeforeMatch);
    final paragraphNumber = _calculateParagraphNumber(contentBeforeMatch);

    // Create snippet with context
    final snippetStart =
        (matchStart - snippetLength).clamp(0, fullContent.length);
    final snippetEnd = (matchEnd + snippetLength).clamp(0, fullContent.length);
    final snippet = fullContent.substring(snippetStart, snippetEnd);

    // Get matched text
    final matchedText = fullContent.substring(matchStart, matchEnd);

    return Occurrence(
      documentId: documentId,
      documentTitle: documentTitle,
      snippet: snippet,
      position: matchStart,
      pageNumber: pageNumber,
      paragraphNumber: paragraphNumber,
      totalMatchesInDocument: totalMatchesInDocument,
      relevanceScore: relevanceScore,
      matchedText: matchedText,
      startIndex: matchStart - snippetStart,
      endIndex: matchEnd - snippetStart,
    );
  }

  /// Calculate page number based on content position
  static int _calculatePageNumber(String contentBeforeMatch) {
    // Count page dividers (---) before the match
    final pageDividers = contentBeforeMatch.split('\n\n---\n\n').length - 1;
    return pageDividers + 1;
  }

  /// Calculate paragraph number based on content position
  static int _calculateParagraphNumber(String contentBeforeMatch) {
    // Count double line breaks (paragraphs) before the match
    final paragraphs = contentBeforeMatch.split('\n\n').length - 1;
    return paragraphs + 1;
  }

  /// Get formatted position string
  String get formattedPosition {
    return 'صفحه $pageNumber، پاراگراف $paragraphNumber';
  }

  /// Get formatted repetition count
  String get formattedRepetition {
    return '$totalMatchesInDocument بار در این سند';
  }

  @override
  String toString() {
    return 'Occurrence(documentId: $documentId, position: $position, relevance: $relevanceScore)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Occurrence &&
        other.documentId == documentId &&
        other.position == position &&
        other.matchedText == matchedText;
  }

  @override
  int get hashCode {
    return documentId.hashCode ^ position.hashCode ^ matchedText.hashCode;
  }
}
