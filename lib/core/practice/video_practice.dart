// 📁 مسیر: lib/core/practice/video_practice.dart
//
// 🎥 «تمرین از این ویدیو» — مرحله‌ی A (بدون AI).
// دکمه‌ی 🎥 در کادرِ شناور، عنوان/کانالِ ویدیو + لغت‌هایی که کاربر در همین جلسه ذخیره کرده را
// به اپ می‌فرستد. اینجا فقط یک پنجره‌ی انتخاب نشان داده می‌شود.
// ‼️ متنِ زیرنویس/صدا هرگز به اپ نمی‌آید و ذخیره نمی‌شود.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class PracticeWord {
  final String word;
  final String lang;
  final String meaning;
  const PracticeWord(
      {required this.word, required this.lang, this.meaning = ''});
}

class VideoPracticeRequest {
  final String title;
  final String channel;
  final String url;
  final String pkg;
  final String lang;
  final List<PracticeWord> words;
  const VideoPracticeRequest({
    this.title = '',
    this.channel = '',
    this.url = '',
    this.pkg = '',
    this.lang = 'en',
    this.words = const <PracticeWord>[],
  });

  static VideoPracticeRequest? fromJsonString(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final m = jsonDecode(raw);
      if (m is! Map) return null;
      final ws = <PracticeWord>[];
      final rawWords = m['words'];
      if (rawWords is List) {
        for (final w in rawWords) {
          if (w is! Map) continue;
          final word = (w['word'] ?? '').toString().trim();
          if (word.isEmpty) continue;
          ws.add(PracticeWord(
            word: word,
            lang: (w['lang'] ?? 'en').toString(),
            meaning: (w['meaning'] ?? '').toString(),
          ));
        }
      }
      return VideoPracticeRequest(
        title: (m['title'] ?? '').toString().trim(),
        channel: (m['channel'] ?? '').toString().trim(),
        url: (m['url'] ?? '').toString().trim(),
        pkg: (m['pkg'] ?? '').toString().trim(),
        lang: (m['lang'] ?? 'en').toString(),
        words: ws,
      );
    } catch (_) {
      return null;
    }
  }
}

/// درخواستِ منتظر (فقط در حافظه). مقدار گذاشتن = نشان‌دادنِ پنجره (VideoPracticeHost).
class VideoPractice {
  VideoPractice._();
  static final ValueNotifier<VideoPracticeRequest?> pending =
      ValueNotifier<VideoPracticeRequest?>(null);
}

/// روی کلِ اپ می‌نشیند (مثل FreeLimitHost). اگر درخواستی نباشد، فقط child را برمی‌گرداند.
class VideoPracticeHost extends StatefulWidget {
  final Widget child;
  const VideoPracticeHost({super.key, required this.child});

  @override
  State<VideoPracticeHost> createState() => _VideoPracticeHostState();
}

class _VideoPracticeHostState extends State<VideoPracticeHost> {
  String _note = '';

  @override
  void initState() {
    super.initState();
    VideoPractice.pending.addListener(_onChanged);
  }

  @override
  void dispose() {
    VideoPractice.pending.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (!mounted) return;
    setState(() => _note = '');
  }

  void _close() => VideoPractice.pending.value = null;

  @override
  Widget build(BuildContext context) {
    final req = VideoPractice.pending.value;
    if (req == null) return widget.child;

    final lang = Localizations.maybeLocaleOf(context)?.languageCode ?? 'fa';
    final fa = lang == 'fa';
    String t(String f, String e) => fa ? f : e;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final hasTitle = req.title.isNotEmpty;
    final titleLine = hasTitle
        ? req.title
        : t('عنوانِ ویدیو نامشخص است', 'Video title unknown');

    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: GestureDetector(
            onTap: _close,
            child: ColoredBox(
              color: Colors.black54,
              child: Center(
                child: GestureDetector(
                  onTap: () {},
                  child: Directionality(
                    textDirection: fa ? TextDirection.rtl : TextDirection.ltr,
                    child: Material(
                      color: cs.surface,
                      elevation: 8,
                      borderRadius: BorderRadius.circular(16),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: 340,
                          maxHeight: MediaQuery.of(context).size.height * 0.8,
                        ),
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  const Text('🎥',
                                      style: TextStyle(fontSize: 24)),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      t('تمرین از این ویدیو',
                                          'Practice from this video'),
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: cs.onSurface,
                                        decoration: TextDecoration.none,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: _close,
                                    icon: const Icon(Icons.close),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                titleLine,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  height: 1.5,
                                  fontWeight: FontWeight.w600,
                                  color: cs.onSurface,
                                  decoration: TextDecoration.none,
                                ),
                              ),
                              if (req.channel.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    req.channel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: cs.onSurface.withOpacity(0.6),
                                      decoration: TextDecoration.none,
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 12),
                              Text(
                                req.words.isEmpty
                                    ? t('هنوز لغتی در این جلسه ذخیره نکرده‌ای',
                                        'No words saved in this session yet')
                                    : t('لغت‌های این جلسه (${req.words.length})',
                                        'Words from this session (${req.words.length})'),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: cs.onSurface.withOpacity(0.7),
                                  decoration: TextDecoration.none,
                                ),
                              ),
                              if (req.words.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      for (final w in req.words)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 9, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: cs.primary.withOpacity(0.10),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            w.word,
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              color: cs.onSurface,
                                              decoration: TextDecoration.none,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 16),
                              // مرحله‌ی B و C این دو دکمه را وصل می‌کنند؛ فعلاً فقط پیام نشان می‌دهند.
                              FilledButton.icon(
                                onPressed: () => setState(() => _note = t(
                                    'گفتگو درباره‌ی ویدیو در مرحله‌ی بعد فعال می‌شود',
                                    'Video-topic conversation arrives in the next step')),
                                icon: const Icon(Icons.videocam_outlined),
                                label: Text(t('تمرین گفتگو درباره‌ی این ویدیو',
                                    'Practice a conversation about this video')),
                              ),
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                onPressed: () => setState(() => _note = t(
                                    'ساخت درس در مرحله‌ی بعد فعال می‌شود',
                                    'Lesson builder arrives in the next step')),
                                icon: const Icon(Icons.auto_stories_outlined),
                                label: Text(t('ساخت درس از این ویدیو',
                                    'Build a lesson from this video')),
                              ),
                              if (_note.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 10),
                                  child: Text(
                                    _note,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      height: 1.5,
                                      color: cs.primary,
                                      decoration: TextDecoration.none,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
