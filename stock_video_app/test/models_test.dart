import 'package:flutter_test/flutter_test.dart';
import 'package:stock_video_app/core/models.dart';

const _hit = {
  'id': 42,
  'tags': 'sky, clouds, timelapse, extra',
  'user': 'alice',
  'pageURL': 'https://pixabay.com/videos/id-42/',
  'duration': 12,
  'picture_id': 'abc',
  'videos': {
    'large': {'url': '', 'width': 0, 'height': 0, 'size': 0},
    'medium': {'url': 'https://v/m.mp4', 'width': 1280, 'height': 720, 'size': 2000000, 'thumbnail': 'https://v/m.jpg'},
    'small': {'url': 'https://v/s.mp4', 'width': 960, 'height': 540, 'size': 900000},
    'tiny': {'url': 'https://v/t.mp4', 'width': 640, 'height': 360, 'size': 400000},
  },
};

void main() {
  test('parses Pixabay hit, skipping empty files', () {
    final v = VideoItem.fromPixabay(Map<String, dynamic>.from(_hit));
    expect(v.files.keys, ['medium', 'small', 'tiny']);
    expect(v.thumb, 'https://v/m.jpg');
    expect(v.sd!.url, 'https://v/s.mp4');
    expect(v.hd!.url, 'https://v/m.mp4');
    expect(v.hasDistinctHd, isTrue);
    expect(v.title, 'sky · clouds · timelapse');
  });

  test('json round trip', () {
    final v = VideoItem.fromPixabay(Map<String, dynamic>.from(_hit));
    final r = VideoItem.fromJson(v.toJson());
    expect(r, v);
    expect(r.files['small']!.size, 900000);
  });

  test('query equality for provider families', () {
    expect(const VideoQuery(q: 'a'), const VideoQuery(q: 'a'));
    expect(const VideoQuery(q: 'a'), isNot(const VideoQuery(q: 'b')));
  });
}
