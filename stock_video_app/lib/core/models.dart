import 'dart:convert';

class VideoFile {
  const VideoFile({required this.url, this.width = 0, this.height = 0, this.size = 0});
  final String url;
  final int width, height, size;

  factory VideoFile.fromJson(Map<String, dynamic> j) => VideoFile(
        url: (j['url'] ?? '') as String,
        width: (j['width'] ?? 0) as int,
        height: (j['height'] ?? 0) as int,
        size: (j['size'] ?? 0) as int,
      );
  Map<String, dynamic> toJson() => {'url': url, 'width': width, 'height': height, 'size': size};
}

enum Quality { sd, hd }

class VideoItem {
  const VideoItem({
    required this.id,
    required this.tags,
    required this.user,
    required this.pageUrl,
    required this.thumb,
    required this.duration,
    required this.files,
    this.localPath,
  });

  final int id;
  final String tags, user, pageUrl, thumb;
  final int duration;
  final Map<String, VideoFile> files;

  /// Set when played from the offline library.
  final String? localPath;

  factory VideoItem.fromPixabay(Map<String, dynamic> j) {
    final vids = (j['videos'] as Map<String, dynamic>? ?? {});
    final files = <String, VideoFile>{};
    String thumb = '';
    for (final k in ['large', 'medium', 'small', 'tiny']) {
      final v = vids[k];
      if (v is Map<String, dynamic> && (v['url'] ?? '').toString().isNotEmpty) {
        files[k] = VideoFile.fromJson(v);
        if (thumb.isEmpty && (v['thumbnail'] ?? '').toString().isNotEmpty) thumb = v['thumbnail'];
      }
    }
    if (thumb.isEmpty && j['picture_id'] != null) {
      thumb = 'https://i.vimeocdn.com/video/${j['picture_id']}_640x360.jpg';
    }
    return VideoItem(
      id: j['id'] as int,
      tags: (j['tags'] ?? '') as String,
      user: (j['user'] ?? 'Pixabay') as String,
      pageUrl: (j['pageURL'] ?? 'https://pixabay.com/videos/') as String,
      thumb: thumb,
      duration: (j['duration'] ?? 0) as int,
      files: files,
    );
  }

  factory VideoItem.fromJson(Map<String, dynamic> j) => VideoItem(
        id: j['id'] as int,
        tags: j['tags'] as String,
        user: j['user'] as String,
        pageUrl: j['pageUrl'] as String,
        thumb: j['thumb'] as String,
        duration: j['duration'] as int,
        files: (j['files'] as Map<String, dynamic>)
            .map((k, v) => MapEntry(k, VideoFile.fromJson(v as Map<String, dynamic>))),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'tags': tags,
        'user': user,
        'pageUrl': pageUrl,
        'thumb': thumb,
        'duration': duration,
        'files': files.map((k, v) => MapEntry(k, v.toJson())),
      };

  VideoItem withLocalPath(String path) => VideoItem(
      id: id, tags: tags, user: user, pageUrl: pageUrl, thumb: thumb, duration: duration, files: files, localPath: path);

  VideoFile? _first(List<String> keys) {
    for (final k in keys) {
      final f = files[k];
      if (f != null) return f;
    }
    return null;
  }

  /// Small file for in-app preview and free downloads.
  VideoFile? get sd => _first(['small', 'tiny', 'medium', 'large']);
  VideoFile? get hd => _first(['large', 'medium']);
  VideoFile? get preview => _first(['medium', 'small', 'tiny', 'large']);
  bool get hasDistinctHd => hd != null && sd != null && hd!.url != sd!.url;
  VideoFile? fileFor(Quality q) => q == Quality.hd ? (hd ?? sd) : sd;

  String get title {
    final t = tags.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).take(3).join(' · ');
    return t.isEmpty ? 'Stock video' : t;
  }

  @override
  bool operator ==(Object other) => other is VideoItem && other.id == id;
  @override
  int get hashCode => id.hashCode;
}

class DownloadedVideo {
  const DownloadedVideo({required this.item, required this.path, required this.quality, required this.at});
  final VideoItem item;
  final String path;
  final Quality quality;
  final DateTime at;

  factory DownloadedVideo.fromJson(Map<String, dynamic> j) => DownloadedVideo(
        item: VideoItem.fromJson(j['item'] as Map<String, dynamic>),
        path: j['path'] as String,
        quality: Quality.values.byName(j['quality'] as String),
        at: DateTime.fromMillisecondsSinceEpoch(j['at'] as int),
      );
  Map<String, dynamic> toJson() =>
      {'item': item.toJson(), 'path': path, 'quality': quality.name, 'at': at.millisecondsSinceEpoch};

  String encode() => jsonEncode(toJson());
}

class VideoQuery {
  const VideoQuery({this.q = '', this.category = '', this.order = ''});
  final String q, category, order;

  @override
  bool operator ==(Object other) => other is VideoQuery && other.q == q && other.category == category && other.order == order;
  @override
  int get hashCode => Object.hash(q, category, order);
}
