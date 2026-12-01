import 'package:flutter_test/flutter_test.dart';
import 'package:stock_video_app/core/config.dart';
import 'package:stock_video_app/core/l10n.dart';
import 'package:stock_video_app/core/strings.dart';

void main() {
  test('every language defines exactly the English keys', () {
    final en = kStrings['en']!.keys.toSet();
    for (final l in ['hi', 'bn']) {
      expect(kStrings[l]!.keys.toSet(), en, reason: l);
      expect(kStrings[l]!.values.every((v) => v.trim().isNotEmpty), isTrue);
    }
  });

  test('all categories are translated', () {
    for (final c in [...mainCategories, ...gymCategories, ...holidayCategories]) {
      expect(kStrings['en']!.containsKey('cat_${c.label}'), isTrue, reason: c.label);
    }
  });

  test('placeholders are substituted and unknown langs fall back to English', () {
    expect(AppL10n('hi').t('video_by', {'user': 'Ana'}), contains('Ana'));
    expect(AppL10n('bn').t('no_videos_for', {'q': 'rain'}), contains('rain'));
    expect(AppL10n('xx').t('trending'), 'Trending');
  });
}
