// 📖 کاورِ AI برای داستان/متن؛ تا آماده شدن همان آیکونِ قبلی دیده می‌شود.
import 'package:flutter/material.dart';
import 'package:sembast/blob.dart';

import 'topic_art.dart';

/// کلیدِ تصویرِ داستان/متن از روی عنوان (null = عنوان خالی).
String? storyArtKey(String title) {
  var name = title.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (name.length > 120) name = name.substring(0, 120).trim();
  return name.isEmpty ? null : 's:$name';
}

/// کلیدِ تصویرِ گرامر از روی جمله/عنوان و پرسش (null = هر دو خالی).
String? grammarArtKey(String title, String question) {
  String clean(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();
  final t = clean(title);
  final q = clean(question);
  var name = q.isEmpty || q == t ? t : (t.isEmpty ? q : '$t | $q');
  if (name.length > 200) name = name.substring(0, 200).trim();
  return name.isEmpty ? null : 'q:$name';
}

/// تصویرِ کارتِ اشتراکی: همان تصویرِ مشترک، فقط اگر از قبل ساخته شده باشد.
class SharedArt extends StatelessWidget {
  final String kind;
  final String title;
  final String question;

  /// فقط برای موردِ خودِ کاربر: تصویرِ گرامر اگر نبود ساخته شود.
  final bool generate;
  final double width;
  final double height;
  final Widget fallback;
  const SharedArt({
    super.key,
    required this.kind,
    required this.title,
    this.question = '',
    this.generate = false,
    this.width = double.infinity,
    this.height = 100,
    this.fallback = const SizedBox.shrink(),
  });

  @override
  Widget build(BuildContext context) {
    final key = kind == 'story' || kind == 'text'
        ? storyArtKey(title)
        : (kind == 'grammar' ? grammarArtKey(title, question) : null);
    if (key == null) return fallback;
    if (generate && kind == 'grammar') {
      TopicArtStore.instance.request(key);
    } else {
      TopicArtStore.instance.peek(key);
    }
    return ValueListenableBuilder<Blob?>(
      valueListenable: TopicArtStore.instance.watch(key),
      builder: (context, blob, _) => blob == null
          ? fallback
          : ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.memory(
                blob.bytes,
                width: width,
                height: height,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, __, ___) => fallback,
              ),
            ),
    );
  }
}

class StoryCover extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color background;
  final Color iconColor;
  const StoryCover({
    super.key,
    required this.title,
    required this.icon,
    required this.background,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    var name = title.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (name.length > 120) name = name.substring(0, 120).trim();
    final placeholder = Container(
      height: 64,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 28, color: iconColor),
    );
    if (name.isEmpty) return placeholder;
    final key = 's:$name';
    TopicArtStore.instance.request(key); // تکراری درخواست نمی‌شود
    return ValueListenableBuilder<Blob?>(
      valueListenable: TopicArtStore.instance.watch(key),
      builder: (context, blob, _) => blob == null
          ? placeholder
          : ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.memory(
                blob.bytes,
                height: 100,
                width: double.infinity,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, __, ___) => placeholder,
              ),
            ),
    );
  }
}
