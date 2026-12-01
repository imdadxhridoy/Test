import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../core/l10n.dart';
import '../../core/models.dart';

class VideoTile extends StatelessWidget {
  const VideoTile({super.key, required this.item, required this.onTap, this.badge});
  final VideoItem item;
  final VoidCallback onTap;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(fit: StackFit.expand, children: [
          item.localPath == null && item.thumb.isEmpty
              ? const ColoredBox(color: Color(0xFF241A40))
              : CachedNetworkImage(
                  imageUrl: item.thumb,
                  fit: BoxFit.cover,
                  fadeInDuration: const Duration(milliseconds: 150),
                  placeholder: (_, __) => const ColoredBox(color: Color(0xFF241A40)),
                  errorWidget: (_, __, ___) =>
                      const ColoredBox(color: Color(0xFF241A40), child: Icon(Icons.movie_outlined, color: Colors.white24)),
                ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.center,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xCC000000)],
                ),
              ),
            ),
          ),
          Positioned(
            left: 8,
            right: 8,
            bottom: 6,
            child: Row(children: [
              const Icon(Icons.play_arrow_rounded, size: 16, color: Colors.white),
              const SizedBox(width: 2),
              Text(_fmt(item.duration), style: const TextStyle(fontSize: 12, color: Colors.white)),
              const Spacer(),
              if (badge != null) badge!,
            ]),
          ),
        ]),
      ),
    );
  }

  static String _fmt(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

class PixabayCredit extends StatelessWidget {
  const PixabayCredit({super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(context.tr('credit'), style: const TextStyle(fontSize: 12, color: Colors.white54)),
      );
}

class ErrorRetry extends StatelessWidget {
  const ErrorRetry({super.key, required this.onRetry, this.message});
  final VoidCallback onRetry;
  final String? message;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off, size: 48, color: Colors.white38),
            const SizedBox(height: 12),
            Text(message ?? context.tr('error_load'), textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.tonal(onPressed: onRetry, child: Text(context.tr('try_again'))),
          ]),
        ),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 56, color: Colors.white24),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white60)),
          ]),
        ),
      );
}
