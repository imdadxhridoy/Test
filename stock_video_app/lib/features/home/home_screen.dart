import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/ads.dart';
import '../../core/api.dart';
import '../../core/config.dart';
import '../../core/models.dart';
import '../preview/preview_screen.dart';
import 'video_grid.dart';
import 'widgets.dart';

const _trending = VideoQuery(order: 'popular');
const _all = VideoQuery(order: 'latest');

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int? _selected; // index into categories, null = all
  bool _scrolled = false; // banner appears only once the user engages with the grid

  VideoQuery get _query => _selected == null
      ? _all
      : VideoQuery(q: categories[_selected!].query, category: categories[_selected!].pixabayCategory);

  @override
  Widget build(BuildContext context) {
    final trending = ref.watch(pagedVideosProvider(_trending));
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (!_scrolled && n.metrics.pixels > 200) setState(() => _scrolled = true);
                return false;
              },
              child: RefreshIndicator(
                onRefresh: () => ref.read(pagedVideosProvider(_query).notifier).refresh(),
                child: CustomScrollView(slivers: [
                  SliverToBoxAdapter(child: _SearchBar(onTap: () => context.push('/search'))),
                  if (_selected == null && trending.items.isNotEmpty) ...[
                    const SliverToBoxAdapter(child: _SectionTitle('Trending')),
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 180,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          itemCount: trending.items.take(10).length,
                          separatorBuilder: (_, __) => const SizedBox(width: 10),
                          itemBuilder: (context, i) => AspectRatio(
                            aspectRatio: 9 / 14,
                            child: VideoTile(
                              item: trending.items[i],
                              onTap: () => context.push('/preview',
                                  extra: PreviewArgs(query: _trending, items: trending.items, index: i)),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 52,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                                label: const Text('All'), selected: _selected == null, onSelected: (_) => setState(() => _selected = null)),
                          ),
                          for (var i = 0; i < categories.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(categories[i].label),
                                selected: _selected == i,
                                onSelected: (_) => setState(() => _selected = i),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  VideoGridSliver(key: ValueKey(_selected), query: _query),
                  const SliverToBoxAdapter(child: _Disclaimer()),
                ]),
              ),
            ),
          ),
          if (_scrolled) const SafeArea(top: false, child: AdaptiveBanner()),
        ]),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: onTap,
          child: Ink(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(color: const Color(0xFF241A40), borderRadius: BorderRadius.circular(28)),
            child: const Row(children: [
              Icon(Icons.search, color: Colors.white54),
              SizedBox(width: 10),
              Text('Search reels, status, backgrounds…', style: TextStyle(color: Colors.white54)),
            ]),
          ),
        ),
      );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Text(text, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
      );
}

class _Disclaimer extends StatelessWidget {
  const _Disclaimer();
  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Text(
          'Royalty-free videos from Pixabay. If a clip shows people, brands or logos, check that your use is suitable.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, color: Colors.white38),
        ),
      );
}

