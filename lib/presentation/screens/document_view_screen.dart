import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/document.dart';
import '../providers/search_provider.dart';
import '../providers/document_provider.dart';
import '../../services/export_service.dart';

class DocumentViewScreen extends ConsumerStatefulWidget {
  final Document document;
  final String? searchQuery;
  final int? scrollToPosition;

  const DocumentViewScreen({
    super.key,
    required this.document,
    this.searchQuery,
    this.scrollToPosition,
  });

  @override
  ConsumerState<DocumentViewScreen> createState() => _DocumentViewScreenState();
}

class _DocumentViewScreenState extends ConsumerState<DocumentViewScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _showSearchBar = false;
  String _searchQuery = '';
  List<Map<String, int>> _currentHighlights = [];

  @override
  void initState() {
    super.initState();
    _searchQuery = widget.searchQuery ?? '';
    if (widget.scrollToPosition != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToPosition(widget.scrollToPosition!);
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToPosition(int position) {
    if (_scrollController.hasClients) {
      // Calculate approximate scroll position based on character position
      final scrollPosition = (position / widget.document.content.length) *
          _scrollController.position.maxScrollExtent;
      _scrollController.animateTo(
        scrollPosition.clamp(0.0, _scrollController.position.maxScrollExtent),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final searchQuery = ref.watch(searchQueryProvider);
    final searchWithHighlights = ref.watch(searchWithHighlightsProvider);
    final wordCounts = ref.watch(wordRepetitionCountsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.document.title),
        actions: [
          IconButton(
            icon: Icon(_showSearchBar ? Icons.close : Icons.search),
            onPressed: () => setState(() => _showSearchBar = !_showSearchBar),
            tooltip: _showSearchBar ? 'بستن جستجو' : 'جستجو در سند',
          ),
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () => _shareDocument(),
            tooltip: 'اشتراک‌گذاری',
          ),
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: () => _exportDocument(),
            tooltip: 'صادر کردن',
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _showDeleteDialog(context, ref),
            tooltip: 'حذف سند',
          ),
        ],
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          children: [
            // Search bar
            if (_showSearchBar) _buildInDocumentSearchBar(),
            // Word repetition count for this document
            if (searchQuery.isNotEmpty && widget.document.id != null)
              _buildWordCountInfo(
                  context, searchQuery, wordCounts, widget.document.id!),
            // Document content
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.document.htmlContent != null &&
                        widget.document.htmlContent!.isNotEmpty)
                      Html(data: widget.document.htmlContent!)
                    else
                      _buildEnhancedContent(
                          context, searchQuery, searchWithHighlights),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInDocumentSearchBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
          ),
        ),
      ),
      child: TextField(
        textAlign: TextAlign.right,
        decoration: InputDecoration(
          hintText: 'جستجو در این سند...',
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    setState(() {
                      _searchQuery = '';
                      _currentHighlights = [];
                    });
                  },
                )
              : null,
        ),
        style: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 16,
        ),
        onChanged: (value) {
          setState(() {
            _searchQuery = value;
            _performInDocumentSearch(value);
          });
        },
      ),
    );
  }

  void _performInDocumentSearch(String query) {
    if (query.isEmpty) {
      setState(() {
        _currentHighlights = [];
      });
      return;
    }

    // Find matches in the document content
    final content = widget.document.content;
    final normalizedContent = content.toLowerCase();
    final normalizedQuery = query.toLowerCase();

    final highlights = <Map<String, int>>[];
    int startIndex = 0;

    while (true) {
      final index = normalizedContent.indexOf(normalizedQuery, startIndex);
      if (index == -1) break;

      highlights.add({
        'start': index,
        'end': index + query.length,
      });

      startIndex = index + 1;
    }

    setState(() {
      _currentHighlights = highlights;
    });
  }

  Widget _buildEnhancedContent(BuildContext context, String query,
      AsyncValue<Map<String, dynamic>> searchWithHighlights) {
    if (query.isEmpty && _searchQuery.isEmpty) {
      return _buildBeautifulText(context, widget.document.content);
    }

    // Use in-document search if active, otherwise use global search
    final highlights = _searchQuery.isNotEmpty
        ? _currentHighlights
        : _getGlobalHighlights(searchWithHighlights);

    if (highlights.isEmpty) {
      return _buildBeautifulText(context, widget.document.content);
    }

    return _buildRTLHighlightedText(
        context, widget.document.content, highlights);
  }

  List<Map<String, int>> _getGlobalHighlights(
      AsyncValue<Map<String, dynamic>> searchWithHighlights) {
    return searchWithHighlights.when(
      data: (data) {
        final highlights =
            data['highlights'] as Map<int, List<Map<String, int>>>;
        return widget.document.id != null
            ? highlights[widget.document.id!] ?? []
            : <Map<String, int>>[];
      },
      loading: () => <Map<String, int>>[],
      error: (_, __) => <Map<String, int>>[],
    );
  }

  Widget _buildBeautifulText(BuildContext context, String content) {
    // Split content into sections for page simulation
    final sections = _splitIntoSections(content);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: sections
            .map((section) => _buildTextSection(context, section))
            .toList(),
      ),
    );
  }

  List<String> _splitIntoSections(String content) {
    // Split by page dividers (---) or create sections for long text
    final sections = content.split('\n\n---\n\n');
    if (sections.length == 1 && content.length > 2000) {
      // For very long texts without page breaks, create artificial sections
      final words = content.split(' ');
      final sections = <String>[];
      const wordsPerSection = 200;

      for (int i = 0; i < words.length; i += wordsPerSection) {
        final end = (i + wordsPerSection < words.length)
            ? i + wordsPerSection
            : words.length;
        sections.add(words.sublist(i, end).join(' '));
      }
      return sections;
    }
    return sections;
  }

  Widget _buildTextSection(BuildContext context, String section) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Page divider for visual separation
          if (section != _splitIntoSections(widget.document.content).first)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    Theme.of(context)
                        .colorScheme
                        .outline
                        .withValues(alpha: 0.3),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          // Text content with enhanced styling
          SelectableText(
            section,
            textAlign: TextAlign.justify,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 16,
              height: 1.6,
              letterSpacing: 0.5,
              color: Theme.of(context).colorScheme.onSurface,
              shadows: [
                Shadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 1,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            textWidthBasis: TextWidthBasis.longestLine,
          ),
        ],
      ),
    );
  }

  /// Enhanced RTL-aware highlighting with proper text direction handling
  Widget _buildRTLHighlightedText(
      BuildContext context, String content, List<Map<String, int>> highlights) {
    if (highlights.isEmpty) {
      return _buildBeautifulText(context, content);
    }

    // Sort highlights by start position
    final sortedHighlights = List<Map<String, int>>.from(highlights)
      ..sort((a, b) => a['start']!.compareTo(b['start']!));

    // Merge overlapping highlights
    final mergedHighlights = _mergeOverlappingHighlights(sortedHighlights);

    final textSpans = <TextSpan>[];
    int lastIndex = 0;

    for (final highlight in mergedHighlights) {
      final start = highlight['start']!;
      final end = highlight['end']!;

      // Validate highlight positions
      if (start < 0 || end > content.length || start >= end) continue;

      // Add text before highlight
      if (start > lastIndex) {
        final beforeText = content.substring(lastIndex, start);
        textSpans.add(TextSpan(
          text: beforeText,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 16,
            height: 1.6,
            letterSpacing: 0.5,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ));
      }

      // Add highlighted text with enhanced RTL styling
      final highlightText = content.substring(start, end);
      textSpans.add(TextSpan(
        text: highlightText,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 16,
          height: 1.6,
          letterSpacing: 0.5,
          color: Colors.black,
          backgroundColor: Colors.yellow.withValues(alpha: 0.8),
          fontWeight: FontWeight.w700,
          decoration: TextDecoration.none,
          // Enhanced RTL properties
          shadows: [
            Shadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 1,
              offset: const Offset(0, 1),
            ),
          ],
        ),
      ));

      lastIndex = end;
    }

    // Add remaining text
    if (lastIndex < content.length) {
      final remainingText = content.substring(lastIndex);
      textSpans.add(TextSpan(
        text: remainingText,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 16,
          height: 1.6,
          letterSpacing: 0.5,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ));
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: RichText(
          textAlign: TextAlign.justify,
          text: TextSpan(children: textSpans),
          textDirection: TextDirection.rtl,
          // Additional RTL properties for better rendering
          overflow: TextOverflow.visible,
        ),
      ),
    );
  }

  /// Merge overlapping highlights to prevent rendering issues
  List<Map<String, int>> _mergeOverlappingHighlights(
      List<Map<String, int>> highlights) {
    if (highlights.isEmpty) return [];

    final merged = <Map<String, int>>[];
    var current = highlights.first;

    for (int i = 1; i < highlights.length; i++) {
      final next = highlights[i];

      // If highlights overlap or are adjacent, merge them
      if (next['start']! <= current['end']!) {
        current = {
          'start': current['start']!,
          'end':
              [current['end']!, next['end']!].reduce((a, b) => a > b ? a : b),
        };
      } else {
        merged.add(current);
        current = next;
      }
    }

    merged.add(current);
    return merged;
  }

  Widget _buildWordCountInfo(BuildContext context, String query,
      AsyncValue<Map<String, int>> wordCounts, int documentId) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .secondaryContainer
            .withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.3),
        ),
      ),
      child: wordCounts.when(
        data: (counts) {
          final count = counts[documentId.toString()] ?? 0;
          if (count == 0) {
            return const SizedBox.shrink();
          }

          return Row(
            children: [
              Icon(
                Icons.search,
                color: Theme.of(context).colorScheme.secondary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'کلمه \'$query\' در این سند $count بار تکرار شده است',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontFamily: 'Vazirmatn',
                        color:
                            Theme.of(context).colorScheme.onSecondaryContainer,
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ),
            ],
          );
        },
        loading: () => const SizedBox(
          height: 20,
          width: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        error: (_, __) => const SizedBox.shrink(),
      ),
    );
  }

  void _shareDocument() async {
    try {
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      // Export document to PDF
      final file = await ExportService.exportDocumentToPDF(
        widget.document,
        searchQuery: widget.searchQuery,
      );

      // Close loading dialog
      if (mounted) Navigator.of(context).pop();

      // Share the file
      await ExportService.shareFile(
        file,
        text: 'سند: ${widget.document.title}',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('سند با موفقیت اشتراک‌گذاری شد'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطا در اشتراک‌گذاری: $e'),
          ),
        );
      }
    }
  }

  void _exportDocument() async {
    try {
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      // Export document to PDF
      final file = await ExportService.exportDocumentToPDF(
        widget.document,
        searchQuery: widget.searchQuery,
      );

      // Close loading dialog
      if (mounted) Navigator.of(context).pop();

      // Share the file
      await ExportService.shareFile(
        file,
        text: 'سند صادر شده: ${widget.document.title}',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('سند با موفقیت صادر شد'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطا در صادر کردن: $e'),
          ),
        );
      }
    }
  }

  void _showDeleteDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف سند'),
        content:
            const Text('آیا مطمئن هستید که می‌خواهید این سند را حذف کنید؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('لغو'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              if (widget.document.id != null) {
                await ref
                    .read(documentsProvider.notifier)
                    .remove(widget.document.id!);
                if (context.mounted) {
                  Navigator.of(context).pop(); // Go back to home screen
                }
              }
            },
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
