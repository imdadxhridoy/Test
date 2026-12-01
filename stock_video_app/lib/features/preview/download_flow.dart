import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/ads.dart';
import '../../core/analytics.dart';
import '../../core/config.dart';
import '../../core/downloader.dart';
import '../../core/models.dart';
import '../../core/storage.dart';

String _mb(int bytes) => bytes <= 0 ? '' : ' · ${(bytes / 1048576).toStringAsFixed(1)} MB';

/// Quality picker -> (rewarded ad for HD) -> download with progress -> gallery.
Future<void> startDownload(BuildContext context, WidgetRef ref, VideoItem item) async {
  final adsRemoved = ref.read(adsRemovedProvider);
  final choice = await showModalBottomSheet<Quality>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
          leading: const Icon(Icons.sd),
          title: const Text('Standard quality'),
          subtitle: Text('Free${_mb(item.sd?.size ?? 0)}'),
          onTap: () => Navigator.pop(ctx, Quality.sd),
        ),
        if (item.hasDistinctHd)
          ListTile(
            leading: const Icon(Icons.hd),
            title: const Text('HD quality'),
            subtitle: Text('${adsRemoved ? 'Unlocked' : 'Watch a short ad to unlock'}${_mb(item.hd?.size ?? 0)}'),
            onTap: () => Navigator.pop(ctx, Quality.hd),
          ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Text('Royalty-free via Pixabay. If a clip shows people or brands, check it suits your use.',
              style: TextStyle(fontSize: 11, color: Colors.white54)),
        ),
      ]),
    ),
  );
  if (choice == null || !context.mounted) return;

  if (choice == Quality.hd && !adsRemoved) {
    final ok = await AdService.instance.showRewarded();
    if (!ok) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Watch the full ad to unlock HD.')));
      }
      return;
    }
    Analytics.log('rewarded_hd_unlocked');
  }
  if (!context.mounted) return;

  final progress = ValueNotifier<double>(0);
  final cancel = CancelToken();
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => PopScope(
      canPop: false,
      child: AlertDialog(
        title: const Text('Downloading…'),
        content: ValueListenableBuilder<double>(
          valueListenable: progress,
          builder: (_, v, __) => Column(mainAxisSize: MainAxisSize.min, children: [
            LinearProgressIndicator(value: v == 0 ? null : v),
            const SizedBox(height: 8),
            Text('${(v * 100).round()}%'),
          ]),
        ),
        actions: [TextButton(onPressed: () => cancel.cancel(), child: const Text('Cancel'))],
      ),
    ),
  );

  final messenger = ScaffoldMessenger.of(context);
  final nav = Navigator.of(context, rootNavigator: true);
  try {
    final d = await DownloadService.download(item, choice, onProgress: (v) => progress.value = v, cancel: cancel);
    nav.pop();
    ref.read(downloadsProvider.notifier).add(d);
    Store.downloadCount = Store.downloadCount + 1;
    final n = Store.downloadCount;
    Analytics.log('download', {'quality': choice.name, 'video_id': item.id});
    messenger.showSnackBar(const SnackBar(content: Text('Saved to your gallery and My Downloads.')));
    _maybeAskReview(n);
    AdService.instance.onDownloadCompleted(n);
  } catch (e) {
    nav.pop();
    if (!(e is DioException && CancelToken.isCancel(e))) {
      messenger.showSnackBar(const SnackBar(content: Text('Download failed. Check your connection and try again.')));
    }
  } finally {
    progress.dispose();
  }
}

Future<void> _maybeAskReview(int downloads) async {
  if (Store.reviewPrompted || downloads < Config.reviewPromptAfterDownloads) return;
  final review = InAppReview.instance;
  if (await review.isAvailable()) {
    Store.reviewPrompted = true;
    await Future<void>.delayed(const Duration(seconds: 1));
    review.requestReview();
  }
}

/// Shares the video file itself (WhatsApp, Instagram, YouTube Shorts… via the system share sheet).
Future<void> shareVideo(BuildContext context, WidgetRef ref, VideoItem item) async {
  String? path = item.localPath;
  path ??= ref.read(downloadsProvider).where((d) => d.item.id == item.id).map((d) => d.path).firstOrNull;
  if (path == null || !File(path).existsSync()) {
    final progress = ValueNotifier<double>(0);
    final nav = Navigator.of(context, rootNavigator: true);
    final messenger = ScaffoldMessenger.of(context);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(canPop: false, child: AlertDialog(content: Row(children: [
        CircularProgressIndicator(), SizedBox(width: 16), Text('Preparing video…')]))),
    );
    try {
      final d = await DownloadService.download(item, Quality.sd, onProgress: (v) => progress.value = v, forShare: true);
      path = d.path;
      nav.pop();
    } catch (_) {
      nav.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Could not prepare the video for sharing.')));
      return;
    } finally {
      progress.dispose();
    }
  }
  Analytics.log('share', {'video_id': item.id});
  await Share.shareXFiles([XFile(path)], text: 'Free stock videos: ${Config.playStoreUrl}');
}
