import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/search_provider.dart';

class GlassSearchBar extends ConsumerWidget {
  final String hintText;
  const GlassSearchBar({super.key, this.hintText = 'جستجو...'});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              const Icon(Icons.search),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  textAlign: TextAlign.right,
                  decoration: InputDecoration(
                    hintText: hintText,
                    border: InputBorder.none,
                  ),
                  onChanged: (v) {
                    ref.read(searchQueryProvider.notifier).state = v;
                    ref.read(searchResultsProvider.notifier).updateQuery(v);
                    ref
                        .read(searchWithHighlightsProvider.notifier)
                        .updateQuery(v);
                    ref
                        .read(wordRepetitionCountsProvider.notifier)
                        .updateQuery(v);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
