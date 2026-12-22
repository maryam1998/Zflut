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

const String _kDoneKey = 'zflut-onboarding-v1';
const String _kOldTourKey = 'zflut-tour-seen-v1'; // کاربرانِ قدیمی دوباره نبینند

// ترتیبِ متن‌ها: en, fa, es, de, fr, ar
const List<String> _codes = ['en', 'fa', 'es', 'de', 'fr', 'ar'];
const Map<String, List<String>> _s = {
  'welcome': ['Practice that feels real', 'تمرینی که واقعی است', 'Práctica que se siente real', 'Üben wie im echten Leben', 'Une pratique comme dans la vraie vie', 'تدريب كأنه حقيقي'],
  'start': ['Start', 'شروع', 'Empezar', 'Starten', 'Commencer', 'ابدأ'],
  'next': ['Continue', 'ادامه', 'Continuar', 'Weiter', 'Continuer', 'متابعة'],
  'native': ['What is your native language?', 'زبان مادری شما چیست؟', '¿Cuál es tu lengua materna?', 'Was ist deine Muttersprache?', 'Quelle est votre langue maternelle ?', 'ما هي لغتك الأم؟'],
  'search': ['Search for a language', 'جست‌وجوی زبان', 'Buscar un idioma', 'Sprache suchen', 'Rechercher une langue', 'ابحث عن لغة'],
  'ui': ['Preferred app language?', 'زبان دلخواه برنامه؟', '¿Idioma de la aplicación?', 'Sprache der App?', 'Langue de l’application ?', 'لغة التطبيق المفضلة؟'],
  't1': ['Choose your languages', 'زبان‌هایت را انتخاب کن', 'Elige tus idiomas', 'Wähle deine Sprachen', 'Choisissez vos langues', 'اختر لغاتك'],
  'b1': ['At the top of the screen, pick your native language and the languages you are learning.', 'بالای صفحه زبان مادری و زبان‌هایی را که یاد می‌گیری انتخاب کن.', 'Arriba, elige tu lengua materna y los idiomas que aprendes.', 'Wähle oben deine Muttersprache und deine Lernsprachen.', 'En haut, choisissez votre langue maternelle et les langues apprises.', 'في أعلى الشاشة اختر لغتك الأم واللغات التي تتعلمها.'],
  't2': ['Tap any word', 'روی هر کلمه بزن', 'Toca cualquier palabra', 'Tippe auf ein Wort', 'Touchez un mot', 'اضغط على أي كلمة'],
  'b2': ['See its translation, hear it and save it for review.', 'ترجمه‌اش را ببین، تلفظش را بشنو و برای مرور ذخیره کن.', 'Mira la traducción, escúchala y guárdala.', 'Sieh die Übersetzung, höre es und speichere es.', 'Voyez la traduction, écoutez-le et enregistrez-le.', 'شاهد ترجمتها واستمع إليها واحفظها.'],
  't3': ['Create your own story', 'داستان خودت را بساز', 'Crea tu historia', 'Erstelle deine Geschichte', 'Créez votre histoire', 'أنشئ قصتك'],
  'b3': ['In Story, choose a level and topic to get a story with translation and audio.', 'در بخش داستان، سطح و موضوع را انتخاب کن و داستانی با ترجمه و صدا بگیر.', 'En Historia, elige nivel y tema: con traducción y audio.', 'Wähle Niveau und Thema: mit Übersetzung und Audio.', 'Choisissez niveau et sujet : avec traduction et audio.', 'اختر المستوى والموضوع لتحصل على قصة مع ترجمة وصوت.'],
  't4': ['Review and remember', 'مرور کن و به خاطر بسپار', 'Repasa y recuerda', 'Wiederholen und merken', 'Révisez et retenez', 'راجع وتذكر'],
  'b4': ['Saved words return in Practice at the right time (Leitner box).', 'لغت‌های ذخیره‌شده در بخش تمرین در زمان مناسب (لایتنر) برمی‌گردند.', 'Las palabras vuelven en Práctica (caja Leitner).', 'Gespeicherte Wörter kommen in Übungen wieder (Leitner).', 'Les mots reviennent dans Pratique (boîte de Leitner).', 'تعود الكلمات في التمرين في الوقت المناسب (لايتنر).'],
};

/// آنبوردینگِ اولین اجرا: خوش‌آمد ← زبان مادری ← زبان برنامه ← راهنما
class OnboardingOverlay extends ConsumerStatefulWidget {
  const OnboardingOverlay({super.key});
  @override
  ConsumerState<OnboardingOverlay> createState() => _OnboardingState();
}

class _OnboardingState extends ConsumerState<OnboardingOverlay> {
  bool _visible = false;
  int _step = 0; // 0 خوش‌آمد، 1 مادری، 2 زبان برنامه، 3..6 راهنما
  String _query = '';

  @override
  void initState() {
    super.initState();
    try {
      final p = ref.read(sharedPrefsProvider);
      _visible = !(p.getBool(_kDoneKey) ?? false) && !(p.getBool(_kOldTourKey) ?? false);
    } catch (_) {}
  }

  void _finish() {
    try {
      ref.read(sharedPrefsProvider).setBool(_kDoneKey, true);
      final sel = ref.read(languageSelectionProvider);
      MlKitPrefetch.schedule(sel.native, sel.targets);
    } catch (_) {}
    setState(() => _visible = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    final c = context.appColors;
    final ui = ref.watch(appPrefsProvider).uiLang;
    final i = _codes.indexOf(ui).clamp(0, 5).toInt();
    String t(String k) => _s[k]![i];
    final native = ref.watch(languageSelectionProvider).native;

    Widget title(String text) => Text(text,
        textAlign: TextAlign.center,
        style: TextStyle(color: c.ink, fontSize: 22, fontWeight: FontWeight.w800));

    Widget body;
    if (_step == 0) {
      body = Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.translate_rounded, size: 96, color: c.gold),
        const SizedBox(height: 20),
        title('All Ling One'),
        const SizedBox(height: 12),
        Text(t('welcome'), textAlign: TextAlign.center, style: TextStyle(color: c.inkSoft, fontSize: 16)),
      ]);
    } else if (_step == 1) {
      final q = _query.trim().toLowerCase();
      final list = kSupportedLanguages
          .where((l) => l.enLabel.toLowerCase().contains(q) || l.faLabel.contains(q) || l.code == q)
          .toList();
      body = Column(children: [
        title(t('native')),
        const SizedBox(height: 14),
        TextField(
          onChanged: (v) => setState(() => _query = v),
          style: TextStyle(color: c.ink),
          decoration: InputDecoration(
            hintText: t('search'),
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
                onTap: () {
                  ref.read(languageSelectionProvider.notifier).setNative(l.code);
                  // زبان برنامه فوراً عوض می‌شود؛ اگر ترجمه ندارد، انگلیسی
                  ref.read(appPrefsProvider.notifier)
                      .setUiLang(kAppLanguages.containsKey(l.code) ? l.code : 'en');
                },
                leading: LangFlag(code: l.code, size: 30),
                label: ui == 'fa' ? l.faLabel : l.enLabel,
              );
            },
          ),
        ),
      ]);
    } else if (_step == 2) {
      final options = <String>{'en', if (kAppLanguages.containsKey(native)) native};
      body = Column(children: [
        title(t('ui')),
        const Spacer(),
        for (final code in options)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SizedBox(
              height: 64,
              child: _tile(
                selected: ui == code,
                onTap: () => ref.read(appPrefsProvider.notifier).setUiLang(code),
                leading: LangFlag(code: code, size: 30),
                label: kAppLanguages[code]!.label,
              ),
            ),
          ),
        const Spacer(),
      ]);
    } else {
      final n = _step - 2;
      const icons = [Icons.language, Icons.touch_app_rounded, Icons.auto_stories_rounded, Icons.school_rounded];
      body = Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        CircleAvatar(radius: 56, backgroundColor: c.goldSoft, child: Icon(icons[n - 1], size: 54, color: c.gold)),
        const SizedBox(height: 24),
        title(t('t$n')),
        const SizedBox(height: 12),
        Text(t('b$n'),
            textAlign: TextAlign.center,
            style: TextStyle(color: c.inkSoft, fontSize: 15.5, height: 1.7)),
      ]);
    }

    return Positioned.fill(
      child: Directionality(
        textDirection: kAppLanguages[ui]?.dir ?? TextDirection.ltr,
        child: Material(
          color: c.paper,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Column(children: [
                SizedBox(
                  height: 48,
                  child: _step == 0
                      ? null
                      : Row(children: [
                          BackButton(color: c.ink, onPressed: () => setState(() => _step--)),
                          Expanded(
                            child: LinearProgressIndicator(
                                value: _step / 6, minHeight: 8, color: c.gold, backgroundColor: c.goldSoft),
                          ),
                          const SizedBox(width: 48),
                        ]),
                ),
                const SizedBox(height: 12),
                Expanded(child: body),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: c.gold),
                    onPressed: () => _step == 6 ? _finish() : setState(() => _step++),
                    child: Text(t(_step == 0 || _step == 6 ? 'start' : 'next')),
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
