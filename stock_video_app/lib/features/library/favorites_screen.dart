import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/storage.dart';
import '../home/widgets.dart';
import '../preview/preview_screen.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favs = ref.watch(favoritesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Favorites')),
      body: favs.isEmpty
          ? const EmptyState(icon: Icons.favorite_border, text: 'No favorites yet.\nTap the heart on any video to save it here.')
          : GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 9 / 14),
              itemCount: favs.length,
              itemBuilder: (context, i) => VideoTile(
                item: favs[i],
                onTap: () => context.push('/preview', extra: PreviewArgs(items: favs, index: i)),
              ),
            ),
    );
  }
}
