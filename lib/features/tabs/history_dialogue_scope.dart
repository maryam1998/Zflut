import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/native/native_bridge.dart';
import '../../core/player_sync/player_track.dart';
import '../../core/player_sync/sync_widgets.dart';
import '../../core/storage/local_storage.dart' show localStorageProvider;
import '../../core/tts/voice_slots.dart';

/// یک خطِ مکالمه‌ی ذخیره‌شده: [isAi] = «می‌شنوی»، وگرنه «می‌گی».
typedef HistoryDialogueLine = ({String id, String text, bool isAi});

/// 🎭 متنِ مکالمه‌ی تاریخچه را به پلیر می‌دهد (🔊 و ▶) و دو صدایی می‌خواند:
/// «می‌شنوی» با صدای هم‌جنسِ شخصیت، «می‌گی» با صدای جنسِ مقابل.
class HistoryDialogueScope extends ConsumerStatefulWidget {
  final List<HistoryDialogueLine> lines;

  /// زبانِ متنِ اصلیِ مکالمه
  final String lang;

  /// 'male' / 'female' / null (نامعلوم = مرد، مثلِ تبِ مکالمات)
  final String? aiGender;

  final Widget child;

  const HistoryDialogueScope({
    super.key,
    required this.lines,
    required this.lang,
    required this.aiGender,
    required this.child,
  });

  @override
  ConsumerState<HistoryDialogueScope> createState() =>
      _HistoryDialogueScopeState();
}

class _HistoryDialogueScopeState extends ConsumerState<HistoryDialogueScope> {
  final Map<String, ({String? male, String? female})> _voices = {};
  final Set<String> _loading = {};
  Set<String> _aiIds = const {};
  bool _aiMale = true;

  // SyncPlayScope با identical مقایسه می‌کند؛ فقط با تغییرِ متن‌ها شیء تازه می‌سازیم
  Object _revision = Object();
  String _signature = '';

  @override
  void initState() {
    super.initState();
    _sync();
    VoiceSlots.changes.addListener(_reload);
    unawaited(_load(widget.lang));
  }

  @override
  void didUpdateWidget(covariant HistoryDialogueScope old) {
    super.didUpdateWidget(old);
    _sync();
    if (old.lang != widget.lang) unawaited(_load(widget.lang));
  }

  @override
  void dispose() {
    VoiceSlots.changes.removeListener(_reload);
    super.dispose();
  }

  void _sync() {
    _aiMale = widget.aiGender != 'female';
    _aiIds = {
      for (final l in widget.lines)
        if (l.isAi) l.id
    };
    final signature = [
      widget.lang,
      for (final l in widget.lines) '${l.id}\u0001${l.text}',
    ].join('\u0002');
    if (signature != _signature) {
      _signature = signature;
      _revision = Object();
    }
  }

  void _reload() {
    for (final lang in _voices.keys.toList()) {
      unawaited(_load(lang));
    }
  }

  Future<void> _load(String code) async {
    final lang = code.trim().toLowerCase();
    if (!mounted || !_loading.add(lang)) return;
    try {
      final store = ref.read(localStorageProvider);
      final r = await NativeBridge.instance.getTtsVoices(lang: lang);
      final raw = r['voices'];
      final ok = <Map>[
        if (raw is List)
          for (final e in raw)
            if (e is Map && e['downloaded'] == true && '${e['id']}'.isNotEmpty)
              e,
      ];

      // انتخابِ کاربر در تنظیمات ← صدای فعالِ هم‌جنس ← اولین صدای هم‌جنس
      String? pick(String gender) {
        final pref = VoiceSlots.pref(store, lang, gender);
        if (ok.any((v) => '${v['id']}' == pref)) return pref;
        final re = RegExp('·\\s*${gender == 'male' ? 'M' : 'F'}(\\s*·|\\s*\$)');
        final same = [
          for (final v in ok)
            if (re.hasMatch('${v['label']}')) v
        ];
        if (same.isEmpty) return null;
        final v = same.firstWhere((v) => v['active'] == true,
            orElse: () => same.first);
        return '${v['id']}';
      }

      var male = pick('male');
      var female = pick('female');
      // یک جنسیت نصب نیست → یک صدای نصب‌شده‌ی دیگر، تا دو گوینده هم‌صدا نشوند
      String? other(String? used) {
        for (final v in ok) {
          if ('${v['id']}' != used) return '${v['id']}';
        }
        return null;
      }

      male ??= other(female);
      female ??= other(male);
      _voices[lang] = (male: male, female: female);
    } catch (_) {
    } finally {
      _loading.remove(lang);
    }
  }

  String _voiceFor(String itemId, String lang) {
    final male = _aiIds.contains(itemId) ? _aiMale : !_aiMale;
    final l = lang.trim().toLowerCase();
    final v = _voices[l];
    if (v == null && mounted) unawaited(_load(l));
    // صدای نیتیو نیست (وب/صدای گوشی) → فقط جنسیت را اعلام کن
    return (male ? v?.male : v?.female) ??
        (male ? 'gender:male' : 'gender:female');
  }

  @override
  Widget build(BuildContext context) {
    return SyncPlayScope(
      revision: _revision,
      mode: TrackMode.lines,
      mainCode: widget.lang,
      voiceForItem: (id) => _voiceFor(id, widget.lang),
      voiceForTrans: _voiceFor,
      itemsBuilder: () =>
          [for (final l in widget.lines) SyncItem(l.id, l.text)],
      child: widget.child,
    );
  }
}
