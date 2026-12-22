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
  'skip': ['Skip', 'رد کردن', 'Omitir', 'Überspringen', 'Passer', 'تخطي'],
  't1': ['Choose your languages', 'زبان‌هایت را انتخاب کن', 'Elige tus idiomas', 'Wähle deine Sprachen', 'Choisissez vos langues', 'اختر لغاتك'],
  'b1': ['At the top of the screen, tap the circles and pick one or more languages to learn. Translations follow your choice.', 'بالای صفحه روی دایره‌ها بزن و یک یا چند زبان برای یادگیری انتخاب کن. ترجمه‌ها طبق همین انتخاب نشان داده می‌شوند.', 'Arriba, toca los círculos y elige uno o más idiomas para aprender. Las traducciones siguen tu elección.', 'Tippe oben auf die Kreise und wähle eine oder mehrere Lernsprachen. Die Übersetzungen richten sich danach.', 'En haut de l’écran, touchez les cercles et choisissez une ou plusieurs langues à apprendre. Les traductions suivent votre choix.', 'في أعلى الشاشة المس الدوائر واختر لغة أو أكثر لتتعلمها. تتبع الترجمات اختيارك.'],
  't2': ['Four main sections', 'چهار بخش اصلی', 'Cuatro secciones', 'Vier Hauptbereiche', 'Quatre sections', 'أربعة أقسام رئيسية'],
  'b2': ['Lessons: ready-made everyday conversations.\nWords: My dictionary, Vocab in use and Slang.\nExplore: Story, Grammar and Talk.\nPractice: Review and Favorites.', 'دروس: مکالمه‌های آماده‌ی روزمره\nلغات: دیکشنری من، لغات کاربردی و اسلنگ\nکاوش: داستان‌ساز، گرامر و تمرین مکالمه\nمرور: مرور لغت‌ها و علاقه‌مندی‌ها', 'Lecciones: diálogos cotidianos.\nPalabras: Mi diccionario, vocabulario y expresiones coloquiales.\nExplorar: relatos, gramática y práctica oral.\nRepaso: repaso y destacados.', 'Lektionen: Alltagsdialoge.\nWörter: Mein Wörterbuch, Wortschatz und Umgangssprache.\nEntdecken: Geschichten, Grammatik und Sprechübung.\nWiederholen: Wiederholung und Markiertes.', 'Leçons : dialogues du quotidien.\nMots : Mon dictionnaire, vocabulaire et expressions familières.\nExplorer : histoires, grammaire et oral.\nRévision : révision et favoris.', 'دروس: حوارات يومية جاهزة.\nالكلمات: قاموسي والمفردات والعبارات العامية.\nاستكشاف: القصص والقواعد والتحدّث.\nالمراجعة: المراجعة والمفضّلة.'],
  't3': ['Tap any word', 'روی هر کلمه بزن', 'Toca cualquier palabra', 'Tippe auf ein Wort', 'Touchez un mot', 'المس أي كلمة'],
  'b3': ['A card opens with the translation. You can hear the word and save it.', 'کارتی با ترجمه‌ی کلمه باز می‌شود. می‌توانی تلفظش را بشنوی و ذخیره‌اش کنی.', 'Se abre una tarjeta con la traducción. Puedes escuchar la palabra y guardarla.', 'Eine Karte mit der Übersetzung öffnet sich. Du kannst das Wort anhören und speichern.', 'Une carte s’ouvre avec la traduction. Vous pouvez écouter le mot et l’enregistrer.', 'تظهر بطاقة بالترجمة. يمكنك سماع الكلمة وحفظها.'],
  't4': ['Build your own story', 'داستان خودت را بساز', 'Crea tu propia historia', 'Erstelle deine Geschichte', 'Créez votre histoire', 'أنشئ قصتك'],
  'b4': ['In Explore › Story, choose a level and topic, add your own words, and get a story with translation and audio.', 'در «کاوش ← داستان‌ساز» سطح و موضوع را انتخاب کن، لغت‌های خودت را اضافه کن و داستانی با ترجمه و صدا بگیر.', 'En Explorar, abre el generador de relatos: elige nivel y tema, añade tus palabras y recibe una historia con traducción y audio.', 'Unter Entdecken, Geschichten: Niveau und Thema wählen, eigene Wörter hinzufügen und eine Geschichte mit Übersetzung und Audio erhalten.', 'Dans Explorer, ouvrez les histoires : choisissez niveau et thème, ajoutez vos mots et obtenez une histoire avec traduction et audio.', 'في استكشاف ثم القصص اختر المستوى والموضوع وأضف كلماتك لتحصل على قصة مع الترجمة والصوت.'],
  't5': ['Review and remember', 'مرور کن و به خاطر بسپار', 'Repasa y recuerda', 'Wiederholen und merken', 'Révisez et retenez', 'راجع وتذكر'],
  'b5': ['Words you add to review come back in Practice after 1, 3, 7, 14 and 30 days (Leitner box). Forgotten ones return sooner.', 'لغت‌هایی که به مرور اضافه می‌کنی در بخش «مرور» بعد از ۱، ۳، ۷، ۱۴ و ۳۰ روز برمی‌گردند (لایتنر). اگر فراموش کنی، زودتر می‌آیند.', 'Las palabras que añades al repaso vuelven a los 1, 3, 7, 14 y 30 días (caja de Leitner). Las olvidadas vuelven antes.', 'Wörter im Training kommen nach 1, 3, 7, 14 und 30 Tagen zurück (Leitner-Box). Vergessene früher.', 'Les mots ajoutés à la révision reviennent après 1, 3, 7, 14 et 30 jours (boîte de Leitner). Les mots oubliés reviennent plus tôt.', 'تعود الكلمات المضافة للمراجعة بعد 1 و3 و7 و14 و30 يوماً (صندوق لايتنر). والمنسية تعود أسرع.'],
  't6': ['Settings and help', 'تنظیمات و راهنما', 'Ajustes y ayuda', 'Einstellungen und Hilfe', 'Réglages et aide', 'الإعدادات والمساعدة'],
  'b6': ['The ☰ menu at the top right holds themes, fonts, voices, your account and the Help center. You can replay these slides from there.', 'منوی ☰ در بالا سمت راست: تم، فونت، صدا، حساب کاربری و مرکز راهنما. همین اسلایدها را هم از مرکز راهنما می‌توانی دوباره ببینی.', 'El menú ☰ arriba a la derecha reúne temas, fuentes, voces, tu cuenta y el centro de ayuda. Desde allí puedes volver a ver estas pantallas.', 'Das Menü ☰ oben rechts enthält Designs, Schriften, Stimmen, dein Konto und die Hilfe. Dort kannst du diese Seiten erneut ansehen.', 'Le menu ☰ en haut à droite contient thèmes, polices, voix, compte et centre d’aide. Vous pouvez y revoir ces écrans.', 'قائمة ☰ أعلى اليمين تضم السمات والخطوط والأصوات وحسابك ومركز المساعدة. ويمكنك إعادة عرض هذه الشرائح من هناك.'],
};

/// آنبوردینگِ اولین اجرا: خوش‌آمد ← زبان مادری ← زبان برنامه ← راهنما
class OnboardingOverlay extends ConsumerStatefulWidget {
  const OnboardingOverlay({super.key});

  static final ValueNotifier<int> _replayTick = ValueNotifier<int>(0);

  /// دیدنِ دوباره‌ی اسلایدهای آشنایی (از مرکز راهنما) — بدونِ انتخابِ زبان.
  static void replay() => _replayTick.value++;

  @override
  ConsumerState<OnboardingOverlay> createState() => _OnboardingState();
}

class _OnboardingState extends ConsumerState<OnboardingOverlay> {
  bool _visible = false;
  int _step = 0; // 0 خوش‌آمد، 1 مادری، 2 زبان برنامه، 3..8 راهنما
  bool _replay = false;
  static const int _firstSlide = 3;
  static const int _lastStep = 8;
  String _query = '';

  @override
  void initState() {
    super.initState();
    try {
      final p = ref.read(sharedPrefsProvider);
      _visible = !(p.getBool(_kDoneKey) ?? false) && !(p.getBool(_kOldTourKey) ?? false);
    } catch (_) {}
    OnboardingOverlay._replayTick.addListener(_onReplay);
  }

  void _onReplay() {
    if (!mounted) return;
    setState(() {
      _visible = true;
      _replay = true;
      _step = _firstSlide;
    });
  }

  @override
  void dispose() {
    OnboardingOverlay._replayTick.removeListener(_onReplay);
    super.dispose();
  }

  void _finish() {
    try {
      ref.read(sharedPrefsProvider).setBool(_kDoneKey, true);
      final sel = ref.read(languageSelectionProvider);
      MlKitPrefetch.schedule(sel.native, sel.targets);
    } catch (_) {}
    setState(() {
      _visible = false;
      _replay = false;
    });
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
      const icons = [
        Icons.language,
        Icons.dashboard_rounded,
        Icons.touch_app_rounded,
        Icons.auto_stories_rounded,
        Icons.school_rounded,
        Icons.menu_rounded,
      ];
      // اسکرول‌پذیر تا روی گوشیِ کوچک یا فونتِ بزرگ سرریز نکند
      body = Center(
        child: SingleChildScrollView(
          key: ValueKey(_step),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            CircleAvatar(radius: 56, backgroundColor: c.goldSoft, child: Icon(icons[n - 1], size: 54, color: c.gold)),
            const SizedBox(height: 24),
            title(t('t$n')),
            const SizedBox(height: 12),
            Text(t('b$n'),
                textAlign: TextAlign.center,
                style: TextStyle(color: c.inkSoft, fontSize: 15.5, height: 1.8)),
          ]),
        ),
      );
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
                          if (_replay && _step == _firstSlide)
                            const SizedBox(width: 48)
                          else
                            BackButton(color: c.ink, onPressed: () => setState(() => _step--)),
                          Expanded(
                            child: LinearProgressIndicator(
                                value: _replay
                                    ? (_step - _firstSlide + 1) / (_lastStep - _firstSlide + 1)
                                    : _step / _lastStep,
                                minHeight: 8,
                                color: c.gold,
                                backgroundColor: c.goldSoft),
                          ),
                          if (_step >= _firstSlide)
                            TextButton(
                              onPressed: _finish,
                              child: Text(t('skip'), style: TextStyle(color: c.inkSoft)),
                            )
                          else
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
                    onPressed: () => _step == _lastStep ? _finish() : setState(() => _step++),
                    child: Text(t(_step == 0 || _step == _lastStep ? 'start' : 'next')),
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
