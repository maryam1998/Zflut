import 'package:flutter_riverpod/flutter_riverpod.dart';

/// انتخابِ هم‌زمانِ زیرتب‌های لغات: 'words' / 'vocabInUse' / 'slang'
final wordsMixProvider = StateProvider<Set<String>>((ref) => const <String>{});

/// آیا زیرتبِ [tabKey] الان بخشی از یک انتخابِ چندتایی است؟
bool wordsMixOn(Set<String> mix, String tabKey) =>
    mix.length > 1 && mix.contains(tabKey);
