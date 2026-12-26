// 📁 مسیر: lib/core/usage/plans_page.dart
//
// 💎 صفحه‌ی «پلن‌های اشتراک Pro» (روی کلِ اپ، بدونِ نیاز به Navigator؛ توسط FreeLimitHost نشان داده می‌شود).
//
//  • ⚠️ هیچ قیمتی در اپ هاردکد نیست. همه‌چیز (قیمت، درصدِ صرفه‌جویی، ماهانه، قیمتِ خط‌خورده و
//    وضعیتِ Early Bird) از `GET /api/plans` خوانده می‌شود؛ کشِ حافظه‌ای ۵ دقیقه.
//  • Early Bird: فقط وقتی `early_bird.active == true` باشد روی پلنِ ۱۲ماهه اعمال می‌شود.
//    شمارنده سمتِ سرور (D1) است و هیچ‌وقت به کاربر نشان داده نمی‌شود.
//  • اتصال به پرداخت: [PlansConfig.onPurchase] را مقدار بده (بازار/مایکت). قبل از صدا زدنِ آن،
//    صفحه خودش `/api/iap/start` را می‌زند (برای Early Bird همین‌جا یک جا رزرو می‌شود) و payload را می‌دهد.
//  • متن‌ها فارسی و انگلیسی‌اند؛ زبان‌های دیگر انگلیسی می‌گیرند.

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../auth/worker_auth.dart';
import '../theme/app_theme_colors.dart';
import '../tts/tts_config.dart';
import 'market_billing.dart';
import 'pro_status.dart';

// ═══════════════════════════════════════════════════════════════════
// مدل‌ها
// ═══════════════════════════════════════════════════════════════════

class SubscriptionPlan {
  /// شناسه‌ی سرور: '1m' | '3m' | '6m' | '12m'
  final String id;

  /// SKU برای مارکت (مثلاً pro_12m یا pro_12m_eb)
  final String sku;
  final int months;

  /// قیمتِ نهایی (تومان) — اگر Early Bird فعال باشد همان قیمتِ ویژه
  final int price;
  final int perMonth;
  final int savePercent;

  /// قیمتِ خط‌خورده (null = بدون خط‌خوردگی)
  final int? originalPrice;
  final bool earlyBird;

  /// برچسبِ کوچکِ سرور برای Early Bird (مثلاً «فقط ۵۰ نفر اول»)
  final String earlyLabel;
  final int earlyCapacity;

  const SubscriptionPlan({
    required this.id,
    required this.sku,
    required this.months,
    required this.price,
    required this.perMonth,
    required this.savePercent,
    this.originalPrice,
    this.earlyBird = false,
    this.earlyLabel = '',
    this.earlyCapacity = 0,
  });
}

class PlansData {
  final List<SubscriptionPlan> plans; // از کوتاه به بلند
  final bool earlyBirdActive;
  const PlansData(this.plans, this.earlyBirdActive);

  static int _int(dynamic v) =>
      v is num ? v.round() : int.tryParse('$v'.replaceAll(RegExp(r'[^\d]'), '')) ?? 0;

  static PlansData parse(Map<String, dynamic> j) {
    final raw = (j['plans'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final eb = j['early_bird'] is Map
        ? Map<String, dynamic>.from(j['early_bird'] as Map)
        : const <String, dynamic>{};
    final ebOn = eb['active'] == true && _int(eb['price']) > 0;

    int monthsOf(String id) =>
        int.tryParse(RegExp(r'^(\d+)m$').firstMatch(id)?.group(1) ?? '') ?? 0;

    // قیمتِ پایه‌ی یک‌ماهه: مبنای «خط‌خورده» و درصدِ صرفه‌جویی
    var base = 0;
    for (final p in raw) {
      if (monthsOf('${p['id']}') == 1) base = _int(p['price']);
    }

    final out = <SubscriptionPlan>[];
    for (final p in raw) {
      final id = '${p['id']}';
      final months = monthsOf(id);
      var price = _int(p['price']);
      if (months <= 0 || price <= 0) continue;

      var sku = 'pro_$id';
      var orig = _int(p['original_price']);
      if (orig <= 0 && months > 1 && base > 0) orig = base * months;
      var per = _int(p['monthly']);
      if (per <= 0) per = (price / months).round();
      var save = _int(p['discount']);
      if (save <= 0 && months > 1 && orig > price) {
        save = ((1 - price / orig) * 100).round();
      }

      var isEb = false;
      var ebLabel = '';
      var ebCap = 0;
      if (ebOn && id == '12m') {
        isEb = true;
        price = _int(eb['price']);
        final ebOrig = _int(eb['original_price']);
        orig = ebOrig > price ? ebOrig : orig;
        per = (price / months).round();
        final sk = '${eb['sku'] ?? ''}';
        sku = sk.isNotEmpty ? sk : 'pro_12m_eb';
        ebLabel = '${eb['label'] ?? ''}';
        ebCap = _int(eb['capacity']);
      }

      out.add(SubscriptionPlan(
        id: id,
        sku: sku,
        months: months,
        price: price,
        perMonth: per,
        savePercent: save,
        originalPrice: orig > price ? orig : null,
        earlyBird: isEb,
        earlyLabel: ebLabel,
        earlyCapacity: ebCap,
      ));
    }
    out.sort((a, b) => a.months.compareTo(b.months));
    return PlansData(out, ebOn);
  }
}

/// مصرفِ سهمیه‌ی رایگانِ یک بخش (از GET /api/usage؛ سقف‌ها فقط سمتِ سرورند).
class FreeUsageItem {
  final String feature;
  final int used;
  final int limit;
  const FreeUsageItem(this.feature, this.used, this.limit);
  bool get exhausted => used >= limit;
  int get remaining => limit > used ? limit - used : 0;
}

/// سرور گفت Early Bird دیگر در دسترس نیست (پر شده یا قبلاً استفاده شده).
class PlansEarlyBirdGone implements Exception {
  const PlansEarlyBirdGone();
}

class PlansApi {
  PlansApi._();

  static const Duration ttl = Duration(minutes: 5);
  static PlansData? _cache;
  static DateTime? _at;
  static Future<PlansData>? _inflight;

  static bool get _fresh =>
      _cache != null && _at != null && DateTime.now().difference(_at!) < ttl;

  static void invalidate() => _at = null;

  /// پلن‌ها را از سرور می‌خواند (کش ۵ دقیقه‌ای). اگر شبکه خطا داد و کشِ قدیمی هست، همان را برمی‌گرداند.
  static Future<PlansData> load({bool force = false}) {
    if (!force && _fresh) return Future.value(_cache!);
    return _inflight ??= _fetch().whenComplete(() => _inflight = null);
  }

  static Future<Response<dynamic>> _get() => Dio().get<dynamic>(
        '${TtsConfig.backendUrl}/api/plans',
        options: Options(
          headers: WorkerAuth.headers,
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
          validateStatus: (_) => true,
        ),
      );

  static Future<PlansData> _fetch() async {
    try {
      await WorkerAuth.ensureFresh();
      var res = await _get();
      if (res.statusCode == 401) {
        await WorkerAuth.refresh();
        res = await _get();
      }
      final d = res.data;
      if (res.statusCode == 200 && d is Map) {
        final data = PlansData.parse(Map<String, dynamic>.from(d));
        if (data.plans.isNotEmpty) {
          _cache = data;
          _at = DateTime.now();
          return data;
        }
      }
      throw Exception('plans: HTTP ${res.statusCode}');
    } catch (e) {
      debugPrint('PlansApi.load: $e');
      if (_cache != null) return _cache!; // کشِ قدیمی بهتر از هیچ
      rethrow;
    }
  }

  static const List<String> _usageOrder = ['ytsub', 'live', 'magnifier', 'import'];

  /// سهمیه‌ی رایگانِ کاربر (فقط بخش‌هایی که سقفِ رایگان > ۰ دارند). برای Pro یا خطا: لیستِ خالی.
  static Future<List<FreeUsageItem>> loadUsage() async {
    Future<Response<dynamic>> once() => Dio().get<dynamic>(
          '${TtsConfig.backendUrl}/api/usage',
          options: Options(
            headers: WorkerAuth.headers,
            sendTimeout: const Duration(seconds: 8),
            receiveTimeout: const Duration(seconds: 8),
            validateStatus: (_) => true,
          ),
        );
    try {
      await WorkerAuth.ensureFresh();
      var res = await once();
      if (res.statusCode == 401) {
        await WorkerAuth.refresh();
        res = await once();
      }
      final d = res.data;
      if (res.statusCode != 200 || d is! Map || d['pro'] == true) return const [];
      final f = d['features'];
      if (f is! Map) return const [];
      final out = <FreeUsageItem>[];
      for (final k in _usageOrder) {
        final e = f[k];
        if (e is! Map) continue;
        final limit = PlansData._int(e['limit']);
        if (limit <= 0) continue; // بخشِ «کلاً Pro» — نوار ندارد
        out.add(FreeUsageItem(k, PlansData._int(e['used']), limit));
      }
      return out;
    } catch (e) {
      debugPrint('PlansApi.loadUsage: $e');
      return const [];
    }
  }

  /// شروعِ خرید: payload می‌دهد. برای Early Bird همین‌جا یک جا (رزرو) برای کاربر نگه داشته می‌شود.
  static Future<String> startPurchase(SubscriptionPlan plan) async {
    Future<Response<dynamic>> once() => Dio().post<dynamic>(
          '${TtsConfig.backendUrl}/api/iap/start',
          data: {'sku': plan.sku},
          options: Options(
            headers: WorkerAuth.headers,
            contentType: 'application/json',
            sendTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 10),
            validateStatus: (_) => true,
          ),
        );
    await WorkerAuth.ensureFresh();
    var res = await once();
    if (res.statusCode == 401) {
      await WorkerAuth.refresh();
      res = await once();
    }
    final d = res.data;
    if (res.statusCode == 200 && d is Map && d['payload'] is String) {
      return d['payload'] as String;
    }
    final code = d is Map ? '${d['code']}' : '';
    if (code == 'early_bird_full' || code == 'early_bird_used') {
      invalidate();
      throw const PlansEarlyBirdGone();
    }
    throw Exception('iap/start: HTTP ${res.statusCode} $code');
  }
}

class PlansConfig {
  PlansConfig._();

  /// 🔌 نقطه‌ی اتصال به پرداخت (بازار / مایکت). [payload] را باید به خریدِ مارکت بدهی
  /// (developerPayload) و بعدِ خرید، /api/iap/verify را صدا بزنی. بعدِ موفقیت وضعیتِ Pro از Worker عوض می‌شود.
  static Future<void> Function(SubscriptionPlan plan, String payload)?
      onPurchase;
}

// ═══════════════════════════════════════════════════════════════════
// متن‌ها
// ═══════════════════════════════════════════════════════════════════

class _T {
  final bool fa;
  const _T(this.fa);

  String get title => fa
      ? 'Pro؛ پلتفرم جامع یادگیری و مکالمه AI'
      : 'Pro — the complete learning and AI conversation platform';
  String get subtitle => fa
      ? 'پشتیبانی از ۱۶ زبان • سناریوهای واقعی، مکالمه تصویری و ترجمه'
      : 'Supports 16 languages • real scenarios, video calls and translation';
  String get best => fa ? 'محبوب‌ترین' : 'Most popular';
  String get toman => fa ? 'تومان' : 'Toman';
  String get perMonthSuffix => fa ? 'تومان / ماه' : 'Toman / month';
  String get close => fa ? 'بستن' : 'Close';
  String get soon =>
      fa ? 'پرداخت به‌زودی فعال می‌شود.' : 'Payment will be available soon.';
  String get failed => fa
      ? 'خطا در شروع پرداخت. دوباره تلاش کنید.'
      : 'Could not start the payment. Please try again.';
  String get priceUpdated => fa
      ? 'قیمت‌ها به‌روز شد. دوباره روی خرید بزنید.'
      : 'Prices were updated. Tap buy again.';
  String get loadFailed => fa
      ? 'دریافت قیمت‌ها ممکن نشد. اینترنت را بررسی کنید.'
      : 'Could not load prices. Check your connection.';
  String get retry => fa ? 'تلاش دوباره' : 'Retry';

  String get usageTitle => fa ? 'سهمیه‌ی رایگان شما' : 'Your free usage';
  String get exhausted => fa ? 'سهمیه تمام شد' : 'Limit reached';
  String usageUsed(int used, int limit) => fa
      ? 'مصرف: ${_digits('$used', true)} از ${_digits('$limit', true)}'
      : 'Used: $used of $limit';
  String remaining(int n) =>
      fa ? 'باقی‌مانده: ${_digits('$n', true)}' : 'Remaining: $n';
  String usageName(String f) {
    switch (f) {
      case 'ytsub':
        return fa ? 'ترجمه‌ی یوتیوب' : 'YouTube translation';
      case 'live':
        return fa ? 'ترجمه‌ی زنده‌ی صدا و تصویر' : 'Live audio and screen translation';
      case 'magnifier':
        return fa ? 'ذره‌بین' : 'Magnifier';
      case 'import':
        return fa ? 'ایمپورت PDF، عکس، لینک و متن' : 'Import PDF, photo, link and text';
      default:
        return f;
    }
  }

  String save(int pct) => fa
      ? '${_digits('$pct', true)}٪ صرفه‌جویی'
      : 'Save $pct%';
  String earlyBadge(int cap) => fa
      ? 'پیشنهاد ویژه ${_digits('${cap > 0 ? cap : 50}', true)} نفر اول'
      : 'Special offer — first ${cap > 0 ? cap : 50} people';

  String cardName(int months) {
    switch (months) {
      case 1:
        return fa ? 'اشتراک یک ماهه' : '1-month plan';
      case 3:
        return fa ? 'اشتراک سه ماهه' : '3-month plan';
      case 6:
        return fa ? 'اشتراک شش ماهه' : '6-month plan';
      case 12:
        return fa ? 'اشتراک یک ساله (پرفروش)' : '1-year plan (best seller)';
      default:
        return fa
            ? 'اشتراک ${_digits('$months', true)} ماهه'
            : '$months-month plan';
    }
  }

  String shortName(int months) {
    switch (months) {
      case 1:
        return fa ? 'یک ماهه' : '1 month';
      case 3:
        return fa ? 'سه ماهه' : '3 months';
      case 6:
        return fa ? 'شش ماهه' : '6 months';
      case 12:
        return fa ? 'یک ساله' : '1 year';
      default:
        return fa ? '${_digits('$months', true)} ماهه' : '$months months';
    }
  }

  String buy(String plan, String price) =>
      fa ? 'خرید اشتراک $plan – $price تومان' : 'Get $plan – $price Toman';

  /// کارت‌های ویژگی: (آیکون، عنوان، توضیح).
  /// «+» داخلِ ایزوله‌ی LTR است تا بعد از عدد بیاید (۳٬۷۰۰+) نه قبلش.
  List<(IconData, String, String)> get features => [
        (
          Icons.forum_outlined,
          fa
              ? '${_ltr('${_money(3700, true)}+')} مکالمه در سناریوهای مختلف و تمرین تعاملی'
              : '${_ltr('${_money(3700, false)}+')} conversations across scenarios, with interactive practice',
          fa
              ? 'بر اساس استاندارد CEFR (A1 تا C2) و مقطع تحصیلی'
              : 'Based on the CEFR standard (A1–C2) and school stages',
        ),
        (
          Icons.menu_book_outlined,
          fa
              ? 'دیکشنری هوشمند ${_ltr('${_money(17000, true)}+')} لغت دسته‌بندی‌شده بر اساس سطح و موضوع'
              : 'Smart dictionary: ${_ltr('${_money(17000, false)}+')} words organized by level and topic',
          fa
              ? 'گرامر، لایتر، دیکشنری شخصی + مثال‌های متنوع و کاربردی'
              : 'Grammar, Leitner, personal dictionary + varied, practical examples',
        ),
        (
          Icons.translate_rounded,
          fa
              ? 'مترجم همه‌کاره: PDF، عکس، ویدیو، متن، صدا، یوتیوب و SRT'
              : 'All-in-one translator: PDF, photo, video, text, audio, YouTube and SRT',
          fa
              ? 'ترجمه‌ی فوری و لحظه‌ای + تحلیل و ذخیره لغات'
              : 'Instant live translation + analysis and word saving',
        ),
        (
          Icons.smart_toy_outlined,
          fa
              ? 'مکالمه و تمرین زنده با AI درباره هر محتوا'
              : 'Live conversation and practice with AI about any content',
          fa
              ? 'تصحیح خطا و تلفظ، شخصیت‌سازی، ترجمه‌ی زنده، تحلیل و استخراج لغات'
              : 'Error and pronunciation correction, personas, live translation, word analysis and extraction',
        ),
        (
          Icons.auto_stories_outlined,
          fa ? 'ساخت داستان اختصاصی با AI' : 'Custom story creation with AI',
          fa
              ? 'بر اساس لغات انتخابی شما و لایتر شخصی'
              : 'Based on your chosen words and personal Leitner',
        ),
      ];
}

/// ایزوله‌ی LTR (LRI … PDI)
String _ltr(String s) => '\u2066$s\u2069';

String _digits(String s, bool fa) {
  if (!fa) return s;
  const d = '۰۱۲۳۴۵۶۷۸۹';
  return s.replaceAllMapped(RegExp(r'\d'), (m) => d[int.parse(m[0]!)]);
}

String _money(int v, bool fa) {
  final s = v.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(fa ? '٬' : ',');
    b.write(s[i]);
  }
  return _digits(b.toString(), fa);
}

// ═══════════════════════════════════════════════════════════════════
// صفحه
// ═══════════════════════════════════════════════════════════════════

/// صفحه‌ی تمام‌صفحه‌ی پلن‌ها. [onClose] برای بستن.
class PlansPage extends StatefulWidget {
  final VoidCallback onClose;
  const PlansPage({super.key, required this.onClose});

  @override
  State<PlansPage> createState() => _PlansPageState();
}

class _PlansPageState extends State<PlansPage> {
  PlansData? _data;
  bool _loading = true;
  bool _failed = false;
  String _sel = '12m';
  bool _busy = false;
  String? _msg; // پیامِ کوتاه بالای دکمه‌ی خرید
  List<FreeUsageItem> _usage = const [];

  @override
  void initState() {
    super.initState();
    _load();
    PlansApi.loadUsage().then((u) {
      if (mounted) setState(() => _usage = u);
    });
  }

  Future<void> _load({bool force = false}) async {
    setState(() {
      _loading = _data == null;
      _failed = false;
    });
    try {
      final d = await PlansApi.load(force: force);
      if (!mounted) return;
      setState(() {
        _data = d;
        _loading = false;
        if (!d.plans.any((p) => p.id == _sel)) _sel = d.plans.last.id;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = _data == null;
      });
    }
  }

  SubscriptionPlan? get _plan {
    final d = _data;
    if (d == null) return null;
    for (final p in d.plans) {
      if (p.id == _sel) return p;
    }
    return d.plans.isEmpty ? null : d.plans.last;
  }

  Future<void> _buy(_T t) async {
    final plan = _plan;
    if (plan == null) return;
    final hook = PlansConfig.onPurchase;
    if (hook == null) {
      setState(() => _msg = t.soon);
      return;
    }
    setState(() {
      _busy = true;
      _msg = null;
    });
    try {
      final payload = await PlansApi.startPurchase(plan);
      await hook(plan, payload);
      PlansApi.invalidate();
      if (mounted && ProStatus.isPro) widget.onClose();
    } on MarketCancelled {
      // کاربر منصرف شد
    } on MarketPending {
      if (mounted) {
        setState(() => _msg = t.fa
            ? 'پرداخت ثبت شد؛ فعال‌سازی با باز کردنِ دوباره‌ی اپ انجام می‌شود.'
            : 'Payment received. It will activate when you reopen the app.');
      }
    } on PlansEarlyBirdGone {
      await _load(force: true);
      if (mounted) setState(() => _msg = t.priceUpdated);
    } catch (e) {
      debugPrint('PlansPage._buy: $e');
      if (mounted) setState(() => _msg = t.failed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final lang = Localizations.maybeLocaleOf(context)?.languageCode ?? 'fa';
    final fa = lang == 'fa';
    final t = _T(fa);
    final plan = _plan;
    final plans = _data?.plans.reversed.toList() ?? const <SubscriptionPlan>[];

    return Directionality(
      textDirection: fa ? TextDirection.rtl : TextDirection.ltr,
      child: Material(
        color: c.paper,
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: IconButton(
                        tooltip: t.close,
                        icon: Icon(Icons.close_rounded, color: c.inkSoft),
                        onPressed: widget.onClose,
                      ),
                    ),
                    Center(
                      child: Image.asset(
                        'assets/mascot/all_ling_one_logo.png',
                        height: 110,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) =>
                            const Text('💎', style: TextStyle(fontSize: 44)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(t.title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: c.ink,
                            fontSize: 20,
                            height: 1.4,
                            fontWeight: FontWeight.w900)),
                    const SizedBox(height: 6),
                    Text(t.subtitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: c.inkSoft, fontSize: 12.5, height: 1.5)),
                    const SizedBox(height: 16),
                    for (final f in t.features)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _FeatureCard(icon: f.$1, title: f.$2, sub: f.$3),
                      ),
                    const SizedBox(height: 14),
                    if (_usage.isNotEmpty) ...[
                      _UsageCard(items: _usage, t: t),
                      const SizedBox(height: 16),
                    ],
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_failed)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Column(
                          children: [
                            Text(t.loadFailed,
                                textAlign: TextAlign.center,
                                style: TextStyle(color: c.inkSoft)),
                            const SizedBox(height: 10),
                            OutlinedButton(
                                onPressed: () => _load(force: true),
                                child: Text(t.retry)),
                          ],
                        ),
                      )
                    else
                      for (final p in plans)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _PlanCard(
                            plan: p,
                            t: t,
                            fa: fa,
                            selected: p.id == _sel,
                            isTop: p.id == plans.first.id,
                            onTap: () => setState(() {
                              _sel = p.id;
                              _msg = null;
                            }),
                          ),
                        ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                decoration: BoxDecoration(
                  color: c.surface,
                  border: Border(top: BorderSide(color: c.cardBorder)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_msg != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(_msg!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: c.rose,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700)),
                      ),
                    SizedBox(
                      height: 50,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: c.gold,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: (_busy || plan == null) ? null : () => _buy(t),
                        child: _busy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2.4, color: Colors.white),
                              )
                            : Text(
                                plan == null
                                    ? '…'
                                    : t.buy(t.shortName(plan.months),
                                        _money(plan.price, fa)),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String sub;
  const _FeatureCard(
      {required this.icon, required this.title, required this.sub});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.cardBorder),
      ),
      child: Row(
        children: [
          Icon(icon, size: 30, color: c.gold),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        color: c.ink,
                        fontSize: 14,
                        height: 1.5,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text(sub,
                    style: TextStyle(
                        color: c.inkSoft, fontSize: 12, height: 1.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UsageCard extends StatelessWidget {
  final List<FreeUsageItem> items;
  final _T t;
  const _UsageCard({required this.items, required this.t});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    const red = Color(0xFFB91C1C);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t.usageTitle,
              style: TextStyle(
                  color: c.inkSoft, fontSize: 12.5, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          for (final it in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(t.usageName(it.feature),
                            style: TextStyle(
                                color: c.ink,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700)),
                      ),
                      Text(t.usageUsed(it.used, it.limit),
                          style: TextStyle(
                              color: it.exhausted ? red : c.inkSoft,
                              fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      height: 26,
                      child: Stack(
                        children: [
                          Positioned.fill(
                              child: ColoredBox(color: c.cardBorder.withOpacity(0.45))),
                          FractionallySizedBox(
                            alignment: AlignmentDirectional.centerStart,
                            widthFactor:
                                (it.used / it.limit).clamp(0.0, 1.0).toDouble(),
                            child: ColoredBox(color: it.exhausted ? red : c.gold),
                          ),
                          Positioned.fill(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  it.exhausted ? t.exhausted : t.remaining(it.remaining),
                                  style: TextStyle(
                                      color: it.exhausted ? Colors.white : c.ink,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final SubscriptionPlan plan;
  final _T t;
  final bool fa;
  final bool selected;
  final bool isTop; // یک‌ساله (بالای لیست)
  final VoidCallback onTap;

  const _PlanCard({
    required this.plan,
    required this.t,
    required this.fa,
    required this.selected,
    required this.isTop,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;

    String? badge;
    Color badgeColor = c.gold;
    if (plan.earlyBird) {
      badge = t.earlyBadge(plan.earlyCapacity);
      badgeColor = const Color(0xFFD64545);
    } else if (isTop && plan.savePercent > 0) {
      badge = '${t.best} — ${t.save(plan.savePercent)}';
    } else if (plan.savePercent > 0) {
      badge = t.save(plan.savePercent);
      badgeColor = c.gold;
    }

    final perMonthColor = plan.earlyBird || isTop ? c.gold : c.ink;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
            decoration: BoxDecoration(
              color: selected ? c.surfaceRead : c.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: selected ? c.gold : c.cardBorder,
                  width: selected ? 2 : 1),
            ),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: selected ? c.gold : c.inkSoft,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.cardName(plan.months),
                          style: TextStyle(
                              color: c.ink,
                              fontSize: 15,
                              fontWeight: FontWeight.w800)),
                      if (plan.months > 1) ...[
                        const SizedBox(height: 3),
                        Text.rich(TextSpan(children: [
                          TextSpan(
                              text: _money(plan.perMonth, fa),
                              style: TextStyle(
                                  color: perMonthColor,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w900)),
                          TextSpan(
                              text: ' ${t.perMonthSuffix}',
                              style:
                                  TextStyle(color: c.inkSoft, fontSize: 12.5)),
                        ])),
                      ],
                      if (plan.earlyBird && plan.earlyLabel.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(plan.earlyLabel,
                            style: const TextStyle(
                                color: Color(0xFFD64545),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800)),
                      ],
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text.rich(TextSpan(children: [
                      TextSpan(
                          text: _money(plan.price, fa),
                          style: TextStyle(
                              color: c.ink,
                              fontSize: 17,
                              fontWeight: FontWeight.w900)),
                      TextSpan(
                          text: ' ${t.toman}',
                          style: TextStyle(color: c.ink, fontSize: 12.5)),
                    ])),
                    if (plan.originalPrice != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          '${_money(plan.originalPrice!, fa)} ${t.toman}',
                          style: TextStyle(
                            color: c.inkSoft,
                            fontSize: 12.5,
                            decoration: TextDecoration.lineThrough,
                            decorationColor: const Color(0xFFD64545),
                            decorationThickness: 2,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (badge != null)
            PositionedDirectional(
              top: -11,
              start: 16,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(badge,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800)),
              ),
            ),
        ],
      ),
    );
  }
}
