import 'dart:io';
import 'package:flutter/material.dart';
import '../../core/l10n.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import '../../core/ads.dart';
import '../../core/analytics.dart';
import '../../core/api.dart';
import '../../core/models.dart';
import '../../core/storage.dart';
import 'download_flow.dart';

class PreviewArgs {
  const PreviewArgs({this.query, required this.items, this.index = 0});

  /// When set, the preview keeps paging this query as the user swipes.
  final VideoQuery? query;
  final List<VideoItem> items;
  final int index;
}

class PreviewScreen extends ConsumerStatefulWidget {
  const PreviewScreen({super.key, required this.args});
  final PreviewArgs args;
  @override
  ConsumerState<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends ConsumerState<PreviewScreen> {
  late final PageController _page = PageController(initialPage: widget.args.index);
  late int _current = widget.args.index;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.args.query;
    final items = q == null ? widget.args.items : ref.watch(pagedVideosProvider(q)).items;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        PageView.builder(
          scrollDirection: Axis.vertical,
          controller: _page,
          itemCount: items.length,
          onPageChanged: (i) {
            setState(() => _current = i);
            if (q != null && i >= items.length - 4) ref.read(pagedVideosProvider(q).notifier).loadMore();
            Analytics.log('preview_view', {'video_id': items[i].id});
          },
          itemBuilder: (_, i) => VideoPage(key: ValueKey(items[i].id), item: items[i], active: i == _current),
        ),
        Positioned(
          top: 0,
          left: 4,
          child: SafeArea(
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              style: IconButton.styleFrom(backgroundColor: Colors.black38),
              onPressed: () => context.pop(),
            ),
          ),
        ),
      ]),
    );
  }
}

class VideoPage extends ConsumerStatefulWidget {
  const VideoPage({super.key, required this.item, required this.active});
  final VideoItem item;
  final bool active;
  @override
  ConsumerState<VideoPage> createState() => _VideoPageState();
}

class _VideoPageState extends ConsumerState<VideoPage> {
  VideoPlayerController? _c;
  bool _failed = false;
  bool _userPaused = false;

  @override
  void initState() {
    super.initState();
    AdService.instance.adShowing.addListener(_onAd);
    if (widget.active) _init();
  }

  @override
  void didUpdateWidget(VideoPage old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) {
      _init();
    } else if (!widget.active && old.active) {
      _release();
    }
  }

  Future<void> _init() async {
    final item = widget.item;
    final c = item.localPath != null
        ? VideoPlayerController.file(File(item.localPath!))
        : VideoPlayerController.networkUrl(Uri.parse(item.preview!.url));
    _c = c;
    setState(() => _failed = false);
    try {
      await c.initialize();
      if (!mounted || _c != c) { c.dispose(); return; }
      await c.setLooping(true);
      if (!_userPaused && !AdService.instance.adShowing.value) await c.play();
      setState(() {});
    } catch (_) {
      if (mounted && _c == c) setState(() => _failed = true);
    }
  }

  void _release() {
    _c?.dispose();
    _c = null;
    _userPaused = false;
  }

  void _onAd() {
    final c = _c;
    if (c == null || !c.value.isInitialized) return;
    if (AdService.instance.adShowing.value) {
      c.pause();
    } else if (!_userPaused) {
      c.play();
    }
  }

  @override
  void dispose() {
    AdService.instance.adShowing.removeListener(_onAd);
    _c?.dispose();
    super.dispose();
  }

  void _toggle() {
    final c = _c;
    if (c == null || !c.value.isInitialized) return;
    setState(() {
      if (c.value.isPlaying) {
        c.pause();
        _userPaused = true;
      } else {
        c.play();
        _userPaused = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final c = _c;
    final ready = c != null && c.value.isInitialized;
    final isFav = ref.watch(favoritesProvider).any((e) => e.id == item.id);

    return GestureDetector(
      onTap: _toggle,
      behavior: HitTestBehavior.opaque,
      child: Stack(fit: StackFit.expand, children: [
        if (ready)
          FittedBox(
            fit: BoxFit.cover,
            clipBehavior: Clip.hardEdge,
            child: SizedBox(width: c.value.size.width, height: c.value.size.height, child: VideoPlayer(c)),
          )
        else
          Center(
            child: _failed
                ? Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.error_outline, color: Colors.white54, size: 40),
                    const SizedBox(height: 8),
                    Text(context.tr('cant_play'), style: const TextStyle(color: Colors.white70)),
                    TextButton(onPressed: _init, child: Text(context.tr('retry'))),
                  ])
                : const CircularProgressIndicator(),
          ),
        if (ready && !c.value.isPlaying && !c.value.isBuffering)
          const Center(child: Icon(Icons.play_arrow_rounded, size: 80, color: Colors.white70)),
        const Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.center, end: Alignment.bottomCenter, colors: [Colors.transparent, Color(0xB3000000)]),
              ),
            ),
          ),
        ),
        // Action rail
        Positioned(
          right: 8,
          bottom: 110,
          child: Column(children: [
            _RailButton(
              icon: isFav ? Icons.favorite : Icons.favorite_border,
              color: isFav ? Colors.redAccent : Colors.white,
              label: context.tr('favorite'),
              onTap: () {
                ref.read(favoritesProvider.notifier).toggle(item);
                Analytics.log('favorite_toggle', {'video_id': item.id});
              },
            ),
            const SizedBox(height: 18),
            _RailButton(icon: Icons.download_rounded, label: context.tr('download'), onTap: () => startDownload(context, ref, item)),
            const SizedBox(height: 18),
            _RailButton(icon: Icons.share, label: context.tr('share'), onTap: () => shareVideo(context, ref, item)),
          ]),
        ),
        // Credit (required by Pixabay API terms)
        Positioned(
          left: 16,
          right: 90,
          bottom: 40,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 16)),
            const SizedBox(height: 4),
            InkWell(
              onTap: () => launchUrl(Uri.parse(item.pageUrl), mode: LaunchMode.externalApplication),
              child: Text(context.tr('video_by', {'user': item.user}),
                  style: const TextStyle(color: Colors.white70, fontSize: 12, decoration: TextDecoration.underline)),
            ),
          ]),
        ),
        if (ready)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: VideoProgressIndicator(c,
                allowScrubbing: true, padding: EdgeInsets.zero, colors: const VideoProgressColors(playedColor: Colors.white)),
          ),
      ]),
    );
  }
}

class _RailButton extends StatelessWidget {
  const _RailButton({required this.icon, required this.label, required this.onTap, this.color = Colors.white});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Column(children: [
          Icon(icon, size: 32, color: color, shadows: const [Shadow(blurRadius: 6, color: Colors.black54)]),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, shadows: [Shadow(blurRadius: 4, color: Colors.black)])),
        ]),
      );
}
