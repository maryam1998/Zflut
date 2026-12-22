import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/storage/local_storage.dart' show sharedPrefsProvider;
import '../../../core/theme/app_theme_colors.dart';

// ═══════════════════════════════════════════════════════════════════
// راهنمای داخلِ اپ («؟» در هدر) — آموزشِ قدم‌به‌قدمِ همان بخشی که کاربر در آن است.
//
// برای افزودنِ راهنمای یک بخشِ جدید: قدم‌ها را (مثلِ پایین) بساز و یک
// _Guide با مسیرِ همان تب به _guides اضافه کن؛ دکمه‌ی «؟» خودکار دیده می‌شود.
// متن‌ها به ترتیبِ: en, fa, es, de, fr, ar
// ═══════════════════════════════════════════════════════════════════

const List<String> _codes = ['en', 'fa', 'es', 'de', 'fr', 'ar'];
const String _kSeenPrefix = 'zflut-guide-seen-';

typedef _T = List<String>;

enum _Visual { topics, search, card, actions, range }

class _Step {
  final _Visual visual;
  final IconData icon;
  final _T title;
  final _T body;
  final _T? tip;
  const _Step(this.visual, this.icon, this.title, this.body, {this.tip});
}

class _Guide {
  final String id;
  final IconData icon;
  final _T title;
  final List<_Step> steps;
  const _Guide(this.id, this.icon, this.title, this.steps);
}

const _Step _pickDictionary = _Step(
  _Visual.topics,
  Icons.grid_view_rounded,
  ['Pick a level and a topic', 'سطح و موضوع را انتخاب کن', 'Elige nivel y tema', 'Niveau und Thema wählen', 'Choisissez niveau et thème', 'اختر المستوى والموضوع'],
  ['Use the chips at the top to choose a level (A1–C2) or a school stage, then open a topic card such as Food or Travel.', 'از دکمه‌های بالا سطح (A1 تا C2) یا مقطع تحصیلی را انتخاب کن، بعد روی کارت یک موضوع مثل غذا یا سفر بزن.', 'Con los botones de arriba elige un nivel (A1–C2) o una etapa escolar y abre la tarjeta de un tema.', 'Wähle oben ein Niveau (A1–C2) oder eine Schulstufe und öffne dann eine Themenkarte.', 'Choisissez en haut un niveau (A1–C2) ou un cycle scolaire, puis ouvrez une carte de thème.', 'اختر من الأزرار العلوية المستوى (A1–C2) أو المرحلة الدراسية ثم افتح بطاقة موضوع.'],
  tip: ['A 🔒 lock means part of that topic belongs to Pro.', 'علامت 🔒 یعنی بخشی از آن موضوع مخصوص نسخه‌ی Pro است.', 'El 🔒 indica contenido Pro.', 'Das 🔒 markiert Pro-Inhalte.', 'Le 🔒 indique du contenu Pro.', 'علامة 🔒 تعني محتوى خاصاً بنسخة Pro.'],
);

const _Step _pickVocab = _Step(
  _Visual.topics,
  Icons.layers_rounded,
  ['Pick a level and a topic', 'سطح و موضوع را انتخاب کن', 'Elige nivel y tema', 'Niveau und Thema wählen', 'Choisissez niveau et thème', 'اختر المستوى والموضوع'],
  ['Choose a level, then open a topic card. Inside a topic, smaller category chips help you narrow the list.', 'سطح را انتخاب کن و کارت یک موضوع را باز کن. داخل موضوع، با دسته‌های ریزتر می‌توانی فهرست را محدودتر کنی.', 'Elige un nivel y abre un tema. Dentro, las subcategorías afinan la lista.', 'Wähle ein Niveau und öffne ein Thema. Unterkategorien grenzen die Liste ein.', 'Choisissez un niveau puis un thème. Les sous-catégories affinent la liste.', 'اختر المستوى ثم افتح موضوعاً. تساعدك الفئات الفرعية على تضييق القائمة.'],
  tip: ['A 🔒 lock means part of that topic belongs to Pro.', 'علامت 🔒 یعنی بخشی از آن موضوع مخصوص نسخه‌ی Pro است.', 'El 🔒 indica contenido Pro.', 'Das 🔒 markiert Pro-Inhalte.', 'Le 🔒 indique du contenu Pro.', 'علامة 🔒 تعني محتوى خاصاً بنسخة Pro.'],
);

const _Step _pickSlang = _Step(
  _Visual.topics,
  Icons.format_quote_rounded,
  ['Everyday slang by topic', 'اصطلاحات روزمره، دسته‌بندی‌شده', 'Jerga por temas', 'Umgangssprache nach Themen', 'L’argot par thème', 'العامية حسب الموضوع'],
  ['Open a topic such as feelings or money to learn the informal phrases people really use. You can also filter by level.', 'موضوعی مثل احساسات یا پول را باز کن و عبارت‌های خودمانیِ رایج را یاد بگیر. فیلتر سطح هم در دسترس است.', 'Abre un tema como emociones o dinero y aprende expresiones informales reales. También puedes filtrar por nivel.', 'Öffne ein Thema wie Gefühle oder Geld und lerne echte Umgangssprache. Auch nach Niveau filterbar.', 'Ouvrez un thème comme les émotions ou l’argent pour apprendre des expressions familières. Filtrage par niveau possible.', 'افتح موضوعاً مثل المشاعر أو المال لتتعلم العبارات العامية الشائعة، ويمكنك التصفية حسب المستوى.'],
  tip: ['A 🔒 lock means part of that topic belongs to Pro.', 'علامت 🔒 یعنی بخشی از آن موضوع مخصوص نسخه‌ی Pro است.', 'El 🔒 indica contenido Pro.', 'Das 🔒 markiert Pro-Inhalte.', 'Le 🔒 indique du contenu Pro.', 'علامة 🔒 تعني محتوى خاصاً بنسخة Pro.'],
);

const _Step _search = _Step(
  _Visual.search,
  Icons.search_rounded,
  ['Search in seconds', 'جست‌وجوی سریع', 'Busca en segundos', 'Schnell suchen', 'Recherche instantanée', 'بحث سريع'],
  ['Type in the search box to look through every topic at once. In a word list, the Sort button reorders by name or level.', 'در کادر جست‌وجو بنویس تا همه‌ی موضوع‌ها یک‌جا بررسی شوند. داخل فهرست لغات، دکمه‌ی «مرتب‌سازی» ترتیب را بر اساس نام یا سطح عوض می‌کند.', 'Escribe en el buscador para revisar todos los temas. En la lista, Ordenar reorganiza por nombre o nivel.', 'Das Suchfeld durchsucht alle Themen. In der Liste sortiert die Sortier-Taste nach Name oder Niveau.', 'La recherche parcourt tous les thèmes. Dans la liste, Trier classe par nom ou niveau.', 'اكتب في مربع البحث للبحث في كل المواضيع. وفي القائمة يعيد زر الترتيب تنظيمها حسب الاسم أو المستوى.'],
);

const _Step _listen = _Step(
  _Visual.card,
  Icons.translate_rounded,
  ['Translation and pronunciation', 'ترجمه و تلفظ', 'Traducción y pronunciación', 'Übersetzung und Aussprache', 'Traduction et prononciation', 'الترجمة والنطق'],
  ['Every card shows the translation in your languages. Tap 🔊 to hear it, and ↻ to get a better translation.', 'هر کارت ترجمه را به زبان‌های انتخابی‌ات نشان می‌دهد. برای شنیدن تلفظ روی 🔊 و برای ترجمه‌ی بهتر روی ↻ بزن.', 'Cada tarjeta muestra la traducción en tus idiomas. Toca 🔊 para escuchar y ↻ para una traducción mejor.', 'Jede Karte zeigt die Übersetzung in deinen Sprachen. 🔊 zum Anhören, ↻ für eine bessere Übersetzung.', 'Chaque carte affiche la traduction dans vos langues. 🔊 pour écouter, ↻ pour une meilleure traduction.', 'تعرض كل بطاقة الترجمة بلغاتك. المس 🔊 للاستماع و↻ لترجمة أفضل.'],
  tip: ['The play button at the bottom reads the words one after another.', 'دکمه‌ی پخش پایین صفحه لغت‌ها را پشت سر هم می‌خواند.', 'El botón de reproducción lee las palabras seguidas.', 'Die Wiedergabetaste liest die Wörter nacheinander vor.', 'Le bouton lecture lit les mots à la suite.', 'زر التشغيل أسفل الشاشة يقرأ الكلمات بالتتابع.'],
);

const _Step _save = _Step(
  _Visual.actions,
  Icons.bookmark_add_rounded,
  ['Save what you want to keep', 'کلمه‌ها را ذخیره کن', 'Guarda lo que quieras', 'Wörter speichern', 'Enregistrez vos mots', 'احفظ كلماتك'],
  ['Tap a word to open its card, then save it for your next story, to Grammar or to the Leitner box. ⭐ adds it to Favorites.', 'روی خود کلمه بزن تا کارتش باز شود؛ آن را برای داستان بعدی، گرامر یا لایتنر ذخیره کن. ⭐ آن را به علاقه‌مندی‌ها می‌برد.', 'Toca una palabra y guárdala para tu próxima historia, en Gramática o en la caja Leitner. ⭐ la añade a favoritos.', 'Tippe auf ein Wort und speichere es für die nächste Geschichte, Grammatik oder die Leitner-Box. ⭐ fügt es den Favoriten hinzu.', 'Touchez un mot puis enregistrez-le pour la prochaine histoire, la grammaire ou la boîte de Leitner. ⭐ l’ajoute aux favoris.', 'المس الكلمة لفتح بطاقتها واحفظها للقصة التالية أو القواعد أو صندوق لايتنر. و⭐ تضيفها للمفضلة.'],
  tip: ['Grammar and Leitner saving are Pro features.', 'ذخیره در گرامر و لایتنر مخصوص نسخه‌ی Pro است.', 'Gramática y Leitner son funciones Pro.', 'Grammatik und Leitner sind Pro-Funktionen.', 'Grammaire et Leitner sont réservés à Pro.', 'الحفظ في القواعد ولايتنر من ميزات Pro.'],
);

const _Step _practice = _Step(
  _Visual.range,
  Icons.videocam_rounded,
  ['Practise and track progress', 'تمرین کن و پیشرفتت را ببین', 'Practica y avanza', 'Üben und Fortschritt sehen', 'Pratiquez et suivez vos progrès', 'تدرّب وتابع تقدّمك'],
  ['Set the range you want to study, tick ○ on words you have learned, and press Practice for a video-call drill with those words.', 'بازه‌ی دلخواهت را مشخص کن، کنار لغت‌های یادگرفته‌شده ○ را بزن و با دکمه‌ی «تمرین» همان لغت‌ها را در تماس تصویری تمرین کن.', 'Elige el rango, marca ○ en las aprendidas y pulsa Practicar para ejercitarlas en videollamada.', 'Bereich festlegen, Gelerntes mit ○ abhaken und per Üben im Videoanruf trainieren.', 'Choisissez la plage, cochez ○ les mots acquis et lancez l’entraînement en appel vidéo.', 'حدّد النطاق وعلّم ○ على ما تعلمته واضغط تمرين للتدرّب عليها في مكالمة فيديو.'],
);

/// کلید = مسیرِ تب
const Map<String, _Guide> _guides = {
  '/words': _Guide('words', Icons.menu_book_rounded,
      ['My dictionary', 'دیکشنری من', 'Mi diccionario', 'Mein Wörterbuch', 'Mon dictionnaire', 'قاموسي'],
      [_pickDictionary, _search, _listen, _save, _practice]),
  '/vocab-in-use': _Guide('vocab', Icons.layers_rounded,
      ['Vocab in use', 'لغات کاربردی', 'Vocabulary in Use', 'Vocabulary in Use', 'Vocabulary in Use', 'Vocabulary in Use'],
      [_pickVocab, _search, _listen, _save, _practice]),
  '/slang': _Guide('slang', Icons.format_quote_rounded,
      ['Slang', 'اسلنگ', 'Expresiones coloquiales', 'Umgangssprache', 'Expressions familières', 'عبارات عامية'],
      [_pickSlang, _search, _listen, _save, _practice]),
};

const Map<String, _T> _ui = {
  'how': ['How this section works', 'آموزش همین بخش', 'Cómo funciona', 'So funktioniert es', 'Comment ça marche', 'كيف يعمل هذا القسم'],
  'help': ['Help for this section', 'راهنمای این بخش', 'Ayuda de esta sección', 'Hilfe zu diesem Bereich', 'Aide de cette section', 'مساعدة هذا القسم'],
  'step': ['Step', 'قدم', 'Paso', 'Schritt', 'Étape', 'الخطوة'],
  'of': ['of', 'از', 'de', 'von', 'sur', 'من'],
  'next': ['Next', 'بعدی', 'Siguiente', 'Weiter', 'Suivant', 'التالي'],
  'prev': ['Back', 'قبلی', 'Atrás', 'Zurück', 'Retour', 'السابق'],
  'done': ['Got it', 'فهمیدم', 'Entendido', 'Verstanden', 'Compris', 'فهمت'],
  'close': ['Close', 'بستن', 'Cerrar', 'Schließen', 'Fermer', 'إغلاق'],
  'story': ['Save for next story', 'ذخیره برای داستان بعدی', 'Guardar para la próxima historia', 'Für nächste Geschichte speichern', 'Enregistrer pour la prochaine histoire', 'حفظ للقصة التالية'],
  'grammar': ['Add to Grammar', 'افزودن به گرامر', 'Añadir a Gramática', 'Zur Grammatik', 'Ajouter à la grammaire', 'إضافة للقواعد'],
  'leitner': ['Add to Leitner', 'افزودن به لایتنر', 'Añadir a Leitner', 'Zu Leitner', 'Ajouter à Leitner', 'إضافة إلى لايتنر'],
  'search': ['Search words…', 'جستجوی لغت…', 'Buscar palabras…', 'Wörter suchen…', 'Rechercher un mot…', 'ابحث عن كلمة…'],
  'sort': ['Sort', 'مرتب‌سازی', 'Ordenar', 'Sortieren', 'Trier', 'ترتيب'],
  'practice': ['Practice', 'تمرین', 'Practicar', 'Üben', 'Pratiquer', 'تمرين'],
};

String _pick(BuildContext context, _T t) {
  final i = _codes.indexOf(Localizations.localeOf(context).languageCode);
  return t[i < 0 ? 0 : i];
}

/// دکمه‌ی «؟» در هدر. در بخش‌هایی که هنوز راهنما ندارند چیزی نشان نمی‌دهد.
class SectionHelpButton extends ConsumerStatefulWidget {
  const SectionHelpButton({super.key});

  @override
  ConsumerState<SectionHelpButton> createState() => _SectionHelpButtonState();
}

class _SectionHelpButtonState extends ConsumerState<SectionHelpButton> {
  @override
  Widget build(BuildContext context) {
    final guide = _guides[GoRouterState.of(context).matchedLocation];
    if (guide == null) return const SizedBox.shrink();
    final c = context.appColors;
    final key = '$_kSeenPrefix${guide.id}';
    var seen = true;
    try {
      seen = ref.read(sharedPrefsProvider).getBool(key) ?? false;
    } catch (_) {}

    return Tooltip(
      message: _pick(context, _ui['help']!),
      child: InkResponse(
        radius: 24,
        onTap: () {
          try {
            ref.read(sharedPrefsProvider).setBool(key, true);
          } catch (_) {}
          setState(() {});
          _showGuide(context, guide);
        },
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: c.headerText.withOpacity(0.10),
                  border: Border.all(color: c.gold, width: 1.4),
                ),
                child: Icon(Icons.question_mark_rounded,
                    size: 17, color: c.headerText),
              ),
              // نقطه‌ی «جدید» تا اولین باری که راهنما باز شود
              if (!seen)
                Positioned(
                  top: -1,
                  right: -1,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: c.rose,
                      border: Border.all(color: c.headerTo, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _showGuide(BuildContext context, _Guide guide) {
  final code = Localizations.localeOf(context).languageCode;
  final dir =
      (code == 'fa' || code == 'ar') ? TextDirection.rtl : TextDirection.ltr;
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) =>
        Directionality(textDirection: dir, child: _GuideSheet(guide: guide)),
  );
}

class _GuideSheet extends StatefulWidget {
  final _Guide guide;
  const _GuideSheet({required this.guide});

  @override
  State<_GuideSheet> createState() => _GuideSheetState();
}

class _GuideSheetState extends State<_GuideSheet> {
  final PageController _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int i) => _pages.animateToPage(i,
      duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic);

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final guide = widget.guide;
    final count = guide.steps.length;
    final last = _page == count - 1;

    return Container(
      height: MediaQuery.of(context).size.height * 0.84,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.paper,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // ── سربرگ ──
          Container(
            padding: const EdgeInsetsDirectional.fromSTEB(18, 14, 8, 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [c.headerFrom, c.headerTo]),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: c.gold,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(guide.icon, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_pick(context, guide.title),
                          style: TextStyle(
                              color: c.headerText,
                              fontSize: 17,
                              fontWeight: FontWeight.w800)),
                      Text(_pick(context, _ui['how']!),
                          style: TextStyle(
                              color: c.headerText.withOpacity(0.7),
                              fontSize: 12)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: _pick(context, _ui['close']!),
                  icon: Icon(Icons.close_rounded, color: c.headerText),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          // ── نوارِ قدم‌ها ──
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Row(
              children: [
                for (var i = 0; i < count; i++)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _go(i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 3, vertical: 4),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          height: 5,
                          decoration: BoxDecoration(
                            color: i <= _page ? c.gold : c.cardBorder,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _pages,
              itemCount: count,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (_, i) => _StepView(
                  step: guide.steps[i], number: i + 1, total: count),
            ),
          ),
          // ── دکمه‌ها ──
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
              child: Row(
                children: [
                  if (_page > 0) ...[
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: c.ink,
                        side: BorderSide(color: c.cardBorder),
                        minimumSize: const Size(92, 50),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: () => _go(_page - 1),
                      child: Text(_pick(context, _ui['prev']!)),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: c.gold,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 50),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: () => last
                          ? Navigator.of(context).pop()
                          : _go(_page + 1),
                      child: Text(
                          _pick(context, _ui[last ? 'done' : 'next']!),
                          style: const TextStyle(
                              fontSize: 15.5, fontWeight: FontWeight.w800)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepView extends StatelessWidget {
  final _Step step;
  final int number;
  final int total;
  const _StepView(
      {required this.step, required this.number, required this.total});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final tip = step.tip;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── تصویرِ کوچکِ همان قسمت از صفحه ──
          Container(
            constraints: const BoxConstraints(minHeight: 190),
            alignment: Alignment.center,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  c.goldSoft.withOpacity(0.65),
                  c.goldSoft.withOpacity(0.18),
                ],
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: ExcludeSemantics(child: _Mock(step.visual)),
          ),
          const SizedBox(height: 18),
          Text(
            '${_pick(context, _ui['step']!)} $number ${_pick(context, _ui['of']!)} $total',
            style: TextStyle(
                color: c.gold, fontSize: 12.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(step.icon, color: c.gold, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Text(_pick(context, step.title),
                    style: TextStyle(
                        color: c.ink,
                        fontSize: 20,
                        fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(_pick(context, step.body),
              style: TextStyle(color: c.inkSoft, fontSize: 15, height: 1.8)),
          if (tip != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.cardBorder),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lightbulb_outline_rounded,
                      size: 20, color: c.teal),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(_pick(context, tip),
                        style: TextStyle(
                            color: c.ink, fontSize: 13, height: 1.6)),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// نمونه‌های تصویریِ دکمه‌های واقعیِ صفحه (فقط نمایشی).
class _Mock extends StatelessWidget {
  final _Visual visual;
  const _Mock(this.visual);

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;

    Widget box(Widget child, {Color? color, double radius = 14}) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: color ?? c.surface,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: c.cardBorder),
          ),
          child: child,
        );
    Widget label(String s,
            {Color? color, double size = 13, FontWeight? weight}) =>
        Text(s,
            style: TextStyle(
                color: color ?? c.ink,
                fontSize: size,
                fontWeight: weight ?? FontWeight.w700));

    switch (visual) {
      case _Visual.topics:
        Widget tile(IconData i) => Container(
              width: 74,
              height: 62,
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: c.cardBorder),
              ),
              child: Icon(i, color: c.teal, size: 28),
            );
        return Column(mainAxisSize: MainAxisSize.min, children: [
          Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
            for (final (i, lv) in const ['A1', 'A2', 'B1', 'B2'].indexed)
              box(label(lv, color: i == 0 ? Colors.white : c.ink),
                  color: i == 0 ? c.gold : null, radius: 20),
          ]),
          const SizedBox(height: 14),
          Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
            tile(Icons.restaurant_rounded),
            tile(Icons.flight_takeoff_rounded),
            tile(Icons.home_rounded),
          ]),
        ]);

      case _Visual.search:
        return Column(mainAxisSize: MainAxisSize.min, children: [
          box(Row(children: [
            Icon(Icons.search_rounded, color: c.gold),
            const SizedBox(width: 10),
            Expanded(
                child: label(_pick(context, _ui['search']!),
                    color: c.inkSoft, weight: FontWeight.w500)),
          ])),
          const SizedBox(height: 12),
          box(
              Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.sort_rounded, size: 16, color: c.inkSoft),
                const SizedBox(width: 6),
                label(_pick(context, _ui['sort']!)),
              ]),
              radius: 20),
        ]);

      case _Visual.card:
        return box(Column(mainAxisSize: MainAxisSize.min, children: [
          Row(textDirection: TextDirection.ltr, children: [
            label('journey', size: 20, weight: FontWeight.w800),
            const Spacer(),
            Icon(Icons.volume_up_rounded, color: c.gold),
            const SizedBox(width: 12),
            Icon(Icons.star_border_rounded, color: c.inkSoft),
          ]),
          Divider(color: c.cardBorder),
          Row(textDirection: TextDirection.ltr, children: [
            Icon(Icons.refresh_rounded, size: 20, color: c.inkSoft),
            const Spacer(),
            label('سفر', color: c.translationText, size: 17),
          ]),
        ]));

      case _Visual.actions:
        Widget action(IconData i, String k) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: box(Row(children: [
                Icon(i, size: 19, color: c.gold),
                const SizedBox(width: 10),
                Expanded(child: label(_pick(context, _ui[k]!))),
              ])),
            );
        return Column(mainAxisSize: MainAxisSize.min, children: [
          action(Icons.bookmark_add_rounded, 'story'),
          action(Icons.extension_rounded, 'grammar'),
          action(Icons.style_outlined, 'leitner'),
        ]);

      case _Visual.range:
        return Column(mainAxisSize: MainAxisSize.min, children: [
          box(Row(textDirection: TextDirection.ltr, children: [
            Icon(Icons.remove_circle_outline, color: c.inkSoft),
            const SizedBox(width: 6),
            label('1 – 20', size: 15),
            const SizedBox(width: 6),
            Icon(Icons.add_circle_outline, color: c.inkSoft),
            const Spacer(),
            Icon(Icons.check_circle_rounded, color: c.teal),
          ])),
          const SizedBox(height: 12),
          box(
              Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.videocam_rounded,
                    size: 19, color: Colors.white),
                const SizedBox(width: 8),
                label(_pick(context, _ui['practice']!), color: Colors.white),
              ]),
              color: c.teal),
        ]);
    }
  }
}
