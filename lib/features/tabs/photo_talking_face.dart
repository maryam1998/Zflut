import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'persona_face_detect.dart';

// ═══════════════════════════════════════════════════════════════════
// چهره‌ی عکس‌دارِ سخنگو برای «ویدیو کال»
//
// یک عکسِ واقعی (مثلاً شخصیتِ ساخته‌شده با هوش مصنوعی) تمام‌قاب نشان داده می‌شود و
// موقعِ حرف‌زدن «فکِ پایین» عکس با یک مشِ نرم پایین می‌آید؛ داخلِ دهان پیدا می‌شود
// و لب‌ها باز و بسته می‌شوند. حرکتِ لب دقیقاً با صدا هم‌زمان (lip-sync) نیست، ولی
// واضح و طبیعی دیده می‌شود. به‌علاوه سر کمی تکان می‌خورد و نفس می‌کشد.
//
// برای اضافه کردنِ شخصیتِ عکس‌دارِ جدید:
//   ۱) عکس را در assets/personas/ بگذار (چهره‌ی روبه‌رو، لبخندِ دندان‌دار بهتر است)
//   ۲) یک PhotoFaceSpec با مختصاتِ دهانِ همان عکس (به پیکسل) بساز و در kPhotoFaces بگذار
//   ۳) در AiPersona مقدارِ asset را برابرِ مسیرِ عکس بده
// ═══════════════════════════════════════════════════════════════════

/// مشخصاتِ یک عکس. همه‌ی مختصات به پیکسلِ «اندازه‌ی مرجع» (refW × refH) هستند
/// و اگر عکس بعداً کوچک/بزرگ شود خودکار مقیاس می‌گیرند.
class PhotoFaceSpec {
  /// عکسِ اصلیِ تمام‌قاب
  final String asset;

  /// برشِ مربعیِ صورت برای آواتارهای کوچک (لیستِ شخصیت‌ها و …)
  final String avatar;
  final double refW, refH;

  /// مرکزِ دهان (x)، نصفِ عرضِ دهان، y گوشه‌ی لب‌ها، y خطِ لبِ بالا/پایین در وسطِ دهان
  /// (جایی که فک از آن‌جا «بریده» می‌شود: لبه‌ی پایینِ دندان‌های بالا)
  final double mouthX, mouthHalfW, cornerY, seamY;

  /// کجیِ دهان: (y گوشه‌ی راست − y گوشه‌ی چپ). null = نامشخص (از روی خودِ عکس پیدا می‌شود)
  final double? tilt;

  /// مستطیلِ ناحیه‌ای که مش روی آن کار می‌کند (دهان + چانه)
  final double patchLeft, patchRight, patchTop, patchBottom;

  /// بیشترین بازشدگیِ دهان (پیکسلِ مرجع)
  final double maxOpen;

  /// نقطه‌ای از عکس که باید وسطِ قاب بیفتد (حوالیِ بینی) و جای آن در ارتفاعِ قاب (۰..۱)
  final double focusX, focusY, focusAt;

  /// بزرگ‌نمایی قاب (برای عکس‌هایی که صورتشان کوچک است)
  final double zoom;

  /// نوعِ چهره: ۰ = انسان، ۱ = سگ، ۲ = گربه
  final int kind;

  /// نوکِ فکِ پایینِ حیوان (y)؛ برای انسان استفاده نمی‌شود
  final double chinY;

  /// مشخصاتِ عکسِ گالریِ کاربر (مختصاتِ تشخیصِ خودکارِ لب). [asset] به شکلِ «file:نام.png» است.
  factory PhotoFaceSpec.fromMap(String asset, Map<dynamic, dynamic> m) {
    double g(String k, [double d = 0]) => (m[k] as num?)?.toDouble() ?? d;
    return PhotoFaceSpec(
      asset: asset,
      avatar: '',
      refW: g('w', 1),
      refH: g('h', 1),
      mouthX: g('mx'),
      mouthHalfW: g('mhw'),
      cornerY: g('cy'),
      seamY: g('sy'),
      tilt: (m['tl'] as num?)?.toDouble(),
      patchLeft: g('pl'),
      patchRight: g('pr'),
      patchTop: g('pt'),
      patchBottom: g('pb'),
      maxOpen: g('mo'),
      focusX: g('fx'),
      focusY: g('fy'),
      zoom: g('z', 1.045),
      kind: g('kind').round(),
      chinY: g('chin'),
    );
  }

  const PhotoFaceSpec({
    required this.asset,
    required this.avatar,
    required this.refW,
    required this.refH,
    required this.mouthX,
    required this.mouthHalfW,
    required this.cornerY,
    required this.seamY,
    this.tilt,
    required this.patchLeft,
    required this.patchRight,
    required this.patchTop,
    required this.patchBottom,
    required this.maxOpen,
    required this.focusX,
    required this.focusY,
    this.focusAt = 0.46,
    this.zoom = 1.045,
    this.kind = 0,
    this.chinY = 0,
  });
}

/// «Ryan» — عکسِ assets/personas/ryan.jpg (۱۰۲۴×۱۰۲۴)
const PhotoFaceSpec kRyanFace = PhotoFaceSpec(
  asset: 'assets/personas/ryan.jpg',
  avatar: 'assets/personas/ryan_avatar.jpg',
  refW: 1024,
  refH: 1024,
  mouthX: 534,
  mouthHalfW: 93,
  cornerY: 591,
  seamY: 603,
  patchLeft: 388,
  patchRight: 682,
  patchTop: 575,
  patchBottom: 712,
  maxOpen: 26,
  focusX: 528,
  focusY: 505,
);

/// «Sara» — عکسِ assets/personas/sara.jpg (۱۰۲۴×۱۰۲۴)
const PhotoFaceSpec kSaraFace = PhotoFaceSpec(
  asset: 'assets/personas/sara.jpg',
  avatar: 'assets/personas/sara_avatar.jpg',
  refW: 1024,
  refH: 1024,
  mouthX: 501,
  mouthHalfW: 81,
  cornerY: 544,
  seamY: 563,
  patchLeft: 372,
  patchRight: 630,
  patchTop: 528,
  patchBottom: 655,
  maxOpen: 25,
  focusX: 500,
  focusY: 470,
);

/// «Anna» — عکسِ assets/personas/anna.jpg (۱۰۲۴×۱۰۲۴)
const PhotoFaceSpec kAnnaFace = PhotoFaceSpec(
  asset: 'assets/personas/anna.jpg',
  avatar: 'assets/personas/anna_avatar.jpg',
  refW: 1024,
  refH: 1024,
  mouthX: 506,
  mouthHalfW: 66,
  cornerY: 481,
  seamY: 488,
  patchLeft: 386,
  patchRight: 626,
  patchTop: 455,
  patchBottom: 568,
  maxOpen: 22,
  focusX: 500,
  focusY: 400,
);

/// «Sofia» — عکسِ assets/personas/sofia.jpg (۱۰۲۴×۱۰۲۴)
const PhotoFaceSpec kSofiaFace = PhotoFaceSpec(
  asset: 'assets/personas/sofia.jpg',
  avatar: 'assets/personas/sofia_avatar.jpg',
  refW: 1024,
  refH: 1024,
  mouthX: 516,
  mouthHalfW: 52,
  cornerY: 429,
  seamY: 434,
  patchLeft: 436,
  patchRight: 596,
  patchTop: 412,
  patchBottom: 498,
  maxOpen: 17,
  focusX: 516,
  focusY: 380,
  zoom: 1.45,
);

/// «Daniel» — عکسِ assets/personas/daniel.jpg (۱۰۲۴×۱۰۲۴)
const PhotoFaceSpec kDanielFace = PhotoFaceSpec(
  asset: 'assets/personas/daniel.jpg',
  avatar: 'assets/personas/daniel_avatar.jpg',
  refW: 1024,
  refH: 1024,
  mouthX: 521,
  mouthHalfW: 80,
  cornerY: 583,
  seamY: 592,
  patchLeft: 395,
  patchRight: 647,
  patchTop: 566,
  patchBottom: 700,
  maxOpen: 22,
  focusX: 520,
  focusY: 500,
);

/// «Liam» (باریستا) — عکسِ assets/personas/liam.jpg (۱۰۲۴×۱۰۲۴)
const PhotoFaceSpec kLiamFace = PhotoFaceSpec(
  asset: 'assets/personas/liam.jpg',
  avatar: 'assets/personas/liam_avatar.jpg',
  refW: 1024,
  refH: 1024,
  mouthX: 528,
  mouthHalfW: 58,
  cornerY: 417,
  seamY: 421,
  patchLeft: 430,
  patchRight: 626,
  patchTop: 398,
  patchBottom: 505,
  maxOpen: 19,
  focusX: 528,
  focusY: 340,
);

/// «Maya» — عکسِ assets/personas/maya.jpg (۱۰۲۴×۱۰۲۴)
const PhotoFaceSpec kMayaFace = PhotoFaceSpec(
  asset: 'assets/personas/maya.jpg',
  avatar: 'assets/personas/maya_avatar.jpg',
  refW: 1024,
  refH: 1024,
  mouthX: 512,
  mouthHalfW: 77,
  cornerY: 541,
  seamY: 548,
  patchLeft: 390,
  patchRight: 634,
  patchTop: 525,
  patchBottom: 655,
  maxOpen: 23,
  focusX: 512,
  focusY: 470,
);

/// «Lily» — عکسِ assets/personas/lily.jpg (۱۰۲۴×۱۰۲۴)
const PhotoFaceSpec kLilyFace = PhotoFaceSpec(
  asset: 'assets/personas/lily.jpg',
  avatar: 'assets/personas/lily_avatar.jpg',
  refW: 1024,
  refH: 1024,
  mouthX: 513,
  mouthHalfW: 78,
  cornerY: 572,
  seamY: 581,
  patchLeft: 388,
  patchRight: 638,
  patchTop: 556,
  patchBottom: 680,
  maxOpen: 24,
  focusX: 513,
  focusY: 495,
);

const Map<String, PhotoFaceSpec> kPhotoFaces = {
  'assets/personas/ryan.jpg': kRyanFace,
  'assets/personas/sara.jpg': kSaraFace,
  'assets/personas/anna.jpg': kAnnaFace,
  'assets/personas/sofia.jpg': kSofiaFace,
  'assets/personas/daniel.jpg': kDanielFace,
  'assets/personas/liam.jpg': kLiamFace,
  'assets/personas/maya.jpg': kMayaFace,
  'assets/personas/lily.jpg': kLilyFace,
};

/// حالتِ دهان در یک لحظه: open = بازشدگیِ فک (۰..۱)، round = گردیِ لب مثلِ «او» (۰..۱)
class MouthShape {
  final double open;
  final double round;
  const MouthShape(this.open, this.round);
}

final Map<String, Future<ui.Image>> _photoCache = {};

Future<ui.Image> _loadPhoto(String asset) {
  return _photoCache.putIfAbsent(asset, () async {
    final Uint8List bytes;
    if (asset.startsWith('file:')) {
      // عکسِ گالریِ کاربر (ذخیره‌شده در پوشه‌ی اسنادِ برنامه)
      final b = await loadPersonaPhotoBytes(asset.substring(5));
      if (b == null) throw StateError('persona photo missing');
      bytes = b;
    } else {
      final data = await rootBundle.load(asset);
      bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    }
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    return frame.image;
  });
}

/// خطِ لب (مختصاتِ مرجع): میانگینِ y دو گوشه، y وسط، و کجی
class _Lip {
  final double cornerY, seamY, tilt;
  const _Lip(this.cornerY, this.seamY, this.tilt);
}

/// تیره‌ترین منحنی نزدیکِ دهانِ تشخیص‌داده‌شده = درزِ بینِ دو لب.
/// اگر به‌وضوح بهتر از مقدارِ ذخیره‌شده نباشد null برمی‌گردد.
Future<_Lip?> _findLipLine(ui.Image im, PhotoFaceSpec sp) async {
  final bd = await im.toByteData(format: ui.ImageByteFormat.rawRgba);
  if (bd == null) return null;
  final px = bd.buffer.asUint8List(bd.offsetInBytes, bd.lengthInBytes);
  final w = im.width, h = im.height;
  final k = w / sp.refW;
  final cx = sp.mouthX * k, hw = sp.mouthHalfW * k;
  final cy = sp.cornerY * k, sy = sp.seamY * k;

  double score(double left, double right, double mid) {
    final corner = (left + right) / 2;
    var sum = 0.0;
    for (var i = -12; i <= 12; i++) {
      final u = i / 14;
      final x = (cx + u * hw).round().clamp(0, w - 1);
      final y = (corner + (right - left) * u / 2 + (mid - corner) * (1 - u * u))
          .round()
          .clamp(0, h - 1);
      final o = (y * w + x) * 4;
      sum += 0.299 * px[o] + 0.587 * px[o + 1] + 0.114 * px[o + 2];
    }
    return sum / 25;
  }

  final step = math.max(1.0, hw / 40);
  final base = score(cy, cy, sy);
  var best = base;
  _Lip? found;
  for (var l = cy - 0.3 * hw; l <= cy + 0.3 * hw; l += step) {
    for (var r = cy - 0.3 * hw; r <= cy + 0.3 * hw; r += step) {
      for (var m = sy - 0.22 * hw; m <= sy + 0.22 * hw; m += step) {
        final v = score(l, r, m);
        if (v < best) {
          best = v;
          found = _Lip((l + r) / 2 / k, m / k, (r - l) / k);
        }
      }
    }
  }
  return best < base * 0.92 ? found : null;
}

/// عکسِ تمام‌قابِ سخنگو. [mouth] = null یعنی ساکت (فقط نفس‌کشیدنِ ملایم).
/// [time] ثانیه است و فقط برای حرکتِ ملایمِ سر استفاده می‌شود.
class PhotoTalkingFace extends StatefulWidget {
  final PhotoFaceSpec spec;
  final MouthShape? mouth;
  final bool speaking;
  final double time;

  const PhotoTalkingFace({
    super.key,
    required this.spec,
    required this.mouth,
    required this.speaking,
    required this.time,
  });

  @override
  State<PhotoTalkingFace> createState() => _PhotoTalkingFaceState();
}

class _PhotoTalkingFaceState extends State<PhotoTalkingFace> {
  ui.Image? _img;
  ui.ImageShader? _shader;
  _Lip? _lip;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(PhotoTalkingFace old) {
    super.didUpdateWidget(old);
    if (old.spec.asset != widget.spec.asset) {
      _shader?.dispose();
      _shader = null;
      _img = null;
      _lip = null;
      _load();
    }
  }

  Future<void> _load() async {
    final asset = widget.spec.asset;
    try {
      final im = await _loadPhoto(asset);
      final sp = widget.spec;
      // عکسِ کاربر که کجیِ دهانش ذخیره نشده → خطِ لب از روی خودِ عکس پیدا می‌شود
      final lip = asset.startsWith('file:') && sp.kind == 0 && sp.tilt == null
          ? await _findLipLine(im, sp)
          : null;
      if (!mounted || asset != widget.spec.asset) return;
      setState(() {
        _lip = lip;
        _img = im;
        _shader = ui.ImageShader(
          im,
          TileMode.clamp,
          TileMode.clamp,
          Matrix4.identity().storage,
          filterQuality: FilterQuality.medium,
        );
      });
    } catch (_) {
      _photoCache.remove(asset);
    }
  }

  @override
  void dispose() {
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final im = _img;
    final sh = _shader;
    if (im == null || sh == null) {
      // تا لحظه‌ی آماده شدنِ تصویر، همان عکس ثابت
      if (widget.spec.asset.startsWith('file:')) return const SizedBox.expand();
      return Image.asset(
        widget.spec.asset,
        fit: BoxFit.cover,
        alignment: const Alignment(0.1, 0),
        gaplessPlayback: true,
      );
    }
    return CustomPaint(
      size: Size.infinite,
      painter: _PhotoFacePainter(
        image: im,
        shader: sh,
        spec: widget.spec,
        lip: _lip ??
            _Lip(widget.spec.cornerY, widget.spec.seamY, widget.spec.tilt ?? 0),
        mouth: widget.mouth,
        speaking: widget.speaking,
        t: widget.time,
      ),
    );
  }
}

class _PhotoFacePainter extends CustomPainter {
  final ui.Image image;
  final ui.ImageShader shader;
  final PhotoFaceSpec spec;
  final _Lip lip;
  final MouthShape? mouth;
  final bool speaking;
  final double t;

  const _PhotoFacePainter({
    required this.image,
    required this.shader,
    required this.spec,
    required this.lip,
    required this.mouth,
    required this.speaking,
    required this.t,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final sp = spec;
    final k = image.width / sp.refW; // مرجع → پیکسلِ واقعیِ تصویر
    final iw = image.width.toDouble(), ih = image.height.toDouble();

    // ── قاب: «cover» با کمی زوم، و صورت دور از زیرنویسِ پایین ──
    final zoom = sp.zoom; // ثابت: عکس هیچ تکان/زومِ ریزی نمی‌خورد
    final s = math.max(size.width / iw, size.height / ih) * zoom;
    final fx = sp.focusX * k, fy = sp.focusY * k;
    var ox = size.width * 0.5 - fx * s;
    var oy = size.height * sp.focusAt - fy * s;
    ox = ox.clamp(size.width - iw * s, 0.0).toDouble();
    oy = oy.clamp(size.height - ih * s, 0.0).toDouble();

    final m = mouth;
    final open = m == null ? 0.0 : m.open.clamp(0.0, 1.0).toDouble();
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(ox, oy);
    canvas.scale(s);

    // عکسِ پایه (با همان شیدرِ مش تا لبه‌ی ناحیه دیده نشود)
    final basePaint = Paint()..shader = shader;
    canvas.drawRect(Rect.fromLTWH(0, 0, iw, ih), basePaint);

    if (sp.kind != 0) {
      // حیوان: فکِ پایین و پوزه (گرد شدنِ لب ندارد)
      if (open > 0.015) _paintMuzzle(canvas, open, k, basePaint);
    } else if (m != null && (open > 0.015 || m.round > 0.015)) {
      _paintMouth(canvas, m, k, basePaint);
    }
    canvas.restore();
  }

  void _paintMouth(Canvas canvas, MouthShape m, double k, Paint texPaint) {
    final sp = spec;
    const nx = 36; // ستون‌ها
    const nUp = 5; // ردیف‌های بالای خطِ لب (ثابت)
    const nLo = 12; // ردیف‌های پایینِ خطِ لب (فک)
    const rowsPerCol = (nUp + 1) + (nLo + 1);
    const cols = nx + 1;

    final cx = sp.mouthX * k;
    final hw = sp.mouthHalfW * k;
    final cornerY = lip.cornerY * k;
    final seamC = lip.seamY * k;
    final tilt = lip.tilt * k;
    final yTop = sp.patchTop * k;
    final yEnd = sp.patchBottom * k;
    final x0 = sp.patchLeft * k;
    final x1 = sp.patchRight * k;
    final d = sp.maxOpen * k * 0.8 * m.open.clamp(0.0, 1.0);
    final rnd = m.round.clamp(0.0, 1.0).toDouble();
    final yc = (cornerY + seamC) / 2;
    final yr = yc - yTop;

    // خطِ لب: وسطِ دهان پایین‌تر و گوشه‌ها بالاتر (مثلِ لبخند)
    double seamAt(double x) {
      final u = (x - cx) / hw;
      final v = 1 - u * u;
      final slope = tilt * u.clamp(-1.0, 1.0) / 2;
      return slope + (v > 0 ? cornerY + (seamC - cornerY) * v : cornerY);
    }

    // جمع‌شدنِ افقیِ دهان برای «او» (صفر روی لبه‌های ناحیه)
    double dxAt(double sx, double sy) {
      if (rnd <= 0) return 0;
      final u = (sx - cx) / (hw * 1.9);
      final wx = 1 - u * u;
      if (wx <= 0) return 0;
      final v = (sy - yc) / yr;
      final wy = 1 - v * v;
      if (wy <= 0) return 0;
      return -(sx - cx) * 0.22 * rnd * wx * wy;
    }

    final pos = Float32List(cols * rowsPerCol * 2);
    final tex = Float32List(cols * rowsPerCol * 2);
    var o = 0;
    void put(double px, double py, double sx, double sy) {
      pos[o] = px;
      pos[o + 1] = py;
      tex[o] = sx;
      tex[o + 1] = sy;
      o += 2;
    }

    for (var i = 0; i < cols; i++) {
      final sx = x0 + (x1 - x0) * i / nx;
      final s = seamAt(sx);
      // بالای خطِ لب: ثابت (فقط جمع‌شدنِ افقی)
      for (var j = 0; j <= nUp; j++) {
        final sy = yTop + (s - yTop) * j / nUp;
        put(sx + dxAt(sx, sy), sy, sx, sy);
      }
      // پایینِ خطِ لب: فک پایین می‌آید؛ در ته به صفر برمی‌گردد و عرضش با عمق بیشتر می‌شود
      for (var j = 0; j <= nLo; j++) {
        final tt = j / nLo;
        final sy = s + (yEnd - s) * tt;
        final w = 0.5 * (1 + math.cos(math.pi * tt));
        // بالای حفره باریک‌تر از لب است تا پیش از گوشه‌ها بسته شود
        final u = (sx - cx) / (hw * (0.82 + 1.13 * tt));
        final g = u * u < 1 ? 1 - u * u : 0.0;
        put(sx + dxAt(sx, sy), sy + d * g * w, sx, sy);
      }
    }

    // مثلث‌ها
    final idx = Uint16List(nx * (nUp + nLo) * 6);
    var q = 0;
    for (var i = 0; i < nx; i++) {
      final a0 = i * rowsPerCol;
      final b0 = (i + 1) * rowsPerCol;
      void quads(int from, int count) {
        for (var j = from; j < from + count; j++) {
          final a = a0 + j, b = b0 + j, c = a + 1, e = b + 1;
          idx[q++] = a;
          idx[q++] = b;
          idx[q++] = c;
          idx[q++] = b;
          idx[q++] = e;
          idx[q++] = c;
        }
      }

      quads(0, nUp);
      quads(nUp + 1, nLo);
    }

    // داخلِ دهان: بینِ لبه‌ی پایینِ بالا و لبه‌ی بالایِ فک (کمی زیرِ مش‌ها می‌رود)
    // وقتی دهان فقط کمی باز است داخلِ تیره مثلِ «یک خطِ باریک» دیده می‌شد؛
    // پس تا حدِ مشخصی اصلاً کشیده نمی‌شود و بعد نرم محو/آشکار می‌شود.
    final inner = ((d / k - 2.0) / 5.0).clamp(0.0, 1.0).toDouble();
    if (inner > 0.01) {
      final path = Path();
      for (var i = 0; i < cols; i++) {
        final p = (i * rowsPerCol + nUp) * 2;
        final px = pos[p], py = pos[p + 1] - 0.8;
        if (i == 0) {
          path.moveTo(px, py);
        } else {
          path.lineTo(px, py);
        }
      }
      for (var i = cols - 1; i >= 0; i--) {
        final p = (i * rowsPerCol + nUp + 1) * 2;
        path.lineTo(pos[p], pos[p + 1] + 0.8);
      }
      path.close();
      canvas.drawPath(
        path,
        Paint()
          ..isAntiAlias = true
          ..shader = ui.Gradient.linear(
            Offset(cx, seamC),
            Offset(cx, seamC + d + 1),
            [
              const Color(0xFF241210).withOpacity(inner),
              const Color(0xFF331816).withOpacity(inner),
              const Color(0xFF5A2B28).withOpacity(inner),
            ],
            const [0.0, 0.5, 1.0],
          )
          // لبه‌ی نرم تا داخلِ دهان مثلِ برشِ تیز/مصنوعی دیده نشود
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.9),
      );
      // دندان‌های بالا: نوارِ روشنِ ملایم زیرِ لبِ بالا، با همان انحنا و کجیِ خطِ لب
      final teeth = Path();
      for (var i = 0; i < cols; i++) {
        final p = (i * rowsPerCol + nUp) * 2;
        if (i == 0) {
          teeth.moveTo(pos[p], pos[p + 1] + d * 0.18);
        } else {
          teeth.lineTo(pos[p], pos[p + 1] + d * 0.18);
        }
      }
      canvas.save();
      canvas.clipPath(path);
      canvas.drawPath(
        teeth,
        Paint()
          ..isAntiAlias = true
          ..style = PaintingStyle.stroke
          ..strokeWidth = d * 0.42
          ..color = const Color(0xFFD8CBC0).withOpacity(0.75 * inner)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.8),
      );
      canvas.restore();
    }

    final verts = ui.Vertices.raw(
      ui.VertexMode.triangles,
      pos,
      textureCoordinates: tex,
      indices: idx,
    );
    canvas.drawVertices(verts, BlendMode.srcOver, texPaint);
    verts.dispose();
  }

  /// دهانِ سگ/گربه: کلِ فکِ پایین (تا چانه) یک‌جا پایین می‌آید و پوزه‌ی بالا
  /// جداگانه کمی بالا می‌رود؛ داخلِ دهان زبان دیده می‌شود.
  void _paintMuzzle(Canvas canvas, double open, double k, Paint texPaint) {
    final sp = spec;
    final dog = sp.kind == 1;
    const nx = 36, nUp = 8, nLo = 18;
    const rowsPerCol = (nUp + 1) + (nLo + 1);
    const cols = nx + 1;

    final cx = sp.mouthX * k;
    final hw = sp.mouthHalfW * k;
    final cornerY = sp.cornerY * k;
    final seamC = sp.seamY * k;
    final yTop = sp.patchTop * k;
    final yEnd = sp.patchBottom * k;
    final x0 = sp.patchLeft * k;
    final x1 = sp.patchRight * k;
    // تا این‌جا فک یک‌تکه حرکت می‌کند و از این‌جا تا [yEnd] نرم محو می‌شود
    final hold = math.max(seamC, math.min(sp.chinY * k, yEnd - 1));
    // محدودیت تا پوستِ زیرِ چانه روی خودش تا نخورد
    final d = math.min(sp.maxOpen * k * open, (yEnd - hold) / 1.7);
    final lift = d * (dog ? 0.14 : 0.10);

    double seamAt(double x) {
      final u = (x - cx) / hw;
      final v = 1 - u * u;
      return v > 0 ? cornerY + (seamC - cornerY) * v : cornerY;
    }

    final pos = Float32List(cols * rowsPerCol * 2);
    final tex = Float32List(cols * rowsPerCol * 2);
    var o = 0;
    void put(double px, double py, double sx, double sy) {
      pos[o] = px;
      pos[o + 1] = py;
      tex[o] = sx;
      tex[o + 1] = sy;
      o += 2;
    }

    for (var i = 0; i < cols; i++) {
      final sx = x0 + (x1 - x0) * i / nx;
      final s = seamAt(sx);
      final uu = (sx - cx) / (hw * 1.15);
      final gUp = uu * uu < 1 ? 1 - uu * uu : 0.0;
      // پوزه‌ی بالا
      for (var j = 0; j <= nUp; j++) {
        final sy = yTop + (s - yTop) * j / nUp;
        final r = math.sin(math.pi / 2 * j / nUp);
        put(sx, sy - lift * gUp * r * r, sx, sy);
      }
      // فکِ پایین
      for (var j = 0; j <= nLo; j++) {
        final tt = j / nLo;
        final sy = s + (yEnd - s) * tt;
        final w = sy <= hold
            ? 1.0
            : 0.5 * (1 + math.cos(math.pi * (sy - hold) / (yEnd - hold)));
        final u = (sx - cx) / (hw * (1.0 + 0.6 * tt));
        final g = u * u < 1 ? 1 - u * u : 0.0;
        put(sx, sy + d * g * w, sx, sy);
      }
    }

    final idx = Uint16List(nx * (nUp + nLo) * 6);
    var q = 0;
    for (var i = 0; i < nx; i++) {
      final a0 = i * rowsPerCol;
      final b0 = (i + 1) * rowsPerCol;
      void quads(int from, int count) {
        for (var j = from; j < from + count; j++) {
          final a = a0 + j, b = b0 + j, c = a + 1, e = b + 1;
          idx[q++] = a;
          idx[q++] = b;
          idx[q++] = c;
          idx[q++] = b;
          idx[q++] = e;
          idx[q++] = c;
        }
      }

      quads(0, nUp);
      quads(nUp + 1, nLo);
    }

    final inner = ((d / k - 2.0) / 5.0).clamp(0.0, 1.0).toDouble();
    if (inner > 0.01) {
      final path = Path();
      for (var i = 0; i < cols; i++) {
        final p = (i * rowsPerCol + nUp) * 2;
        final px = pos[p], py = pos[p + 1] - 0.8;
        if (i == 0) {
          path.moveTo(px, py);
        } else {
          path.lineTo(px, py);
        }
      }
      for (var i = cols - 1; i >= 0; i--) {
        final p = (i * rowsPerCol + nUp + 1) * 2;
        path.lineTo(pos[p], pos[p + 1] + 0.8);
      }
      path.close();
      canvas.drawPath(
        path,
        Paint()
          ..isAntiAlias = true
          ..color = const Color(0xFF2A1012).withOpacity(inner),
      );
      // زبان: فقط داخلِ دهان دیده می‌شود
      canvas.save();
      canvas.clipPath(path);
      final tongue = Rect.fromCenter(
        center: Offset(cx, seamC + d * 0.95),
        width: hw * (dog ? 1.15 : 0.8),
        height: d * (dog ? 1.1 : 0.8),
      );
      canvas.drawOval(
        tongue,
        Paint()
          ..isAntiAlias = true
          ..color = const Color(0xFFD9707C).withOpacity(inner)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
      );
      canvas.restore();
    }

    final verts = ui.Vertices.raw(
      ui.VertexMode.triangles,
      pos,
      textureCoordinates: tex,
      indices: idx,
    );
    canvas.drawVertices(verts, BlendMode.srcOver, texPaint);
    verts.dispose();
  }

  @override
  bool shouldRepaint(_PhotoFacePainter o) => true;
}
