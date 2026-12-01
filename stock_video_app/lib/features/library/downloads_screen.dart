import 'package:flutter/material.dart';
import '../../core/l10n.dart';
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
      appBar: AppBar(title: Text(context.tr('dl_title'))),
      body: list.isEmpty
          ? EmptyState(icon: Icons.download_outlined, text: context.tr('dl_empty'))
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
            title: Text(ctx.tr('play')),
            onTap: () {
              Navigator.pop(ctx);
              context.push('/preview', extra: PreviewArgs(items: playable, index: i));
            },
          ),
          ListTile(
            leading: const Icon(Icons.content_cut),
            title: Text(ctx.tr('edit')),
            onTap: () {
              Navigator.pop(ctx);
              context.push('/editor', extra: playable[i]);
            },
          ),
          ListTile(
            leading: const Icon(Icons.share),
            title: Text(ctx.tr('share')),
            onTap: () {
              Navigator.pop(ctx);
              shareVideo(context, ref, playable[i]);
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: Text(ctx.tr('delete_app')),
            subtitle: Text(ctx.tr('delete_sub')),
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
