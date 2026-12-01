import 'dart:io';
import 'package:dio/dio.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'models.dart';

class DownloadService {
  static final _dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 15)));

  /// Downloads into app storage and copies to the gallery (scoped storage, no broad permission).
  static Future<DownloadedVideo> download(
    VideoItem item,
    Quality quality, {
    required void Function(double) onProgress,
    CancelToken? cancel,
    bool forShare = false,
  }) async {
    final file = item.fileFor(quality);
    if (file == null) throw StateError('No file available');
    final base = forShare ? await getTemporaryDirectory() : await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/${forShare ? 'share' : 'downloads'}');
    await dir.create(recursive: true);
    final path = '${dir.path}/${item.id}_${quality.name}.mp4';
    final tmp = '$path.part';
    await _dio.download(file.url, tmp, cancelToken: cancel, onReceiveProgress: (r, t) {
      final total = t > 0 ? t : file.size;
      if (total > 0) onProgress((r / total).clamp(0.0, 1.0));
    });
    await File(tmp).rename(path);
    if (!forShare) {
      try {
      if (!await Gal.hasPermission(toAlbum: true)) await Gal.requestPermission(toAlbum: true);
      await Gal.putVideo(path, album: 'Free Stock Video');
      } catch (_) {
        // Gallery copy is best-effort; the file is still in My Downloads.
      }
    }
    return DownloadedVideo(item: item, path: path, quality: quality, at: DateTime.now());
  }
}
