import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models.dart';
import '../../core/storage.dart';
import '../home/widgets.dart';
import '../preview/download_flow.dart';
import '../preview/preview_screen.dart';

class DownloadsScreen extends ConsumerWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(downloadsProvider);
    final playable = [for (final d in list) d.item.withLocalPath(d.path)];
    return Scaffold(
      appBar: AppBar(title: const Text('My Downloads')),
      body: list.isEmpty
          ? const EmptyState(icon: Icons.download_outlined, text: 'Nothing downloaded yet.\nYour videos play here, even offline.')
          : GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 9 / 14),
              itemCount: list.length,
              itemBuilder: (context, i) => VideoTile(
                item: playable[i],
                badge: list[i].quality == Quality.hd
                    ? const Text('HD', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white))
                    : null,
                onTap: () => _actions(context, ref, list[i], playable, i),
              ),
            ),
    );
  }

  void _actions(BuildContext context, WidgetRef ref, DownloadedVideo d, List<VideoItem> playable, int i) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.play_arrow),
            title: const Text('Play'),
            onTap: () {
              Navigator.pop(ctx);
              context.push('/preview', extra: PreviewArgs(items: playable, index: i));
            },
          ),
          ListTile(
            leading: const Icon(Icons.share),
            title: const Text('Share'),
            onTap: () {
              Navigator.pop(ctx);
              shareVideo(context, ref, playable[i]);
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: const Text('Delete from app'),
            subtitle: const Text('The copy in your gallery is kept.'),
            onTap: () {
              Navigator.pop(ctx);
              ref.read(downloadsProvider.notifier).remove(d);
            },
          ),
        ]),
      ),
    );
  }
}
