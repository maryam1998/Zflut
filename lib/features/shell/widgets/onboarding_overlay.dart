import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/app_prefs_provider.dart';
import '../../../core/providers/language_selection_provider.dart';
import '../../../core/storage/local_storage.dart' show sharedPrefsProvider;
import '../../../core/theme/app_theme_colors.dart';
import '../../../core/translate/mlkit_prefetch.dart';
import '../../../core/constants/app_languages.dart';
import '../../../core/constants/supported_languages.dart';
import '../../../core/widgets/lang_flag.dart';
import 'spotlight_tour.dart';
import 'tour_extras.dart';

const String _kDoneKey = 'zflut-onboarding-v1';

const Map<String, List<String>> _s = {
  'en': ["What's your native language?", 'Search for a language'],
  'fa': ['زبان مادری شما چیست؟', 'جست‌وجوی زبان'],
  'es': ['¿Cuál es tu lengua materna?', 'Buscar un idioma'],
  'de': ['Was ist deine Muttersprache?', 'Sprache suchen'],
  'fr': ['Quelle est votre langue maternelle ?', 'Rechercher une langue'],
  'ar': ['ما هي لغتك الأم؟', 'ابحث عن لغة'],
};

/// آنبوردینگِ اولین اجرا: فقط زبان مادری، سپس تور برنامه
class OnboardingOverlay extends ConsumerStatefulWidget {
  const OnboardingOverlay({super.key});

  /// دیدنِ دوباره (از مرکز راهنما): خودِ تور اجرا می‌شود.
  static void replay() => SpotlightTour.replay();

  @override
  ConsumerState<OnboardingOverlay> createState() => _OnboardingState();
}

class _OnboardingState extends ConsumerState<OnboardingOverlay> {
  bool _visible = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    try {
      _visible = !(ref.read(sharedPrefsProvider).getBool(_kDoneKey) ?? false);
    } catch (_) {}
  }

  void _pick(String code) {
    ref.read(languageSelectionProvider.notifier).setNative(code);
    ref.read(appPrefsProvider.notifier)
        .setUiLang(kAppLanguages.containsKey(code) ? code : 'en');
    try {
      final p = ref.read(sharedPrefsProvider);
      p.setBool(_kDoneKey, true);
      p.setBool(kTourPendingKey, true);
      final sel = ref.read(languageSelectionProvider);
      MlKitPrefetch.schedule(sel.native, sel.targets);
    } catch (_) {}
    setState(() => _visible = false);
    SpotlightTour.startAfterOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    final c = context.appColors;
    final ui = ref.watch(appPrefsProvider).uiLang;
    final t = _s[ui] ?? _s['en']!;
    final native = ref.watch(languageSelectionProvider).native;
    final q = _query.trim().toLowerCase();
    final list = kSupportedLanguages
        .where((l) => l.enLabel.toLowerCase().contains(q) || l.faLabel.contains(q) || l.code == q)
        .toList();

    return Positioned.fill(
      child: Directionality(
        textDirection: kAppLanguages[ui]?.dir ?? TextDirection.ltr,
        child: Material(
          color: c.paper,
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 24, 20, 16 + MediaQuery.of(context).viewInsets.bottom),
              child: Column(children: [
                Text(t[0],
                    textAlign: TextAlign.center,
                    style: TextStyle(color: c.ink, fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                TextField(
                  onChanged: (v) => setState(() => _query = v),
                  style: TextStyle(color: c.ink),
                  decoration: InputDecoration(
                    hintText: t[1],
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: GridView.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2, mainAxisExtent: 60, crossAxisSpacing: 10, mainAxisSpacing: 10),
                    itemCount: list.length,
                    itemBuilder: (_, n) {
                      final l = list[n];
                      return _tile(
                        selected: l.code == native,
                        onTap: () => _pick(l.code),
                        leading: LangFlag(code: l.code, size: 30),
                        label: ui == 'fa' ? l.faLabel : l.enLabel,
                      );
                    },
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tile({required bool selected, required VoidCallback onTap, required Widget leading, required String label}) {
    final c = context.appColors;
    return Material(
      color: selected ? c.goldSoft : c.paper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: selected ? c.gold : c.cardBorder, width: selected ? 2 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(children: [
            leading,
            const SizedBox(width: 10),
            Expanded(child: Text(label, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.ink, fontWeight: FontWeight.w600))),
          ]),
        ),
      ),
    );
  }
}
