// 📁 مسیر: lib/features/tabs/self_camera_view.dart
//
// 🎥 تصویرِ زنده‌ی خودِ کاربر (دوربینِ جلو، آینه‌ای) برای حالتِ «من جای اواتار».
// ‼️ فقط پیش‌نمایش است: نه ضبط می‌شود، نه ذخیره، نه جایی فرستاده می‌شود.
// ‼️ enableAudio = false تا با میکروفون/TTSِ تماس تداخل نکند.

import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';

class SelfCameraView extends StatefulWidget {
  /// وقتی دوربین باز نشد (اجازه داده نشد/دوربین نبود) صدا زده می‌شود تا میزبان به اواتار برگردد.
  final VoidCallback? onUnavailable;

  /// متنِ نشان‌داده‌شده تا لحظه‌ی آماده‌شدنِ دوربین یا هنگام خطا.
  final String loadingText;
  final String errorText;

  const SelfCameraView({
    super.key,
    this.onUnavailable,
    this.loadingText = '…',
    this.errorText = 'Camera unavailable',
  });

  @override
  State<SelfCameraView> createState() => _SelfCameraViewState();
}

class _SelfCameraViewState extends State<SelfCameraView>
    with WidgetsBindingObserver {
  CameraController? _c;
  bool _failed = false;
  bool _busy = false;

  // 🔁 وقتی مکالمه تمام می‌شود و پنل از اول ساخته می‌شود، کادرِ دوربینِ جدید باید
  // صبر کند تا دوربینِ قبلی کامل بسته شود؛ وگرنه باز نمی‌شود و به اواتار برمی‌گشت.
  static Future<void> _closing = Future<void>.value();

  static Future<void> _close(CameraController c) {
    final prev = _closing;
    return _closing = () async {
      await prev;
      try {
        await c.dispose().timeout(const Duration(seconds: 3));
      } catch (_) {}
    }();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_open());
  }

  Future<void> _open() async {
    if (_busy) return;
    _busy = true;
    try {
      // چند بار تلاش: ممکن است دوربین هنوز در حالِ آزاد شدن باشد
      for (var attempt = 1;; attempt++) {
        CameraController? ctl;
        try {
          final cams = await availableCameras();
          if (cams.isEmpty) throw StateError('no camera');
          final cam = cams.firstWhere(
            (c) => c.lensDirection == CameraLensDirection.front,
            orElse: () => cams.first,
          );
          await _closing;
          if (!mounted) return;
          ctl = CameraController(
            cam,
            ResolutionPreset.medium,
            enableAudio: false,
          );
          await ctl.initialize();
          if (!mounted) {
            await _close(ctl);
            return;
          }
          setState(() {
            _c = ctl;
            _failed = false;
          });
          return;
        } catch (e) {
          if (ctl != null) await _close(ctl);
          if (!mounted) return;
          // اجازه داده نشده = تلاشِ دوباره فایده ندارد
          final denied = e is CameraException && e.code.contains('Access');
          if (denied || attempt >= 3) rethrow;
          await Future<void>.delayed(Duration(milliseconds: 400 * attempt));
          if (!mounted) return;
        }
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _failed = true);
      widget.onUnavailable?.call();
    } finally {
      _busy = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = _c;
    if (c == null || !c.value.isInitialized) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      // دوربین در پس‌زمینه بسته شود (حریم خصوصی + باتری)
      _c = null;
      if (mounted) setState(() {});
      unawaited(_close(c));
    } else if (state == AppLifecycleState.resumed) {
      unawaited(_open());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final c = _c;
    _c = null;
    if (c != null) unawaited(_close(c));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (_failed) {
      // روی کادر بزن = دوباره امتحان کن (بدونِ خارج شدن از حالتِ ویدیویی)
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (_busy) return;
          setState(() => _failed = false);
          unawaited(_open());
        },
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(widget.errorText,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 13)),
          ),
        ),
      );
    }
    if (c == null || !c.value.isInitialized) {
      return Center(
        child: Text(widget.loadingText,
            style: const TextStyle(color: Colors.white70, fontSize: 13)),
      );
    }
    final size = c.value.previewSize; // landscape: width > height
    // آینه‌ای مثلِ دوربینِ سلفیِ ویدیوکال، و تمام‌قاب (cover) بدونِ کش‌آمدن
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: size == null ? 300 : size.height,
          height: size == null ? 400 : size.width,
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.diagonal3Values(-1, 1, 1),
            child: CameraPreview(c),
          ),
        ),
      ),
    );
  }
}
