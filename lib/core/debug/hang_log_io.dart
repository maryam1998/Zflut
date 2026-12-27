import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

/// ردّپاها همان لحظه و همگام روی فایل نوشته می‌شوند تا بعد از هنگ و Close app بمانند.
/// فایل را HangLog.java می‌خواند و همراهِ گزارش در Downloads می‌گذارد.
class HangLog {
  static RandomAccessFile? _f;
  static String _last = '';
  static int _repeat = 0;
  static int _frames = 0;
  static int _written = 0;
  static Timer? _tick;

  static Future<void> init() async {
    if (!Platform.isAndroid) return;
    try {
      final dir = await getApplicationSupportDirectory(); // = filesDir
      _f = File('${dir.path}/hang_crumbs.txt').openSync(mode: FileMode.append);
      WidgetsBinding.instance.addPersistentFrameCallback((_) => _frames++);
      mark('dart: start');
    } catch (_) {}
  }

  /// 🩺 گزارشِ هنگ (فایل و پیام) فقط وقتی این نشانه باشد ساخته می‌شود.
  static Future<void> setAdmin(bool admin) async {
    if (!Platform.isAndroid) return;
    try {
      final dir = await getApplicationSupportDirectory();
      final f = File('${dir.path}/hang_admin');
      if (admin) {
        await f.create();
      } else if (await f.exists()) {
        await f.delete();
      }
    } catch (_) {}
  }

  static void mark(String msg) {
    final f = _f;
    if (f == null) return;
    // پیامِ تکراریِ پشتِ‌هم (نشانه‌ی حلقه) فقط در ۱، ۲، ۴، ۸، … بار نوشته می‌شود
    if (msg == _last) {
      _repeat++;
      if (_repeat & (_repeat - 1) != 0 && _repeat % 1024 != 0) return;
    } else {
      _last = msg;
      _repeat = 1;
    }
    if (_written > 1 << 20) return; // سقفِ ۱ مگابایت
    try {
      final line = '${DateTime.now().toIso8601String().substring(11)} $msg'
          '${_repeat > 1 ? ' x$_repeat' : ''}\n';
      _written += line.length;
      f.writeStringSync(line);
    } catch (_) {}
  }

  /// تا ۳۰ ثانیه هر نیم‌ثانیه یک «نبض» می‌نویسد؛ آخرین نبض = لحظه‌ی قفل شدنِ دارت.
  static void watch(String why) {
    mark('watch: $why');
    _tick?.cancel();
    var n = 0;
    var frames = _frames;
    var at = DateTime.now();
    _tick = Timer.periodic(const Duration(milliseconds: 500), (t) {
      final now = DateTime.now();
      final gap = now.difference(at).inMilliseconds;
      at = now;
      mark('tick ${++n} gap=${gap}ms frames=${_frames - frames}');
      frames = _frames;
      if (n >= 60) t.cancel();
    });
  }
}
