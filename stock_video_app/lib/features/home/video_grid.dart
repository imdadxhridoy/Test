import 'package:flutter/material.dart';
import '../../core/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/api.dart';
import '../../core/models.dart';
import '../preview/preview_screen.dart';
import 'widgets.dart';

/// Infinite-scroll grid for a [VideoQuery]. Can be embedded in a scroll view (sliver) or stand alone.
class VideoGridSliver extends ConsumerWidget {
  const VideoGridSliver({super.key, required this.query, this.emptyText});
  final VideoQuery query;
  final String? emptyText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(pagedVideosProvider(query));
    final notifier = ref.read(pagedVideosProvider(query).notifier);

    if (state.items.isEmpty) {
      if (state.error != null) return SliverFillRemaining(hasScrollBody: false, child: ErrorRetry(onRetry: notifier.refresh));
      if (state.loading) return const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator()));
      return SliverFillRemaining(hasScrollBody: false, child: EmptyState(icon: Icons.search_off, text: emptyText ?? context.tr('no_videos')));
    }

    return SliverMainAxisGroup(slivers: [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        sliver: SliverGrid.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 9 / 14),
          itemCount: state.items.length,
          itemBuilder: (context, i) {
            if (i >= state.items.length - 6) Future.microtask(notifier.loadMore);
            return VideoTile(
              item: state.items[i],
              onTap: () => context.push('/preview', extra: PreviewArgs(query: query, items: state.items, index: i)),
            );
          },
        ),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Center(
            child: state.loading
                ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                : state.error != null
                    ? TextButton(onPressed: notifier.loadMore, child: Text(context.tr('tap_retry')))
                    : const PixabayCredit(),
          ),
        ),
      ),
    ]);
  }
}
