// 🗂️ برچسبِ «کدام قسمتِ اپ» برای درخواست‌های AI؛ Worker با آن کارتِ همان قسمت را در پنل اعمال می‌کند.
import 'dart:async';

import 'package:flutter/widgets.dart';

const Symbol _kAiSectionZone = #zflutAiSection;

String get aiSection => (Zone.current[_kAiSectionZone] as String?) ?? '';

/// همه‌ی درخواست‌هایی که داخلِ [run] ساخته می‌شوند برچسبِ [part] می‌گیرند.
T withAiSection<T>(String part, T Function() run) =>
    runZoned(run, zoneValues: {_kAiSectionZone: part});

/// منبعِ محتوای تبِ کاوش → قسمت
String aiPartOfSource(String? source) => switch (source) {
      'ai' => 'story',
      'link' => 'link',
      'photo' || 'lens' => 'picture',
      'pdf' => 'pdf',
      'srt' => 'srt',
      _ => 'text',
    };

/// برای کارت‌هایی که بیرون از تبِ دروس استفاده می‌شوند (مثلاً تبِ لغات).
class AiSectionScope extends InheritedWidget {
  const AiSectionScope({super.key, required this.part, required super.child});
  final String part;

  static String of(BuildContext context) =>
      (context.getElementForInheritedWidgetOfExactType<AiSectionScope>()?.widget
              as AiSectionScope?)
          ?.part ??
      '';

  @override
  bool updateShouldNotify(AiSectionScope oldWidget) => oldWidget.part != part;
}
