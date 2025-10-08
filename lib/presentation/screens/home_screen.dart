import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nama/domain/models/document.dart';
import 'package:nama/domain/models/occurrence.dart';
import '../providers/document_provider.dart';
import '../providers/search_provider.dart';
import '../providers/occurrences_provider.dart' as occurrences;
import '../providers/voice_search_provider.dart';
import '../providers/bookmark_provider.dart';
import 'add_edit_document_screen.dart';
import 'document_view_screen.dart';
import 'settings_screen.dart';
import 'bookmarks_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with TickerProviderStateMixin {
  bool _showDocumentList = false;
  late AnimationController _listAnimationController;
  late AnimationController _fabAnimationController;
  late Animation<double> _listAnimation;
  late Animation<double> _fabAnimation;

  // Voice search
  bool _isListening = false;
  bool _speechEnabled = false;

  @override
  void initState() {
    super.initState();
    _listAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fabAnimationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    _listAnimation = CurvedAnimation(
      parent: _listAnimationController,
      curve: Curves.easeInOut,
    );
    _fabAnimation = CurvedAnimation(
      parent: _fabAnimationController,
      curve: Curves.elasticOut,
    );

    _initSpeech();
  }

  @override
  void dispose() {
    _listAnimationController.dispose();
    _fabAnimationController.dispose();
    super.dispose();
  }

  void _initSpeech() async {
    // Initialize voice search
    final voiceState = ref.read(voiceSearchProvider);
    _speechEnabled = voiceState.isAvailable && voiceState.hasPermission;
    setState(() {});
  }

  void _startListening() async {
    final voiceNotifier = ref.read(voiceSearchProvider.notifier);
    await voiceNotifier.startListening();

    // Listen to voice search state changes
    ref.listen(voiceSearchProvider, (previous, next) {
      if (next.recognizedText.isNotEmpty &&
          next.recognizedText != previous?.recognizedText) {
        // Update search query with recognized text
        ref.read(searchQueryProvider.notifier).state = next.recognizedText;
        ref
            .read(searchResultsProvider.notifier)
            .updateQuery(next.recognizedText);
        ref
            .read(searchWithHighlightsProvider.notifier)
            .updateQuery(next.recognizedText);
        ref
            .read(wordRepetitionCountsProvider.notifier)
            .updateQuery(next.recognizedText);
        ref
            .read(occurrences.occurrencesProvider.notifier)
            .updateQuery(next.recognizedText);
        ref
            .read(occurrences.occurrencesPaginationProvider.notifier)
            .updateQuery(next.recognizedText);
      }

      setState(() {
        _isListening = next.isListening;
      });
    });
  }

  void _stopListening() async {
    final voiceNotifier = ref.read(voiceSearchProvider.notifier);
    await voiceNotifier.stopListening();
    setState(() {
      _isListening = false;
    });
  }

  void _toggleDocumentList() {
    setState(() {
      _showDocumentList = !_showDocumentList;
    });

    if (_showDocumentList) {
      _listAnimationController.forward();
      _fabAnimationController.forward();
    } else {
      _listAnimationController.reverse();
      _fabAnimationController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final docs = ref.watch(documentsProvider);
    final results = ref.watch(searchResultsProvider);
    final resultCount = ref.watch(searchResultCountProvider);
    final query = ref.watch(searchQueryProvider);
    final wordCounts = ref.watch(wordRepetitionCountsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('نما'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
            tooltip: 'تنظیمات',
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Beautiful centered search bar with toggle button
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                children: [
                  Expanded(
                    child: _BeautifulSearchBar(
                      onVoiceSearch:
                          _isListening ? _stopListening : _startListening,
                      isListening: _isListening,
                      speechEnabled: _speechEnabled,
                    ),
                  ),
                  const SizedBox(width: 12),
                  _AnimatedToggleButton(
                    isActive: _showDocumentList,
                    onPressed: _toggleDocumentList,
                  ),
                ],
              ),
            ),
            // Search result count and word repetition info
            if (query.isNotEmpty)
              _SearchInfoWidget(
                resultCount: resultCount,
                query: query,
                wordCounts: wordCounts,
              ),
            // Document list with animation
            Expanded(
              child: AnimatedBuilder(
                animation: _listAnimation,
                builder: (context, child) {
                  return FadeTransition(
                    opacity: _listAnimation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.3),
                        end: Offset.zero,
                      ).animate(_listAnimation),
                      child: _buildDocumentList(ref, docs, results),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: ScaleTransition(
        scale: _fabAnimation,
        child: _AnimatedFab(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AddEditDocumentScreen()),
          ),
        ),
      ),
    );
  }

  Widget _buildDocumentList(WidgetRef ref, AsyncValue<List<Document>> docs,
      AsyncValue<List<Document>> results) {
    // Check if we should show occurrences or regular documents
    final query = ref.watch(searchQueryProvider);

    if (query.isNotEmpty) {
      // Show occurrences for search results
      final occurrencesData = ref.watch(occurrences.occurrencesProvider);
      return occurrencesData.when(
        data: (occurrenceList) {
          if (occurrenceList.isEmpty) {
            return const _EmptySearchResultsWidget();
          }
          return _OccurrencesListView(
            occurrences: occurrenceList,
            onOccurrenceTap: (occurrence) =>
                _navigateToDocument(context, occurrence),
            onBookmark: (occurrence) =>
                _bookmarkOccurrence(context, occurrence),
          );
        },
        loading: () => const _ShimmerLoadingWidget(),
        error: (e, _) => Center(child: Text('Error: $e')),
      );
    } else {
      // Show regular document list
      return results.when(
        data: (list) {
          final show = list.isNotEmpty ? list : (docs.value ?? []);
          if (show.isEmpty) {
            return const _EmptyStateWidget();
          }
          return _ShimmerListView(
            itemCount: show.length,
            itemBuilder: (context, i) {
              final d = show[i];
              return _DocumentTile(
                document: d,
                onDelete: () => _showDeleteDialog(context, ref, d),
              );
            },
          );
        },
        loading: () => const _ShimmerLoadingWidget(),
        error: (e, _) => Center(child: Text('Error: $e')),
      );
    }
  }

  void _navigateToDocument(BuildContext context, Occurrence occurrence) async {
    final doc = await ref
        .read(documentRepositoryProvider)
        .getById(occurrence.documentId);
    if (doc != null && context.mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => DocumentViewScreen(
            document: doc,
            searchQuery: occurrence.matchedText,
            scrollToPosition: occurrence.position,
          ),
        ),
      );
    }
  }

  void _bookmarkOccurrence(BuildContext context, Occurrence occurrence) async {
    final query = ref.read(searchQueryProvider);
    await ref
        .read(bookmarksProvider.notifier)
        .addFromOccurrence(occurrence, query);

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'نشانک اضافه شد',
            style: TextStyle(fontFamily: 'Vazirmatn'),
          ),
          action: SnackBarAction(
            label: 'مشاهده',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const BookmarksScreen()),
            ),
          ),
        ),
      );
    }
  }

  void _showDeleteDialog(
      BuildContext context, WidgetRef ref, Document document) {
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
              if (document.id != null) {
                await ref.read(documentsProvider.notifier).remove(document.id!);
                // Update search results if needed
                final query = ref.read(searchQueryProvider);
                if (query.isNotEmpty) {
                  ref.read(searchResultsProvider.notifier).updateQuery(query);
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

class _EmptySearchResultsWidget extends StatelessWidget {
  const _EmptySearchResultsWidget();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off,
            size: 64,
            color: Theme.of(context)
                .colorScheme
                .onSurfaceVariant
                .withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            'هیچ نتیجه‌ای یافت نشد',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontFamily: 'Vazirmatn',
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'کلمات کلیدی مختلفی را امتحان کنید',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontFamily: 'Vazirmatn',
                  color: Theme.of(context)
                      .colorScheme
                      .onSurfaceVariant
                      .withValues(alpha: 0.7),
                ),
          ),
        ],
      ),
    );
  }
}

class _OccurrencesListView extends StatelessWidget {
  final List<Occurrence> occurrences;
  final Function(Occurrence) onOccurrenceTap;
  final Function(Occurrence)? onBookmark;

  const _OccurrencesListView({
    required this.occurrences,
    required this.onOccurrenceTap,
    this.onBookmark,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: occurrences.length,
      itemBuilder: (context, index) {
        final occurrence = occurrences[index];
        return TweenAnimationBuilder<double>(
          duration: Duration(milliseconds: 300 + (index * 100)),
          tween: Tween(begin: 0.0, end: 1.0),
          builder: (context, value, child) {
            return Transform.translate(
              offset: Offset(0, 20 * (1 - value)),
              child: Opacity(
                opacity: value,
                child: child,
              ),
            );
          },
          child: _OccurrenceTile(
            occurrence: occurrence,
            onTap: () => onOccurrenceTap(occurrence),
            onBookmark: onBookmark,
          ),
        );
      },
    );
  }
}

class _OccurrenceTile extends StatelessWidget {
  final Occurrence occurrence;
  final VoidCallback onTap;
  final Function(Occurrence)? onBookmark;

  const _OccurrenceTile({
    required this.occurrence,
    required this.onTap,
    this.onBookmark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Document title and position
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        occurrence.documentTitle,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontFamily: 'Vazirmatn',
                                  fontWeight: FontWeight.w600,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        occurrence.formattedPosition,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontFamily: 'Vazirmatn',
                              color: Theme.of(context)
                                  .colorScheme
                                  .onPrimaryContainer,
                              fontSize: 12,
                            ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Snippet with highlighted match
                _buildSnippet(context),
                const SizedBox(height: 8),
                // Repetition count
                Row(
                  children: [
                    Icon(
                      Icons.repeat,
                      size: 16,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      occurrence.formattedRepetition,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontFamily: 'Vazirmatn',
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                    const Spacer(),
                    // Bookmark button
                    IconButton(
                      icon: Icon(
                        Icons.bookmark_border,
                        size: 20,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      onPressed: () => onBookmark?.call(occurrence),
                      tooltip: 'افزودن به نشانک‌ها',
                    ),
                    const SizedBox(width: 8),
                    // Relevance score indicator
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: _getRelevanceColor(
                            context, occurrence.relevanceScore),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${(occurrence.relevanceScore * 100).toInt()}%',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontFamily: 'Vazirmatn',
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSnippet(BuildContext context) {
    final snippet = occurrence.snippet;
    final matchStart = occurrence.startIndex;
    final matchEnd = occurrence.endIndex;

    if (matchStart < 0 || matchEnd > snippet.length || matchStart >= matchEnd) {
      return Text(
        snippet,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontFamily: 'Vazirmatn',
              height: 1.5,
              color: Theme.of(context).colorScheme.onSurface,
            ),
      );
    }

    final beforeMatch = snippet.substring(0, matchStart);
    final match = snippet.substring(matchStart, matchEnd);
    final afterMatch = snippet.substring(matchEnd);

    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: beforeMatch,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontFamily: 'Vazirmatn',
                  height: 1.5,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
          ),
          TextSpan(
            text: match,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontFamily: 'Vazirmatn',
                  height: 1.5,
                  color: Colors.black,
                  backgroundColor: Colors.yellow.withValues(alpha: 0.7),
                  fontWeight: FontWeight.w600,
                ),
          ),
          TextSpan(
            text: afterMatch,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontFamily: 'Vazirmatn',
                  height: 1.5,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
          ),
        ],
      ),
    );
  }

  Color _getRelevanceColor(BuildContext context, double score) {
    if (score >= 0.8) return Colors.green;
    if (score >= 0.6) return Colors.orange;
    return Colors.red;
  }
}

class _AnimatedToggleButton extends StatelessWidget {
  final bool isActive;
  final VoidCallback onPressed;

  const _AnimatedToggleButton({
    required this.isActive,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: isActive
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onPressed,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Icon(
              isActive ? Icons.close : Icons.list,
              key: ValueKey(isActive),
              color: isActive
                  ? Theme.of(context).colorScheme.onPrimary
                  : Theme.of(context).colorScheme.primary,
              size: 24,
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedFab extends StatefulWidget {
  final VoidCallback onPressed;

  const _AnimatedFab({required this.onPressed});

  @override
  State<_AnimatedFab> createState() => _AnimatedFabState();
}

class _AnimatedFabState extends State<_AnimatedFab>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.9,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        widget.onPressed();
      },
      onTapCancel: () => _controller.reverse(),
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Theme.of(context)
                    .colorScheme
                    .primary
                    .withValues(alpha: 0.3),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Icon(
            Icons.add,
            color: Colors.white,
            size: 28,
          ),
        ),
      ),
    );
  }
}

class _EmptyStateWidget extends StatelessWidget {
  const _EmptyStateWidget();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.description_outlined,
            size: 64,
            color: Theme.of(context)
                .colorScheme
                .onSurfaceVariant
                .withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            'هنوز سندی وجود ندارد',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontFamily: 'Vazirmatn',
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'برای شروع، سند جدیدی اضافه کنید',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontFamily: 'Vazirmatn',
                  color: Theme.of(context)
                      .colorScheme
                      .onSurfaceVariant
                      .withValues(alpha: 0.7),
                ),
          ),
        ],
      ),
    );
  }
}

class _ShimmerListView extends StatelessWidget {
  final int itemCount;
  final Widget Function(BuildContext, int) itemBuilder;

  const _ShimmerListView({
    required this.itemCount,
    required this.itemBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        return TweenAnimationBuilder<double>(
          duration: Duration(milliseconds: 300 + (index * 100)),
          tween: Tween(begin: 0.0, end: 1.0),
          builder: (context, value, child) {
            return Transform.translate(
              offset: Offset(0, 20 * (1 - value)),
              child: Opacity(
                opacity: value,
                child: child,
              ),
            );
          },
          child: itemBuilder(context, index),
        );
      },
    );
  }
}

class _ShimmerLoadingWidget extends StatelessWidget {
  const _ShimmerLoadingWidget();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: 3,
      itemBuilder: (context, index) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 20,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurfaceVariant
                      .withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                height: 16,
                width: 200,
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurfaceVariant
                      .withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BeautifulSearchBar extends ConsumerWidget {
  final VoidCallback? onVoiceSearch;
  final bool isListening;
  final bool speechEnabled;

  const _BeautifulSearchBar({
    this.onVoiceSearch,
    this.isListening = false,
    this.speechEnabled = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 20),
          Icon(
            Icons.search,
            color: Theme.of(context).colorScheme.primary,
            size: 24,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: TextField(
              textAlign: TextAlign.right,
              decoration: const InputDecoration(
                hintText: 'جستجو در اسناد...',
                border: InputBorder.none,
                hintStyle: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 16,
                ),
              ),
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 16,
                height: 1.5,
              ),
              onChanged: (v) {
                ref.read(searchQueryProvider.notifier).state = v;
                ref.read(searchResultsProvider.notifier).updateQuery(v);
                ref.read(searchWithHighlightsProvider.notifier).updateQuery(v);
                ref.read(wordRepetitionCountsProvider.notifier).updateQuery(v);
                ref
                    .read(occurrences.occurrencesProvider.notifier)
                    .updateQuery(v);
                ref
                    .read(occurrences.occurrencesPaginationProvider.notifier)
                    .updateQuery(v);
              },
            ),
          ),
          // Voice search button
          if (speechEnabled)
            GestureDetector(
              onTap: onVoiceSearch,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isListening
                      ? Colors.red.withValues(alpha: 0.1)
                      : Theme.of(context).colorScheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isListening ? Icons.mic : Icons.mic_none,
                  color: isListening
                      ? Colors.red
                      : Theme.of(context).colorScheme.primary,
                  size: 20,
                ),
              ),
            ),
          const SizedBox(width: 12),
        ],
      ),
    );
  }
}

class _SearchInfoWidget extends StatelessWidget {
  final int resultCount;
  final String query;
  final AsyncValue<Map<String, int>> wordCounts;

  const _SearchInfoWidget({
    required this.resultCount,
    required this.query,
    required this.wordCounts,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .primaryContainer
            .withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$resultCount نتیجه یافت شد',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontFamily: 'Vazirmatn',
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 8),
          wordCounts.when(
            data: (counts) {
              if (counts.isEmpty) {
                return Text(
                  'هیچ نتیجه‌ای یافت نشد',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontFamily: 'Vazirmatn',
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                );
              }

              final totalRepetitions =
                  counts.values.fold(0, (sum, count) => sum + count);
              return Text(
                'کلمه \'$query\' در $totalRepetitions بار تکرار شده است',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontFamily: 'Vazirmatn',
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              );
            },
            loading: () => const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            error: (_, __) => const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _DocumentTile extends StatelessWidget {
  final Document document;
  final VoidCallback onDelete;

  const _DocumentTile({
    required this.document,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key('document_${document.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (direction) async {
        return await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('حذف سند'),
            content: const Text('آیا مطمئن هستید؟'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('لغو'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('حذف', style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
        );
      },
      onDismissed: (direction) => onDelete(),
      child: ListTile(
        title: Text(
          document.title,
          textAlign: TextAlign.right,
          style: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontWeight: FontWeight.w500,
          ),
        ),
        subtitle: Text(
          document.content,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.right,
          style: const TextStyle(
            fontFamily: 'Vazirmatn',
            height: 1.5,
            letterSpacing: 0.5,
          ),
        ),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
              builder: (_) => DocumentViewScreen(document: document)),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          onPressed: onDelete,
        ),
      ),
    );
  }
}
