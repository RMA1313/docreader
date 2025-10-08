import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/bookmark_provider.dart';
import '../providers/document_provider.dart';
import 'document_view_screen.dart';

class BookmarksScreen extends ConsumerStatefulWidget {
  const BookmarksScreen({super.key});

  @override
  ConsumerState<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends ConsumerState<BookmarksScreen> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final bookmarks = ref.watch(bookmarksProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('نشانک‌ها'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => _showSearchDialog(),
          ),
        ],
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          children: [
            // Search bar
            if (_searchQuery.isNotEmpty) _buildSearchBar(),
            // Bookmarks list
            Expanded(
              child: bookmarks.when(
                data: (bookmarkList) {
                  final filteredBookmarks = _searchQuery.isEmpty
                      ? bookmarkList
                      : bookmarkList
                          .where((bookmark) =>
                              bookmark.searchQuery
                                  .toLowerCase()
                                  .contains(_searchQuery.toLowerCase()) ||
                              bookmark.documentTitle
                                  .toLowerCase()
                                  .contains(_searchQuery.toLowerCase()) ||
                              bookmark.snippet
                                  .toLowerCase()
                                  .contains(_searchQuery.toLowerCase()))
                          .toList();

                  if (filteredBookmarks.isEmpty) {
                    return _buildEmptyState();
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredBookmarks.length,
                    itemBuilder: (context, index) {
                      final bookmark = filteredBookmarks[index];
                      return _BookmarkTile(
                        bookmark: bookmark,
                        onTap: () => _navigateToBookmark(bookmark),
                        onDelete: () => _deleteBookmark(bookmark),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stack) => Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 64,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'خطا در بارگذاری نشانک‌ها',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontFamily: 'Vazirmatn',
                                ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        error.toString(),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontFamily: 'Vazirmatn',
                            ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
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
      child: Row(
        children: [
          Expanded(
            child: TextField(
              textAlign: TextAlign.right,
              decoration: const InputDecoration(
                hintText: 'جستجو در نشانک‌ها...',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.search),
              ),
              style: const TextStyle(fontFamily: 'Vazirmatn'),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.clear),
            onPressed: () {
              setState(() {
                _searchQuery = '';
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.bookmark_border,
            size: 64,
            color: Theme.of(context)
                .colorScheme
                .onSurfaceVariant
                .withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            _searchQuery.isEmpty
                ? 'هیچ نشانکی وجود ندارد'
                : 'هیچ نشانکی یافت نشد',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontFamily: 'Vazirmatn',
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            _searchQuery.isEmpty
                ? 'برای اضافه کردن نشانک، از نتایج جستجو استفاده کنید'
                : 'کلمات کلیدی مختلفی را امتحان کنید',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontFamily: 'Vazirmatn',
                  color: Theme.of(context)
                      .colorScheme
                      .onSurfaceVariant
                      .withValues(alpha: 0.7),
                ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _navigateToBookmark(Bookmark bookmark) async {
    final doc =
        await ref.read(documentRepositoryProvider).getById(bookmark.documentId);
    if (doc != null && context.mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => DocumentViewScreen(
            document: doc,
            searchQuery: bookmark.searchQuery,
            scrollToPosition: bookmark.position,
          ),
        ),
      );
    }
  }

  void _deleteBookmark(Bookmark bookmark) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'حذف نشانک',
          style: TextStyle(fontFamily: 'Vazirmatn'),
        ),
        content: const Text(
          'آیا مطمئن هستید که می‌خواهید این نشانک را حذف کنید؟',
          style: TextStyle(fontFamily: 'Vazirmatn'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'لغو',
              style: TextStyle(fontFamily: 'Vazirmatn'),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              ref.read(bookmarksProvider.notifier).delete(bookmark.id);
            },
            child: const Text(
              'حذف',
              style: TextStyle(fontFamily: 'Vazirmatn', color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  void _showSearchDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'جستجو در نشانک‌ها',
          style: TextStyle(fontFamily: 'Vazirmatn'),
        ),
        content: TextField(
          textAlign: TextAlign.right,
          decoration: const InputDecoration(
            hintText: 'کلمه کلیدی...',
            border: OutlineInputBorder(),
          ),
          style: const TextStyle(fontFamily: 'Vazirmatn'),
          onChanged: (value) {
            setState(() {
              _searchQuery = value;
            });
          },
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                _searchQuery = '';
              });
              Navigator.of(context).pop();
            },
            child: const Text(
              'پاک کردن',
              style: TextStyle(fontFamily: 'Vazirmatn'),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'بستن',
              style: TextStyle(fontFamily: 'Vazirmatn'),
            ),
          ),
        ],
      ),
    );
  }
}

class _BookmarkTile extends StatelessWidget {
  final Bookmark bookmark;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _BookmarkTile({
    required this.bookmark,
    required this.onTap,
    required this.onDelete,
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
                // Document title and bookmark info
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        bookmark.documentTitle,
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
                        'نشانک',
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

                // Search query
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'جستجو: ${bookmark.searchQuery}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontFamily: 'Vazirmatn',
                          color: Theme.of(context)
                              .colorScheme
                              .onSecondaryContainer,
                          fontSize: 11,
                        ),
                  ),
                ),
                const SizedBox(height: 8),

                // Snippet
                Text(
                  bookmark.snippet,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontFamily: 'Vazirmatn',
                        height: 1.5,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),

                // Actions
                Row(
                  children: [
                    Text(
                      _formatDate(bookmark.createdAtMs),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontFamily: 'Vazirmatn',
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: onDelete,
                      iconSize: 20,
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

  String _formatDate(int timestamp) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    return '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}';
  }
}
