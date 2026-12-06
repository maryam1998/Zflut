// 📁 مسیر: lib/core/usage/plans_page.dart
//
// 💎 صفحه‌ی «پلن‌های اشتراک Pro» (روی کلِ اپ، بدونِ نیاز به Navigator؛ توسط FreeLimitHost نشان داده می‌شود).
//
//  • قیمت‌ها فقط در [PlansConfig] هستند؛ ماهیانه/صرفه‌جویی/قیمتِ خط‌خورده خودکار حساب می‌شوند.
//  • اتصال به درگاه پرداخت: [PlansConfig.onPurchase] را بعداً مقدار بده. تا وقتی null است،
//    دکمه‌ی خرید فقط پیامِ «پرداخت به‌زودی فعال می‌شود» نشان می‌دهد.
//  • متن‌ها فارسی و انگلیسی‌اند؛ زبان‌های دیگر انگلیسی می‌گیرند.

import 'package:flutter/material.dart';

import '../theme/app_theme_colors.dart';

enum PlanId { monthly, quarterly, semiannual, annual }

class SubscriptionPlan {
  final PlanId id;
  final int months;
  final int price; // تومان

  const SubscriptionPlan(this.id, this.months, this.price);

  /// قیمتِ ماهیانه‌ی معادل (گردشده)
  int get perMonth => (price / months).round();

  /// قیمتِ همین مدت اگر ماه‌به‌ماه خریده شود
  int get listPrice => PlansConfig.monthlyPrice * months;

  /// درصدِ صرفه‌جویی نسبت به خریدِ ماهانه (۰ برای پلنِ ماهانه)
  int get savePercent =>
      months == 1 ? 0 : ((1 - price / listPrice) * 100).round();
}

class PlansConfig {
  PlansConfig._();

  static const int monthlyPrice = 299000;

  static const List<SubscriptionPlan> plans = [
    SubscriptionPlan(PlanId.monthly, 1, 299000),
    SubscriptionPlan(PlanId.quarterly, 3, 829000),
    SubscriptionPlan(PlanId.semiannual, 6, 1590000),
    SubscriptionPlan(PlanId.annual, 12, 2900000),
  ];

  /// 🔌 نقطه‌ی اتصال به پرداخت (درگاه / بازار / مایکت …). بعد از پرداختِ موفق،
  /// وضعیتِ Pro باید از سمتِ Worker عوض شود (ProStatus.pro).
  static Future<void> Function(SubscriptionPlan plan)? onPurchase;
}

class _T {
  final bool fa;
  const _T(this.fa);

  String get title => fa ? 'Pro؛ یادگیری بدونِ سقف' : 'Pro — learn without limits';
  String get subtitle => fa
      ? 'همه‌ی محتوا و ابزارهای هوشمند، یک‌جا'
      : 'All content and smart tools in one place';
  String get best => fa ? 'بیشترین صرفه‌جویی' : 'Best value';
  String get popular => fa ? 'پرفروش‌ترین' : 'Best seller';
  String get perMonth => fa ? 'ماهی' : 'per month';
  String get toman => fa ? 'تومان' : 'Toman';
  String get save => fa ? 'صرفه‌جویی' : 'Save';
  String get soon => fa
      ? 'پرداخت به‌زودی فعال می‌شود.'
      : 'Payment will be available soon.';
  String get close => fa ? 'بستن' : 'Close';

  String name(PlanId id) {
    switch (id) {
      case PlanId.monthly:
        return fa ? 'یک ماهه' : '1 month';
      case PlanId.quarterly:
        return fa ? 'سه ماهه' : '3 months';
      case PlanId.semiannual:
        return fa ? 'شش ماهه' : '6 months';
      case PlanId.annual:
        return fa ? 'یک ساله' : '1 year';
    }
  }

  String buy(String plan, String price) =>
      fa ? 'خرید اشتراک $plan — $price تومان' : 'Get $plan — $price Toman';

  String get cmpTitle =>
      fa ? 'با Pro چه چیزهایی باز می‌شود؟' : 'What you unlock with Pro';
  String get cmpFeature => fa ? 'قابلیت' : 'Feature';
  String get cmpFree => fa ? 'رایگان' : 'Free';
  String perDay(String amount) => fa
      ? 'یعنی روزی حدود $amount تومان؛ کمتر از یک فنجان قهوه ☕'
      : 'That is about $amount Toman a day — less than a cup of coffee ☕';

  /// ردیف‌های جدول مقایسه: (قابلیت، رایگان، Pro). '✓' و '✗' آیکون می‌شوند؛ بقیه متن‌اند.
  /// ⚠️ عددهای رایگان با wrangler.toml یکی‌اند: ترجمه‌ی زنده/ذره‌بین ۲ بارِ آزمایشی، ایمپورت ۲ بار.
  List<(String, String, String)> get rows => fa
      ? const [
          ('مکالمه', '۱ موضوع (A1)', '+۳٬۷۰۰ مکالمه (A1 تا C2)'),
          ('لغات و دیکشنری', '۳۰ لغت', '+۱۷٬۰۰۰ لغت و اصطلاح'),
          ('مثال‌ساز هوشمند', '✗', '✓'),
          ('تمرین مکالمه‌محور', '۱ موضوع', '✓'),
          ('تمرین شنیداری، ساخت سؤال و نوشتن پیام و ایمیل', '✗', '✓'),
          ('ترجمه‌ی زنده‌ی صدا و تصویر (یوتیوب، فیلم و هر اپ)', '۲ بار آزمایشی', '✓'),
          ('گفتگو و بحث با AI درباره‌ی ویدیوی یوتیوب، ویدیوهای زنده و جمله‌های انتخاب‌شده', '✗', '✓'),
          ('چت و تماس تصویری با AI، همراه تصحیح خطا', '✗', '✓'),
          ('داستان‌ساز و گرامر AI', '✗', '✓'),
          ('ایمپورت PDF، عکس، لینک و متن', '۲ بار', '✓'),
          ('ترجمه‌ی زیرنویس (SRT)', '✓', '✓'),
        ]
      : const [
          ('Conversations', '1 topic (A1)', '3,700+ dialogues (A1–C2)'),
          ('Words and dictionary', '30 words', '17,000+ words and phrases'),
          ('Smart example maker', '✗', '✓'),
          ('Conversation practice', '1 topic', '✓'),
          ('Listening, question-building and message/email writing practice', '✗', '✓'),
          ('Live translation of audio and screen (YouTube, films, any app)', '2 trial uses', '✓'),
          ('AI discussion about YouTube videos, live videos and selected sentences', '✗', '✓'),
          ('AI chat and video call, with corrections', '✗', '✓'),
          ('Story maker and AI grammar', '✗', '✓'),
          ('Import PDF, photo, link and text', '2 times', '✓'),
          ('Subtitle translation (SRT)', '✓', '✓'),
        ];

  List<(IconData, String)> get perks => [
        (
          Icons.menu_book_rounded,
          fa
              ? 'همه‌ی لغات: دیکشنری من، Slang و Vocabulary in use'
              : 'All words: My Dictionary, Slang and Vocabulary in use'
        ),
        (
          Icons.forum_rounded,
          fa
              ? 'همه‌ی موضوع‌ها و سطح‌های مکالمه، از A1 تا C2'
              : 'Every conversation topic and level, A1 to C2'
        ),
        (
          Icons.school_rounded,
          fa
              ? 'محتوای کاملِ مقطع‌های تحصیلی (Education stage)'
              : 'Full Education stage content'
        ),
        (
          Icons.auto_awesome_rounded,
          fa
              ? 'داستان‌ساز، گرامر هوشمند، مثال‌ساز و تماس تصویری با AI'
              : 'Story maker, smart grammar, example maker and AI video call'
        ),
        (
          Icons.search_rounded,
          fa ? 'جستجو در کلِ کتابخانه' : 'Search the whole library'
        ),
      ];
}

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

/// صفحه‌ی تمام‌صفحه‌ی پلن‌ها. [onClose] برای بستن.
class PlansPage extends StatefulWidget {
  final VoidCallback onClose;
  const PlansPage({super.key, required this.onClose});

  @override
  State<PlansPage> createState() => _PlansPageState();
}

class _PlansPageState extends State<PlansPage> {
  PlanId _sel = PlanId.annual;
  bool _busy = false;
  bool _soon = false;

  SubscriptionPlan get _plan =>
      PlansConfig.plans.firstWhere((p) => p.id == _sel);

  Future<void> _buy() async {
    final hook = PlansConfig.onPurchase;
    if (hook == null) {
      setState(() => _soon = true);
      return;
    }
    setState(() {
      _busy = true;
      _soon = false;
    });
    try {
      await hook(_plan);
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
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [c.gold, c.goldSoft],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: const Center(
                          child: Text('💎', style: TextStyle(fontSize: 30)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(t.title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: c.ink,
                            fontSize: 21,
                            fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    Text(t.subtitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: c.inkSoft, fontSize: 13.5)),
                    const SizedBox(height: 16),
                    _CompareTable(t: t),
                    const SizedBox(height: 10),
                    Text(
                      t.perDay(_money(
                          ((plan.price / (plan.months * 30)) / 100).round() *
                              100,
                          fa)),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: c.gold,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 16),
                    for (final p in PlansConfig.plans.reversed)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _PlanCard(
                          plan: p,
                          t: t,
                          fa: fa,
                          selected: p.id == _sel,
                          onTap: () => setState(() {
                            _sel = p.id;
                            _soon = false;
                          }),
                        ),
                      ),
                    const SizedBox(height: 2),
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
                    if (_soon)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(t.soon,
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
                        onPressed: _busy ? null : _buy,
                        child: _busy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2.4, color: Colors.white),
                              )
                            : Text(
                                t.buy(t.name(plan.id),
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

class _PlanCard extends StatelessWidget {
  final SubscriptionPlan plan;
  final _T t;
  final bool fa;
  final bool selected;
  final VoidCallback onTap;

  const _PlanCard({
    required this.plan,
    required this.t,
    required this.fa,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final badge = plan.id == PlanId.annual
        ? t.best
        : plan.id == PlanId.semiannual
            ? t.popular
            : null;
    final badgeColor = plan.id == PlanId.annual ? c.gold : c.teal;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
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
                      Text(t.name(plan.id),
                          style: TextStyle(
                              color: c.ink,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 3),
                      if (plan.months > 1)
                        Text(
                          '${t.perMonth} ${_money(plan.perMonth, fa)} ${t.toman}',
                          style: TextStyle(color: c.inkSoft, fontSize: 12.5),
                        ),
                      if (plan.savePercent > 0) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: c.teal.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${t.save} ${_digits('${plan.savePercent}', fa)}${fa ? '٪' : '%'}',
                            style: TextStyle(
                                color: c.teal,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (plan.savePercent > 0)
                      Text(
                        _money(plan.listPrice, fa),
                        style: TextStyle(
                          color: c.ink.withOpacity(0.75),
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          decoration: TextDecoration.lineThrough,
                          decorationColor: const Color(0xFFD64545),
                          decorationThickness: 2.2,
                        ),
                      ),
                    Text(_money(plan.price, fa),
                        style: TextStyle(
                            color: c.ink,
                            fontSize: 17,
                            fontWeight: FontWeight.w900)),
                    Text(t.toman,
                        style: TextStyle(color: c.inkSoft, fontSize: 11.5)),
                  ],
                ),
              ],
            ),
          ),
          if (badge != null)
            PositionedDirectional(
              top: -10,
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


/// جدولِ مقایسه‌ی رایگان و Pro (ستونِ Pro پررنگ و طلایی).
class _CompareTable extends StatelessWidget {
  final _T t;
  const _CompareTable({required this.t});

  Widget _cell(AppThemeColorsExt c, String v, {required bool pro}) {
    if (v == '✓') {
      return Icon(Icons.check_circle_rounded, size: 21, color: c.gold);
    }
    if (v == '✗') {
      return Icon(Icons.remove_rounded,
          size: 20, color: c.inkSoft.withOpacity(0.55));
    }
    return Text(
      v,
      textAlign: TextAlign.center,
      style: TextStyle(
          color: pro ? c.ink : c.inkSoft,
          fontSize: 11.5,
          height: 1.4,
          fontWeight: pro ? FontWeight.w800 : FontWeight.w600),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final rows = t.rows;
    const fFeature = 11, fFree = 7, fPro = 9;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Text(t.cmpTitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: c.ink, fontSize: 14, fontWeight: FontWeight.w900)),
          ),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: fFeature,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    child: Text(t.cmpFeature,
                        style: TextStyle(
                            color: c.inkSoft,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700)),
                  ),
                ),
                Expanded(
                  flex: fFree,
                  child: Center(
                    child: Text(t.cmpFree,
                        style: TextStyle(
                            color: c.inkSoft,
                            fontSize: 12,
                            fontWeight: FontWeight.w800)),
                  ),
                ),
                Expanded(
                  flex: fPro,
                  child: Container(
                    color: c.gold,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: const Text('💎 Pro',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w900)),
                  ),
                ),
              ],
            ),
          ),
          for (var i = 0; i < rows.length; i++)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: fFeature,
                    child: Container(
                      decoration: BoxDecoration(
                          border: Border(
                              top: BorderSide(color: c.cardBorder, width: 0.7))),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(rows[i].$1,
                          style: TextStyle(
                              color: c.ink,
                              fontSize: 12.5,
                              height: 1.4,
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
                  Expanded(
                    flex: fFree,
                    child: Container(
                      decoration: BoxDecoration(
                          border: Border(
                              top: BorderSide(color: c.cardBorder, width: 0.7))),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 8),
                      alignment: Alignment.center,
                      child: _cell(c, rows[i].$2, pro: false),
                    ),
                  ),
                  Expanded(
                    flex: fPro,
                    child: Container(
                      decoration: BoxDecoration(
                          color: c.goldSoft,
                          border: Border(
                              top: BorderSide(
                                  color: c.gold.withOpacity(0.25), width: 0.7))),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 8),
                      alignment: Alignment.center,
                      child: _cell(c, rows[i].$3, pro: true),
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
