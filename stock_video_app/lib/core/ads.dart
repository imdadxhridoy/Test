import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'config.dart';
import 'storage.dart';

/// Rewarded / interstitial ads + consent (UMP). All methods are failure-tolerant:
/// if an ad cannot load, the user is never blocked.
class AdService {
  AdService._();
  static final instance = AdService._();

  bool _initialized = false;
  RewardedAd? _rewarded;
  InterstitialAd? _interstitial;
  DateTime? _lastInterstitial;

  /// True while a full-screen ad is on screen (players pause on this).
  final adShowing = ValueNotifier<bool>(false);
  final privacyOptionsRequired = ValueNotifier<bool>(false);

  Future<void> init() async {
    try {
      await _gatherConsent();
      if (!await ConsentInformation.instance.canRequestAds()) return;
      await MobileAds.instance.initialize();
      _initialized = true;
      _loadRewarded();
      _loadInterstitial();
    } catch (e) {
      debugPrint('Ads init failed: $e');
    }
  }

  Future<void> _gatherConsent() {
    final c = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () async {
        await ConsentForm.loadAndShowConsentFormIfRequired((_) {});
        privacyOptionsRequired.value = await ConsentInformation.instance.getPrivacyOptionsRequirementStatus() ==
            PrivacyOptionsRequirementStatus.required;
        if (!c.isCompleted) c.complete();
      },
      (_) {
        if (!c.isCompleted) c.complete();
      },
    );
    return c.future.timeout(const Duration(seconds: 8), onTimeout: () {});
  }

  void showPrivacyOptions() => ConsentForm.showPrivacyOptionsForm((_) {});

  void _loadRewarded() {
    if (!_initialized) return;
    RewardedAd.load(
      adUnitId: Config.rewardedUnit,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) => _rewarded = ad,
        onAdFailedToLoad: (_) => _rewarded = null,
      ),
    );
  }

  void _loadInterstitial() {
    if (!_initialized) return;
    InterstitialAd.load(
      adUnitId: Config.interstitialUnit,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitial = ad,
        onAdFailedToLoad: (_) => _interstitial = null,
      ),
    );
  }

  /// Shows a rewarded ad. Returns true when HD should be unlocked: either the user
  /// earned the reward, or no ad was available (we never block the user on ad failure).
  Future<bool> showRewarded() async {
    final ad = _rewarded;
    if (ad == null) {
      _loadRewarded();
      return true;
    }
    _rewarded = null;
    final done = Completer<bool>();
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) => adShowing.value = true,
      onAdDismissedFullScreenContent: (a) {
        adShowing.value = false;
        a.dispose();
        _loadRewarded();
        if (!done.isCompleted) done.complete(earned);
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        adShowing.value = false;
        a.dispose();
        _loadRewarded();
        if (!done.isCompleted) done.complete(true);
      },
    );
    ad.show(onUserEarnedReward: (_, __) => earned = true);
    return done.future;
  }

  /// Called after each successful download. Shows an interstitial on every Nth download,
  /// never in the very first session, at most once per minute.
  void onDownloadCompleted(int downloadCount) {
    if (Store.adsRemoved || !_initialized) return;
    if (Store.sessions <= 1) return;
    if (downloadCount % Config.interstitialEveryNDownloads != 0) return;
    final now = DateTime.now();
    if (_lastInterstitial != null && now.difference(_lastInterstitial!) < Config.interstitialMinGap) return;
    final ad = _interstitial;
    if (ad == null) {
      _loadInterstitial();
      return;
    }
    _interstitial = null;
    _lastInterstitial = now;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) => adShowing.value = true,
      onAdDismissedFullScreenContent: (a) {
        adShowing.value = false;
        a.dispose();
        _loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        adShowing.value = false;
        a.dispose();
        _loadInterstitial();
      },
    );
    ad.show();
  }
}

/// Anchored adaptive banner. Renders nothing when ads are removed or unavailable.
class AdaptiveBanner extends ConsumerStatefulWidget {
  const AdaptiveBanner({super.key});
  @override
  ConsumerState<AdaptiveBanner> createState() => _AdaptiveBannerState();
}

class _AdaptiveBannerState extends ConsumerState<AdaptiveBanner> {
  BannerAd? _ad;
  bool _loaded = false;
  bool _requested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_requested || ref.read(adsRemovedProvider)) return;
    _requested = true;
    _load();
  }

  Future<void> _load() async {
    try {
      if (!await ConsentInformation.instance.canRequestAds()) return;
      if (!mounted) return;
      final size = await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(MediaQuery.sizeOf(context).width.truncate());
      if (size == null || !mounted) return;
      final ad = BannerAd(
        adUnitId: Config.bannerUnit,
        size: size,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (_) => mounted ? setState(() => _loaded = true) : null,
          onAdFailedToLoad: (a, _) => a.dispose(),
        ),
      );
      _ad = ad;
      await ad.load();
    } catch (_) {}
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(adsRemovedProvider) || !_loaded || _ad == null) return const SizedBox.shrink();
    return SizedBox(width: _ad!.size.width.toDouble(), height: _ad!.size.height.toDouble(), child: AdWidget(ad: _ad!));
  }
}
