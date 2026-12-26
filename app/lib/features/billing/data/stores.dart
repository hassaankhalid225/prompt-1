import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/billing/domain/billing.dart';
import 'package:url_launcher/url_launcher.dart';

/// The public keys of RevenueCat for each store. They may be in the app.
const _apple = String.fromEnvironment('REVENUECAT_APPLE_KEY');
const _google = String.fromEnvironment('REVENUECAT_GOOGLE_KEY');

/// For testers: a store without a store, against a server that allows it.
const _sample = bool.fromEnvironment('STORE_SIMULATED');

/// The store of this device, or null where plans cannot be bought.
StoreBilling? storeOfDevice(BillingServer? server) {
  if (kIsWeb || server == null) return null;
  final channel = switch (defaultTargetPlatform) {
    TargetPlatform.iOS => PayChannel.appStore,
    TargetPlatform.android => PayChannel.playStore,
    _ => null,
  };
  if (channel == null) return null;
  final key = channel == PayChannel.appStore ? _apple : _google;
  if (key.isNotEmpty) return RevenueCatStore(channel, key);
  return _sample ? SampleStore(server, channel) : null;
}

/// The App Store and Google Play through RevenueCat. Who bought is the
/// workspace, so its id is the name of the customer there.
class RevenueCatStore implements StoreBilling {
  RevenueCatStore(this.channel, this._key);

  @override
  final PayChannel channel;
  final String _key;
  final Map<(PlanName, PlanPeriod), StoreProduct> _products = {};

  static const _ids = [
    'tapish_pro_month',
    'tapish_pro_year',
    'tapish_team_month',
    'tapish_team_year',
  ];

  Future<void> _as(String workspaceId) async {
    if (!await Purchases.isConfigured) {
      await Purchases.configure(
        PurchasesConfiguration(_key)..appUserID = workspaceId,
      );
    } else if (await Purchases.appUserID != workspaceId) {
      await Purchases.logIn(workspaceId);
    }
  }

  /// "tapish_pro_month" in the App Store, "tapish_pro_month:month" in Play.
  static String _id(String id) => id.split(':').first;

  @override
  Future<Shop> shop(String workspaceId) async {
    try {
      await _as(workspaceId);
      final found = await Purchases.getProducts(_ids);
      final prices = <PlanPrice>[];
      for (final product in found) {
        final [_, plan, period] = _id(product.identifier).split('_');
        final (name, time) = (PlanName.parse(plan)!, PlanPeriod.parse(period)!);
        _products[(name, time)] = product;
        final digits = Money(0, product.currencyCode).decimals;
        var units = 1;
        for (var i = 0; i < digits; i++) {
          units *= 10;
        }
        prices.add(
          PlanPrice(
            name,
            time,
            Money((product.price * units).round(), product.currencyCode),
            text: product.priceString,
          ),
        );
      }
      return Shop(
        channel: channel,
        seller: channel == PayChannel.appStore ? 'App Store' : 'Google Play',
        prices: prices,
      );
    } on PlatformException {
      throw const ServerTrouble();
    }
  }

  @override
  Future<StoreAnswer> buy(
    String workspaceId,
    PlanName plan,
    PlanPeriod period, {
    PlanName? from,
    PlanPeriod? fromPeriod,
  }) async {
    final old = _products[(from, fromPeriod)];
    try {
      await _as(workspaceId);
      await Purchases.purchase(
        PurchaseParams.storeProduct(
          _products[(plan, period)]!,
          productChangeInfo: old == null || channel != PayChannel.playStore
              ? null
              : StoreProductChangeInfo(_id(old.identifier)),
        ),
      );
      return StoreAnswer.bought;
    } on PlatformException catch (error) {
      return _why(error);
    }
  }

  static StoreAnswer _why(PlatformException error) =>
      switch (PurchasesErrorHelper.getErrorCode(error)) {
        PurchasesErrorCode.purchaseCancelledError => StoreAnswer.left,
        PurchasesErrorCode.paymentPendingError => StoreAnswer.waiting,
        PurchasesErrorCode.receiptAlreadyInUseError ||
        PurchasesErrorCode.productAlreadyPurchasedError =>
          StoreAnswer.otherWorkspace,
        _ => StoreAnswer.failed,
      };

  @override
  Future<StoreAnswer> restore(String workspaceId) async {
    try {
      await _as(workspaceId);
      final info = await Purchases.restorePurchases();
      return info.activeSubscriptions.isEmpty
          ? StoreAnswer.left
          : StoreAnswer.bought;
    } on PlatformException catch (error) {
      return _why(error);
    }
  }

  @override
  Future<bool> manage(String workspaceId) async {
    try {
      await _as(workspaceId);
      final url = (await Purchases.getCustomerInfo()).managementURL;
      return await launchUrl(
        Uri.parse(
          url ??
              (channel == PayChannel.appStore
                  ? 'https://apps.apple.com/account/subscriptions'
                  : 'https://play.google.com/store/account/subscriptions'),
        ),
        mode: LaunchMode.externalApplication,
      );
    } on PlatformException {
      return false;
    }
  }
}

/// Plays a store with the test payments of the server. No money moves.
class SampleStore implements StoreBilling {
  const SampleStore(this._server, this.channel);

  final BillingServer _server;
  @override
  final PayChannel channel;

  @override
  Future<Shop> shop(String workspaceId) async {
    final shop = await _server.shop();
    return Shop(
      channel: channel,
      seller: 'Test store',
      prices: shop?.prices ?? const [],
      test: true,
    );
  }

  @override
  Future<StoreAnswer> buy(
    String workspaceId,
    PlanName plan,
    PlanPeriod period, {
    PlanName? from,
    PlanPeriod? fromPeriod,
  }) async {
    if (from == null) {
      await _server.playStore(workspaceId, plan, period, channel);
    } else {
      await _server.act(
        workspaceId,
        PlanAct.change,
        plan: plan,
        period: period,
      );
    }
    return StoreAnswer.bought;
  }

  @override
  Future<StoreAnswer> restore(String workspaceId) async =>
      (await _server.state(workspaceId)).isPaid
      ? StoreAnswer.bought
      : StoreAnswer.left;

  /// A real store has its own screen for this. Here it cancels.
  @override
  Future<bool> manage(String workspaceId) async {
    await _server.act(workspaceId, PlanAct.cancel);
    return true;
  }
}
