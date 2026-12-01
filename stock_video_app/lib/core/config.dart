/// Build-time configuration. Override with --dart-define=NAME=value.
class Config {
  /// Your deployed Cloudflare Worker (see /worker). 10.0.2.2 = host machine from the Android emulator.
  static const workerUrl = String.fromEnvironment('WORKER_URL', defaultValue: 'http://10.0.2.2:8787');

  /// Must be hosted publicly; required by Google Play. See docs/privacy-policy.md.
  static const privacyPolicyUrl = String.fromEnvironment('PRIVACY_URL', defaultValue: 'https://imdadxhridoy.github.io/Test/privacy-policy.html');
  static const developerPageUrl = String.fromEnvironment('DEVELOPER_URL', defaultValue: 'https://play.google.com/store/apps/dev?id=0');
  static const playStoreUrl = 'https://play.google.com/store/apps/details?id=$appPackage';

  // AdMob ad units. Defaults are Google's public TEST ids — safe in development.
  // For release pass your real ids via --dart-define (see README).
  static const bannerUnit = String.fromEnvironment('ADMOB_BANNER', defaultValue: 'ca-app-pub-3940256099942544/9214589741');
  static const interstitialUnit = String.fromEnvironment('ADMOB_INTERSTITIAL', defaultValue: 'ca-app-pub-3940256099942544/1033173712');
  static const rewardedUnit = String.fromEnvironment('ADMOB_REWARDED', defaultValue: 'ca-app-pub-3940256099942544/5224354917');

  static const interstitialEveryNDownloads = 3;
  static const interstitialMinGap = Duration(seconds: 60);
  static const reviewPromptAfterDownloads = 3;
}

class Category {
  const Category(this.label, {this.query = '', this.pixabayCategory = ''});
  final String label;
  final String query;
  final String pixabayCategory;
}

/// All video types in one app. Each chip maps to a Pixabay search (category or keywords).
const categories = <Category>[
  Category('Nature', pixabayCategory: 'nature'),
  Category('Cinematic', query: 'cinematic'),
  Category('Aesthetic', query: 'aesthetic'),
  Category('Animation', query: 'animation 3d'),
  Category('Abstract', query: 'abstract'),
  Category('Technology', query: 'technology'),
  Category('Motivation', query: 'motivation success sunrise'),
  Category('Workout', query: 'workout fitness gym'),
  Category('Holidays', query: 'christmas holiday'),
  Category('City', query: 'city night'),
  Category('Travel', pixabayCategory: 'travel'),
  Category('Animals', pixabayCategory: 'animals'),
  Category('Food', pixabayCategory: 'food'),
  Category('Love', query: 'love romantic'),
  Category('Gaming', query: 'gaming neon'),
  Category('Backgrounds', pixabayCategory: 'backgrounds'),
  Category('Sky', query: 'sky clouds'),
  Category('Sports', pixabayCategory: 'sports'),
  Category('Business', pixabayCategory: 'business'),
];

const trendingKeywords = ['aesthetic background', 'cinematic', 'motivation', 'workout', 'christmas', 'city night', 'rain', 'ocean', 'sunset', 'neon', 'animals', 'abstract'];

const appTitle = 'Free Stock Video';
const appPackage = 'com.radonshadow.freestockvideo';
