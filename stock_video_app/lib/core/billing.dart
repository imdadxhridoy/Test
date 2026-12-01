import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'analytics.dart';
import 'config.dart';
import 'storage.dart';

class BillingState {
  const BillingState({this.product, this.available = false, this.busy = false, this.message});
  final ProductDetails? product;
  final bool available, busy;
  final String? message;

  /// Always the localized price straight from Google Play.
  String? get price => product?.price;
}

class BillingNotifier extends StateNotifier<BillingState> {
  BillingNotifier(this._adsRemoved) : super(const BillingState()) {
    _init();
  }
  final AdsRemovedNotifier _adsRemoved;
  final _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;

  Future<void> _init() async {
    try {
      _sub = _iap.purchaseStream.listen(_onPurchases, onError: (_) {});
      final ok = await _iap.isAvailable();
      if (!ok) return;
      final r = await _iap.queryProductDetails({Config.removeAdsProductId});
      if (!mounted) return;
      state = BillingState(
        available: true,
        product: r.productDetails.isEmpty ? null : r.productDetails.first,
      );
    } catch (e) {
      debugPrint('Billing init failed: $e');
    }
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      if (p.productID != Config.removeAdsProductId) {
        if (p.pendingCompletePurchase) await _iap.completePurchase(p);
        continue;
      }
      switch (p.status) {
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          _adsRemoved.set(true);
          Analytics.log('remove_ads_purchased');
          if (mounted) state = BillingState(available: state.available, product: state.product, message: 'Ads removed. Thank you!');
        case PurchaseStatus.error:
          if (mounted) state = BillingState(available: state.available, product: state.product, message: 'Purchase failed. Please try again.');
        case PurchaseStatus.pending:
        case PurchaseStatus.canceled:
          if (mounted) state = BillingState(available: state.available, product: state.product);
      }
      if (p.pendingCompletePurchase) await _iap.completePurchase(p);
    }
  }

  Future<void> buy() async {
    final p = state.product;
    if (p == null) return;
    await _iap.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: p));
  }

  Future<void> restore() async {
    try {
      await _iap.restorePurchases();
    } catch (_) {}
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

final billingProvider = StateNotifierProvider<BillingNotifier, BillingState>(
  (ref) => BillingNotifier(ref.read(adsRemovedProvider.notifier)),
);
