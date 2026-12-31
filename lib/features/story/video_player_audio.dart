// 👑 صدای اصلیِ ویدیو: کنترلرِ «صدای داستان» که به‌جای فایل، پلیرِ رسمیِ یوتیوب را می‌راند.
// هیچ صدایی ذخیره نمی‌شود؛ زمانِ جمله‌ها هم فقط در حافظه است.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/audio/story_audio_controller.dart';

/// زمانِ شروعِ هر جمله (ثانیه) از روی تکه‌های زیرنویس؛ null = پیدا نشد.
List<double?> videoSentenceTimes(Object? rawCues, List<String> sentences) {
  final skip = RegExp(r'[^\p{L}\p{M}\p{N}]', unicode: true);
  String norm(String x) => x.toLowerCase().replaceAll(skip, '');
  final all = StringBuffer();
  final marks = <(int, int, int, int)>[]; // (شروعِ نویسه، پایان، شروع ms، پایان ms)
  if (rawCues is List) {
    for (final q in rawCues) {
      if (q is! Map) continue;
      final t = (q['t'] ?? '').toString().trim();
      if (RegExp(r'^\[[^\]]*\]$').hasMatch(t)) continue;
      final n = norm(t);
      if (n.isEmpty) continue;
      final s = (q['s'] as num?)?.toInt() ?? 0;
      final e = (q['e'] as num?)?.toInt() ?? s;
      marks.add((all.length, all.length + n.length, s, e));
      all.write(n);
    }
  }
  final text = all.toString();
  var cursor = 0;
  var m = 0;
  return [
    for (final sentence in sentences)
      () {
        final n = norm(sentence);
        if (n.isEmpty) return null;
        final at = text.indexOf(n, cursor);
        if (at < 0) return null;
        cursor = at + n.length;
        while (m < marks.length - 1 && marks[m].$2 <= at) {
          m++;
        }
        final (a, b, s, e) = marks[m];
        return (s + (e - s) * (at - a) / (b - a)) / 1000.0;
      }()
  ];
}

class VideoAudioController extends StoryAudioController {
  VideoAudioController({
    required this.storyId,
    required this.videoId,
    required this.cues,
    required super.sentences,
    required super.prefs,
    super.langCode,
    required this.onClose,
    required this.onError,
  })  : _list = sentences,
        super(storyKey: 'ytv:$storyId') {
    hasAudio = true;
    syncTimes = videoSentenceTimes(cues, sentences);
  }

  final String storyId;
  final String videoId;
  final Object? cues;
  final VoidCallback onClose;
  final void Function(int code) onError;
  List<String> _list;
  MethodChannel? _ch;
  OverlayEntry? _entry;
  Offset? _pos;
  bool _gone = false;

  bool get matched => syncTimes?.any((e) => e != null) ?? false;

  @override
  void updateSentences(List<String> s) {
    if (listEquals(s, _list)) return;
    super.updateSentences(s);
    _list = s;
    syncTimes = videoSentenceTimes(cues, s);
  }

  Future<void> _send(String method, [Object? arg]) async {
    try {
      await _ch?.invokeMethod<void>(method, arg);
    } catch (_) {}
  }

  @override
  Future<void> play() => _send('play');

  @override
  Future<void> pause() => _send('pause');

  @override
  Future<void> seek(Duration t) async {
    final x = t < Duration.zero ? Duration.zero : t;
    position.value = x;
    await _send('seek', x.inMilliseconds);
  }

  @override
  Future<void> setRate(double r) async {
    await super.setRate(r);
    await _send('rate', rate);
  }

  @override
  Future<void> toggleMuted() async {
    await super.toggleMuted();
    await _send('mute', muted ? 1 : 0);
  }

  @override
  Future<void> setActiveLine(int i, {bool seekAudio = true}) async {
    await super.setActiveLine(i, seekAudio: seekAudio);
    if (seekAudio) await play();
  }

  Future<void> _onCall(MethodCall call) async {
    if (_gone) return;
    if (call.method == 'error') {
      onError(call.arguments as int);
      return;
    }
    final m = Map<String, dynamic>.from(call.arguments as Map);
    final ms = (m['ms'] as num).toInt();
    final playing = m['playing'] == true;
    final dur = Duration(milliseconds: (m['dur'] as num).toInt());
    var changed = false;
    if (dur != duration || playing != isPlaying) {
      final started = duration == Duration.zero && dur > Duration.zero;
      duration = dur;
      isPlaying = playing;
      changed = true;
      if (started) {
        _send('rate', rate);
        if (muted) _send('mute', 1);
      }
    }
    position.value = Duration(milliseconds: ms);
    final sec = ms / 1000.0;
    if (abState == AbState.looping && abA != null && abB != null && sec >= abB!) {
      seek(Duration(milliseconds: (abA! * 1000).round()));
    } else if (playing && matched) {
      final idx = sentenceIndexAt(syncTimes!, sec);
      if (idx != activeIndex) {
        activeIndex = idx;
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  /// پلیرِ کوچکِ شناور (قابلِ جابه‌جایی) که با اسکرولِ متن از صفحه بیرون نمی‌رود.
  void show(BuildContext context) {
    _entry = OverlayEntry(builder: (ctx) {
      // حداقلِ اندازه‌ی مجازِ پلیرِ یوتیوب ۲۰۰×۲۰۰ است
      const w = 280.0, h = 200.0, bar = 30.0;
      final screen = MediaQuery.of(ctx).size;
      final p = _pos ?? Offset((screen.width - w) / 2, MediaQuery.of(ctx).padding.top + 56);
      return Positioned(
        left: p.dx.clamp(0.0, (screen.width - w).clamp(0.0, double.infinity)),
        top: p.dy.clamp(0.0, (screen.height - h - bar).clamp(0.0, double.infinity)),
        width: w,
        child: Material(
          elevation: 8,
          color: Colors.black,
          borderRadius: BorderRadius.circular(10),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanUpdate: (d) {
                  _pos = (_pos ?? p) + d.delta;
                  _entry?.markNeedsBuild();
                },
                child: SizedBox(
                  height: bar,
                  child: Row(
                    children: [
                      const SizedBox(width: 30),
                      const Expanded(
                          child: Icon(Icons.drag_handle, color: Colors.white54, size: 18)),
                      InkWell(
                        onTap: onClose,
                        child: const SizedBox(
                            width: 30,
                            child: Icon(Icons.close, color: Colors.white, size: 18)),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                height: h,
                child: AndroidView(
                  viewType: 'zflut/yt_player',
                  creationParams: {'videoId': videoId},
                  creationParamsCodec: const StandardMessageCodec(),
                  onPlatformViewCreated: (id) {
                    _ch = MethodChannel('com.linglearn.app/yt_player_$id')
                      ..setMethodCallHandler(_onCall);
                  },
                ),
              ),
            ],
          ),
        ),
      );
    });
    Overlay.of(context, rootOverlay: true).insert(_entry!);
  }

  @override
  void dispose() {
    _gone = true;
    _ch?.setMethodCallHandler(null);
    _entry?.remove();
    _entry = null;
    super.dispose();
  }
}
