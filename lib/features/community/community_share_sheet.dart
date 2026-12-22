// 🌍 برگه‌ی تأییدِ «اشتراک‌گذاری» برای گرامر و ویدیو + دکمه‌های آن.
//
// جریان (یک برگه، چند حالت): تأیید → در حالِ ارسال → موفق | تکراری | محتوای نامناسب | سقفِ روزانه | خطا.
// 💰 هیچ AI صدا زده نمی‌شود؛ فقط یک درخواستِ ساده به Worker (D1).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/community/community_api.dart';
import '../../core/constants/level_colors.dart';
import '../../core/models/grammar_note.dart';
import '../../core/providers/story_library_provider.dart';
import '../../core/storage/local_storage.dart' show sharedPrefsProvider;
import '../../core/theme/app_theme_colors.dart';
import '../../core/usage/pro_status.dart';
import '../tabs/_hope_panel.dart' show autoDir;
import '../story/share_guard.dart' show ShareGuard;
import 'community_share.dart';

/// ورودیِ برگه‌ی اشتراک.
class ShareSpec {
  final String kind; // grammar | youtube
  final String clientId;
  final String title;
  final String lang;
  final Map<String, dynamic> body;
  final String category; // فقط گرامر: کلیدِ دسته
  final String categoryLabel;
  final String initialLevel;
  const ShareSpec({
    required this.kind,
    required this.clientId,
    required this.title,
    required this.lang,
    required this.body,
    this.category = '',
    this.categoryLabel = '',
    this.initialLevel = '',
  });
}

/// نتیجه: true = منتشر شد.
Future<bool> showCommunityShareSheet(
    BuildContext context, WidgetRef ref, ShareSpec spec) async {
  final r = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.appColors.paper,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _ShareSheet(spec: spec, ref: ref),
  );
  return r == true;
}

enum _Phase { confirm, busy, done, error }

class _ShareSheet extends StatefulWidget {
  final ShareSpec spec;
  final WidgetRef ref;
  const _ShareSheet({required this.spec, required this.ref});

  @override
  State<_ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends State<_ShareSheet> {
  _Phase _phase = _Phase.confirm;
  String _level = '';
  String _err = '';
  String _errCode = '';
  bool? _admin; // null = هنوز معلوم نیست (دکمه‌ی اشتراک تا آن موقع غیرفعال است)
  String _audience = 'admin'; // 👑 پیش‌فرض: فقط مدیر

  bool get _isVideo => widget.spec.kind == 'youtube';
  bool get _isText => widget.spec.kind == 'text';
  bool get _isStory => widget.spec.kind == 'story';

  @override
  void initState() {
    super.initState();
    _level = widget.spec.initialLevel;
    CommunityApi.isAdmin().then((v) {
      if (mounted) setState(() => _admin = v);
    });
  }

  Future<void> _send() async {
    setState(() => _phase = _Phase.busy);
    final s = widget.spec;
    final r = await CommunityApi.publish(
      clientId: s.clientId,
      kind: s.kind,
      title: s.title,
      body: s.body,
      lang: s.lang,
      level: _level,
      category: s.category,
      public: true,
      author: _isVideo ? '' : null, // 🕶 ویدیو: بدونِ نام
      audience: _admin == true ? _audience : '',
    );
    if (!mounted) return;
    if (!r.ok) {
      setState(() {
        _phase = _Phase.error;
        _errCode = r.error ?? '';
        _err = CommunityShare.errorText(context, r.error);
      });
      return;
    }
    final id = (r.data?['id'] ?? '').toString();
    final vis = (r.data?['visibility'] ?? '').toString();
    // 🛡 سرورِ قدیمی انتخابِ مخاطب را نمی‌شناسد و برای همه منتشر می‌کند → فوراً خصوصی شود
    if (_admin == true && id.isNotEmpty && vis == 'public' && r.data?['audience'] != _audience) {
      await CommunityApi.setVisibility(id: id, public: false);
      if (!mounted) return;
      setState(() {
        _phase = _Phase.error;
        _errCode = 'old_server';
        _err = ct(context, 'سرور به‌روز نیست؛ Deploy Worker را اجرا کن. (محتوا خصوصی ماند.)',
            'The server is out of date; run Deploy Worker. (The item was kept private.)');
      });
      return;
    }
    // سقفِ روزانه‌ی داستان پر بوده → سرور چیزی منتشر نکرده
    if (_isStory && (id.isEmpty || vis != 'public')) {
      setState(() {
        _phase = _Phase.error;
        _errCode = 'rate_limited';
        _err = CommunityShare.errorText(context, 'rate_limited');
      });
      return;
    }
    if (id.isNotEmpty && vis == 'public') {
      await CommunityShare.rememberPublished(widget.ref, s.clientId, id);
    }
    if (!mounted) return;
    setState(() => _phase = _Phase.done);
  }

  Widget _levelPicker(AppThemeColorsExt c) {
    const levels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final lv in levels)
          GestureDetector(
            onTap: () => setState(() => _level = _level == lv ? '' : lv),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: _level == lv ? levelColor(lv) : c.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: _level == lv ? levelColor(lv) : c.cardBorder),
              ),
              child: Text(lv,
                  style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: _level == lv ? Colors.white : c.ink)),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final s = widget.spec;
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    Widget content;
    switch (_phase) {
      case _Phase.confirm:
        content = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isVideo
                  ? ct(context, 'این ویدیو را به اشتراک بگذاری؟',
                      'Share this video?')
                  : _isText
                      ? ct(context, 'این متن را به اشتراک بگذاری؟',
                          'Share this text?')
                      : _isStory
                      ? ct(context, 'این داستان را به اشتراک بگذاری؟',
                          'Share this story?')
                      : ct(context, 'این نکته‌ی گرامر را به اشتراک بگذاری؟',
                          'Share this grammar note?'),
              style: TextStyle(
                  color: c.ink, fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: c.goldSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                s.title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                textDirection: autoDir(s.title),
                style: TextStyle(
                    color: c.ink, fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ),
            if (s.categoryLabel.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                ct(context, 'دسته: ${s.categoryLabel}',
                    'Category: ${s.categoryLabel}'),
                style: TextStyle(color: c.inkSoft, fontSize: 12.5),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              ct(context, 'سطح (اختیاری)', 'Level (optional)'),
              style: TextStyle(
                  color: c.inkSoft, fontSize: 12, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            _levelPicker(c),
            const SizedBox(height: 12),
            Text(
              _isVideo
                  ? ct(context,
                      'ویدیو بدونِ نامِ منتشرکننده نمایش داده می‌شود. هر کسی می‌تواند آن را ذخیره یا گزارش کند.',
                      'The video is shown without a publisher name. Anyone can save or report it.')
                  : ct(context,
                      'نامِ تو به‌صورتِ ماسک‌شده کنارِ آن می‌آید. دیگران می‌توانند آن را در کتابخانه‌ی خودشان ذخیره یا گزارش کنند. هیچ اعتبارِ AI مصرف نمی‌شود.',
                      'Your name appears masked. Others can save or report it. No AI credit is used.'),
              style: TextStyle(color: c.inkSoft, fontSize: 12, height: 1.7),
            ),
            if (_admin == true) ...[
              const SizedBox(height: 12),
              Text(ct(context, 'نمایش برای', 'Visible to'),
                  style: TextStyle(color: c.inkSoft, fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final o in [
                  ('admin', ct(context, 'فقط مدیر', 'Admin only')),
                  ('free', ct(context, 'رایگان', 'Free')),
                  ('pro', 'Pro'),
                  ('all', ct(context, 'هر دو', 'Both')),
                ])
                  ChoiceChip(
                    label: Text(o.$2),
                    selected: _audience == o.$1,
                    onSelected: (_) => setState(() => _audience = o.$1),
                  ),
              ]),
            ],
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(ct(context, 'انصراف', 'Cancel')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _admin == null ? null : _send,
                  style: FilledButton.styleFrom(backgroundColor: c.gold),
                  icon: const Icon(Icons.ios_share, size: 18),
                  label: Text(ct(context, 'اشتراک‌گذاری', 'Share')),
                ),
              ),
            ]),
          ],
        );
        break;
      case _Phase.busy:
        content = const Padding(
          padding: EdgeInsets.symmetric(vertical: 36),
          child: Center(child: CircularProgressIndicator()),
        );
        break;
      case _Phase.done:
        content = _result(
          c,
          icon: Icons.check_circle_rounded,
          color: c.teal,
          title: ct(context, 'به اشتراک گذاشته شد ✓', 'Shared ✓'),
          text: _admin == true && _audience == 'admin'
              ? ct(context, 'فعلاً فقط مدیر آن را می‌بیند. هر وقت خواستی مخاطبش را در «محتوای پیشنهادی» عوض کن.',
                  'Only the admin can see it for now. You can change its audience in Suggested content.')
              : ct(context, 'حالا در «محتوای پیشنهادی» دیده می‌شود.', 'It is now visible in Suggested content.'),
          ok: true,
        );
        break;
      case _Phase.error:
        final dup = _errCode == 'duplicate';
        content = _result(
          c,
          icon: dup ? Icons.copy_all_rounded : Icons.error_outline_rounded,
          color: dup ? c.gold : c.rose,
          title: dup
              ? ct(context, 'قبلاً منتشر شده', 'Already shared')
              : ct(context, 'منتشر نشد', 'Not shared'),
          text: _err,
          ok: false,
        );
        break;
    }

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(18, 18, 18, 14 + bottom),
        child: SingleChildScrollView(child: content),
      ),
    );
  }

  Widget _result(AppThemeColorsExt c,
      {required IconData icon,
      required Color color,
      required String title,
      required String text,
      required bool ok}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 6),
        Icon(icon, size: 46, color: color),
        const SizedBox(height: 10),
        Text(title,
            textAlign: TextAlign.center,
            style: TextStyle(
                color: c.ink, fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text(text,
            textAlign: TextAlign.center,
            style: TextStyle(color: c.inkSoft, fontSize: 13, height: 1.7)),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(ok),
          style: FilledButton.styleFrom(backgroundColor: c.gold),
          child: Text(ct(context, 'باشه', 'OK')),
        ),
      ],
    );
  }
}

// ───────────────────────── دکمه‌ی داخلِ کارتِ نکته ─────────────────────────
/// ردیفِ «اشتراک‌گذاری» داخلِ کارتِ بازِ نکته‌ی گرامر.
/// بعد از اشتراک: «به اشتراک گذاشته شد ✓».
class GrammarShareRow extends ConsumerStatefulWidget {
  final GrammarNote note;
  const GrammarShareRow({super.key, required this.note});

  @override
  ConsumerState<GrammarShareRow> createState() => _GrammarShareRowState();
}

class _GrammarShareRowState extends ConsumerState<GrammarShareRow> {
  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final done = CommunityShare.isPublished(ref, 'grammar:${widget.note.id}');
    return ShareGate(adminOnly: true, child: Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: done
            ? Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: c.teal.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.check_circle, size: 16, color: c.teal),
                        const SizedBox(width: 6),
                        Text(ct(context, 'به اشتراک گذاشته شد', 'Shared'),
                            style: TextStyle(
                                color: c.teal,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800)),
                      ]),
                    ),
                OutlinedButton.icon(
                  onPressed: () async {
                    await CommunityShare.shareGrammar(context, ref, widget.note);
                    if (mounted) setState(() {});
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: c.rose,
                    side: BorderSide(color: c.rose),
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.link_off, size: 16),
                  label: Text(ct(context, 'لغوِ اشتراک', 'Unshare'), style: const TextStyle(fontSize: 12.5)),
                ),
              ])
            : OutlinedButton.icon(
                onPressed: !CommunityShare.grammarShareable(ref, widget.note)
                    ? null
                    : () async {
                        await CommunityShare.shareGrammar(
                            context, ref, widget.note);
                        if (mounted) setState(() {});
                      },
                style: OutlinedButton.styleFrom(
                  foregroundColor: c.gold,
                  side: BorderSide(color: c.gold),
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.ios_share, size: 16),
                label: Text(ct(context, 'اشتراک‌گذاری', 'Share'),
                    style: const TextStyle(fontSize: 12.5)),
              ),
      ),
    ));
  }
}

// ───────────────────────── دروازه‌ی اشتراک (Pro/VIP یا مدیر) ─────────────────────────
/// فرزند را فقط برای کاربرِ Pro/VIP یا مدیر نشان می‌دهد؛ برای بقیه کاملاً نامرئی است.
class ShareGate extends ConsumerStatefulWidget {
  final Widget child;
  /// true = فقط مدیر (Pro/VIP هم دکمه را نمی‌بینند).
  final bool adminOnly;
  const ShareGate({super.key, required this.child, this.adminOnly = false});

  static Future<bool>? _adminF;
  static int _adminAt = 0;

  /// یک درخواستِ مشترک برای همه‌ی کارت‌ها (تا ۲ دقیقه).
  static Future<bool> adminAllowed() {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (_adminF == null || now - _adminAt > 120000) {
      _adminAt = now;
      _adminF = CommunityApi.canShareVideo();
    }
    return _adminF!;
  }

  @override
  ConsumerState<ShareGate> createState() => _ShareGateState();
}

class _ShareGateState extends ConsumerState<ShareGate> {
  bool _admin = false;

  @override
  void initState() {
    super.initState();
    if (widget.adminOnly || !ProStatus.isPro) _check();
  }

  Future<void> _check() async {
    final ok = widget.adminOnly ? await CommunityApi.isAdmin() : await ShareGate.adminAllowed();
    if (mounted && ok != _admin) setState(() => _admin = ok);
  }

  @override
  Widget build(BuildContext context) {
    final pro = ref.watch(isProProvider);
    if ((widget.adminOnly || !pro) && !_admin) return const SizedBox.shrink();
    return widget.child;
  }
}

// ───────────────────────── دکمه‌ی اشتراکِ ویدیو (فقط مدیر) ─────────────────────────
/// آیکونِ اشتراک در کتابخانه: ویدیو/متن → فقط مدیر؛ داستانِ AI → Pro/VIP و مدیر.
/// برای بقیه کاملاً نامرئی است؛ تصمیمِ نهایی با سرور است (GET /api/community/caps).
class VideoShareButton extends ConsumerStatefulWidget {
  final SavedStory story;
  final double size;
  const VideoShareButton({super.key, required this.story, this.size = 20});

  @override
  ConsumerState<VideoShareButton> createState() => _VideoShareButtonState();
}

class _VideoShareButtonState extends ConsumerState<VideoShareButton> {
  bool _allowed = false;

  bool get _isVideo =>
      widget.story.contentType == 'youtube' && !widget.story.id.startsWith('cm:');

  /// 📝 هر متنِ غیرِ داستانِ AI: خوانش، کپی/پیست، لینک، PDF، عکس (فقط مدیر)
  bool get _isText =>
      widget.story.contentType != 'youtube' &&
      !widget.story.id.startsWith('cm:') &&
      !_isStory;

  /// 📖 داستانِ ساخته‌شده با AI (Pro/VIP و مدیر)
  bool get _isStory => CommunityShare.canShareStory(widget.story);

  @override
  void initState() {
    super.initState();
    if (_isVideo || _isText || _isStory) _check();
  }

  Future<void> _check() async {
    // داستان و متن: فقط مدیر
    final ok = _isVideo ? await ShareGate.adminAllowed() : await CommunityApi.isAdmin();
    if (mounted && ok != _allowed) setState(() => _allowed = ok);
  }

  @override
  Widget build(BuildContext context) {
    if (!_isVideo && !_isText && !_isStory) return const SizedBox.shrink();
    if (!_allowed) return const SizedBox.shrink();
    final c = context.appColors;
    final kindKey = _isVideo ? 'video' : (_isText ? 'text' : 'story');
    final done = CommunityShare.isPublished(ref, '$kindKey:${widget.story.id}');
    return GestureDetector(
      onTap: () async {
        if (_isVideo) {
          await CommunityShare.shareVideo(context, ref, widget.story);
        } else if (_isStory) {
          await CommunityShare.shareStory(context, ref, widget.story);
        } else {
          await CommunityShare.shareText(context, ref, widget.story);
        }
        if (mounted) setState(() {});
      },
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Icon(done ? Icons.public : Icons.ios_share,
            size: widget.size, color: c.gold),
      ),
    );
  }
}

// ───────────────────────── ⭐ رتبه‌ی AI داستان (فقط مدیر) ─────────────────────────
/// رتبه‌ای که AI هنگامِ ساخت داده؛ برای تصمیم‌گیریِ مدیر درباره‌ی انتشار. بقیه چیزی نمی‌بینند.
class StoryScoreBadge extends ConsumerStatefulWidget {
  final SavedStory story;
  const StoryScoreBadge({super.key, required this.story});

  @override
  ConsumerState<StoryScoreBadge> createState() => _StoryScoreBadgeState();
}

class _StoryScoreBadgeState extends ConsumerState<StoryScoreBadge> {
  bool _admin = false;

  @override
  void initState() {
    super.initState();
    CommunityApi.isAdmin().then((v) {
      if (mounted && v) setState(() => _admin = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_admin) return const SizedBox.shrink();
    final score = ShareGuard.aiScoreOf(ref.read(sharedPrefsProvider), widget.story.id);
    if (score == null) return const SizedBox.shrink();
    final c = context.appColors;
    final good = score >= 7;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: good ? c.teal.withOpacity(0.16) : c.rose.withOpacity(0.16),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text('$score/10',
          textDirection: TextDirection.ltr,
          style: TextStyle(color: good ? c.teal : c.rose, fontSize: 11, fontWeight: FontWeight.w800)),
    );
  }
}
