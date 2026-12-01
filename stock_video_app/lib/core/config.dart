/// Build-time configuration. Override with --dart-define=NAME=value.
class Config {
  /// Your deployed Cloudflare Worker (see /worker). 10.0.2.2 = host machine from the Android emulator.
  static const workerUrl = String.fromEnvironment('WORKER_URL', defaultValue: 'http://10.0.2.2:8787');

  /// Must be hosted publicly; required by Google Play. See docs/privacy-policy.md.
  static const privacyPolicyUrl = String.fromEnvironment('PRIVACY_URL', defaultValue: 'https://imdadxhridoy.github.io/Test/privacy-policy.html');
  static const developerPageUrl = String.fromEnvironment('DEVELOPER_URL', defaultValue: 'https://play.google.com/store/apps/dev?id=0');
  static const playStoreUrl = 'https://play.google.com/store/apps/details?id=$appPackage';

  static const removeAdsProductId = 'remove_ads';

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

const flavor = String.fromEnvironment('FLAVOR', defaultValue: 'main');

const mainCategories = <Category>[
  Category('Cinematic', query: 'cinematic'),
  Category('Aesthetic', query: 'aesthetic'),
  Category('Motivation', query: 'motivation success sunrise'),
  Category('Gym', query: 'gym fitness workout'),
  Category('Holidays', query: 'christmas holiday'),
  Category('Nature', pixabayCategory: 'nature'),
  Category('City', query: 'city night'),
  Category('Love', query: 'love romantic'),
  Category('Gaming', query: 'gaming neon'),
  Category('Backgrounds', pixabayCategory: 'backgrounds'),
  Category('Sky', query: 'sky clouds'),
];

const gymCategories = <Category>[
  Category('Workout', query: 'workout training'),
  Category('Bodybuilding', query: 'bodybuilding weights'),
  Category('Cardio', query: 'cardio treadmill'),
  Category('Running', query: 'running jogging'),
  Category('Yoga', query: 'yoga'),
  Category('Boxing', query: 'boxing'),
  Category('Stretching', query: 'stretching'),
  Category('Motivation', query: 'motivation sunrise success'),
];

const holidayCategories = <Category>[
  Category('Christmas', query: 'christmas'),
  Category('NewYear', query: 'new year fireworks'),
  Category('Halloween', query: 'halloween'),
  Category('Thanksgiving', query: 'thanksgiving autumn'),
  Category('Valentines', query: 'valentines hearts'),
  Category('Easter', query: 'easter spring'),
  Category('Snow', query: 'snow winter'),
  Category('Fireworks', query: 'fireworks'),
];

/// Categories shown on the home screen for the app flavor being built.
const categories = flavor == 'gym' ? gymCategories : flavor == 'holiday' ? holidayCategories : mainCategories;

/// Search keywords offered on the search screen.
const trendingKeywords = flavor == 'gym'
    ? ['workout', 'gym motivation', 'running', 'yoga', 'weights', 'boxing', 'sunrise run', 'stretching']
    : flavor == 'holiday'
        ? ['christmas', 'snow', 'fireworks', 'halloween', 'pumpkin', 'new year', 'thanksgiving', 'hearts']
        : ['aesthetic background', 'cinematic', 'motivation', 'gym', 'christmas', 'city night', 'rain', 'ocean', 'sunset', 'neon', 'fall leaves', 'snow'];

const appTitle = flavor == 'gym' ? 'Gym Motivation Videos' : flavor == 'holiday' ? 'Holiday Video Backgrounds' : 'Free Stock Video';
const appPackage = flavor == 'gym'
    ? 'com.radonshadow.gymmotivationvideos'
    : flavor == 'holiday'
        ? 'com.radonshadow.holidaybackgrounds'
        : 'com.radonshadow.freestockvideo';
