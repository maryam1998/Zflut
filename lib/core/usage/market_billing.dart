// 📁 مسیر: lib/core/usage/market_billing.dart
//
// 🛒 اتصالِ صفحه‌ی پلن‌ها به پرداختِ بازار (Poolakey) و مایکت.
// جریان: /api/iap/start (در PlansPage) → خرید در مارکت → /api/iap/verify → consume → تازه‌سازیِ Pro
// اگر اپ وسطِ کار بسته شود یا اینترنت قطع شود، خریدِ مصرف‌نشده در اجرای بعدی دوباره تأیید می‌شود.
// کلیدها: --dart-define=BAZAAR_RSA_KEY=…  و  --dart-define=MYKET_RSA_KEY=…

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show appFlavor;
import 'package:flutter_poolakey/flutter_poolakey.dart';
import 'package:myket_iap/myket_iap.dart';
import 'package:myket_iap/util/iab_result.dart';
import 'package:myket_iap/util/inventory.dart';
import 'package:myket_iap/util/purchase.dart';

import '../auth/worker_auth.dart';
import '../tts/tts_config.dart';
import 'plans_page.dart';

/// کاربر خودش از صفحه‌ی پرداخت برگشت.
class MarketCancelled implements Exception {
  const MarketCancelled();
}

/// پول داده شده ولی سرور هنوز تأیید نکرده (دفعه‌ی بعد خودکار تکرار می‌شود).
class MarketPending implements Exception {
  const MarketPending();
}

class _Owned {
  final String sku;
  final String token;
  final String payload;
  final Future<void> Function() consume;
  const _Owned(this.sku, this.token, this.payload, this.consume);
}

class MarketBilling {
  MarketBilling._();

  static const String _bazaarKey = String.fromEnvironment('BAZAAR_RSA_KEY');
  static const String _myketKey = String.fromEnvironment('MYKET_RSA_KEY');

  static bool _ready = false;

  static String get _market {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return '';
    if (appFlavor == 'bazaar' && _bazaarKey.isNotEmpty) return 'bazaar';
    if (appFlavor == 'myket' && _myketKey.isNotEmpty) return 'myket';
    return '';
  }

  /// در main صدا زده می‌شود. نسخه‌ی store/وب یا بدونِ کلید: هیچ کاری نمی‌کند.
  static Future<void> start() async {
    if (_market.isEmpty) return;
    PlansConfig.onPurchase = _buy;
    try {
      await WorkerAuth.ensureFresh();
      await recover();
    } catch (e) {
      debugPrint('MarketBilling.start: $e');
    }
  }

  static Future<void> _connect() async {
    if (_ready) return;
    if (_market == 'bazaar') {
      final done = Completer<bool>();
      void finish(bool ok) {
        _ready = ok;
        if (!done.isCompleted) done.complete(ok);
      }

      await FlutterPoolakey.connect(
        _bazaarKey,
        onSucceed: () => finish(true),
        onFailed: () => finish(false),
        onDisconnected: () => finish(false),
      );
      if (!await done.future.timeout(const Duration(seconds: 15))) {
        throw Exception('bazaar: connect failed');
      }
    } else {
      final IabResult? r = await MyketIAP.init(rsaKey: _myketKey);
      if (r == null || r.isFailure()) {
        throw Exception('myket: init failed ${r?.mMessage}');
      }
      _ready = true;
    }
  }

  static _Owned _bazaarOwned(PurchaseInfo p) => _Owned(
        p.productId,
        p.purchaseToken,
        p.payload,
        () async => FlutterPoolakey.consume(p.purchaseToken),
      );

  static _Owned _myketOwned(Purchase p) => _Owned(
        p.mSku,
        p.mToken,
        p.mDeveloperPayload ?? '',
        () async => MyketIAP.consume(purchase: p),
      );

  static Future<void> _buy(SubscriptionPlan plan, String payload) async {
    await _connect();
    await recover(); // خریدِ مصرف‌نشده‌ی قبلی جلوی خریدِ دوباره را می‌گیرد
    final _Owned owned;
    if (_market == 'bazaar') {
      owned = _bazaarOwned(
          await FlutterPoolakey.purchase(plan.sku, payload: payload));
    } else {
      final res =
          await MyketIAP.launchPurchaseFlow(sku: plan.sku, payload: payload);
      final IabResult? r = res[MyketIAP.RESULT];
      final Purchase? p = res[MyketIAP.PURCHASE];
      if (r != null && (r.mResponse == 1 || r.mResponse == -1005)) {
        throw const MarketCancelled();
      }
      if (r == null || r.isFailure() || p == null) {
        throw Exception('myket: purchase failed ${r?.mMessage}');
      }
      owned = _myketOwned(p);
    }
    if (!await _verifyAndConsume(owned)) throw const MarketPending();
  }

  /// خریدهای پرداخت‌شده ولی مصرف‌نشده را دوباره تأیید می‌کند.
  static Future<void> recover() async {
    if (_market.isEmpty || WorkerAuth.headers.isEmpty) return;
    try {
      await _connect();
      final list = <_Owned>[];
      if (_market == 'bazaar') {
        final all = await FlutterPoolakey.getAllPurchasedProducts();
        list.addAll(all.map(_bazaarOwned));
      } else {
        final res = await MyketIAP.queryInventory(querySkuDetails: false);
        final Inventory? inv = res[MyketIAP.INVENTORY];
        if (inv != null) {
          for (final Purchase p in inv.mPurchaseMap.values) {
            list.add(_myketOwned(p));
          }
        }
      }
      for (final o in list) {
        if (o.sku.startsWith('pro_')) await _verifyAndConsume(o);
      }
    } catch (e) {
      debugPrint('MarketBilling.recover: $e');
    }
  }

  static Future<bool> _verifyAndConsume(_Owned o) async {
    try {
      Future<Response<dynamic>> once() => Dio().post<dynamic>(
            '${TtsConfig.backendUrl}/api/iap/verify',
            data: {
              'market': _market,
              'sku': o.sku,
              'token': o.token,
              'payload': o.payload,
            },
            options: Options(
              headers: WorkerAuth.headers,
              contentType: 'application/json',
              sendTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 20),
              validateStatus: (_) => true,
            ),
          );
      var res = await once();
      if (res.statusCode == 401) {
        await WorkerAuth.refresh();
        res = await once();
      }
      final d = res.data;
      if (res.statusCode != 200 || d is! Map || d['ok'] != true) {
        debugPrint('iap/verify: HTTP ${res.statusCode} $d');
        return false;
      }
    } catch (e) {
      debugPrint('iap/verify: $e');
      return false;
    }
    try {
      await o.consume();
    } catch (e) {
      debugPrint('consume: $e'); // دفعه‌ی بعد؛ سرور خریدِ تکراری را دوباره حساب نمی‌کند
    }
    await WorkerAuth.refresh();
    return true;
  }
}
