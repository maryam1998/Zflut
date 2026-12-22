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

enum _Visual { topics, search, card, actions, range, grid, rows }

class _Step {
  final _Visual visual;
  final IconData icon;
  final _T title;
  final _T body;
  final _T? tip;

  /// آیکون + برچسب برای تصویرهای grid و rows
  final List<(IconData, _T)> items;
  const _Step(this.visual, this.icon, this.title, this.body,
      {this.tip, this.items = const []});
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

const _Step _stModes = _Step(
  _Visual.grid,
  Icons.auto_stories_rounded,
  ['Four tools in one place', 'چهار ابزار در یک جا', 'Cuatro herramientas en una', 'Vier Werkzeuge an einem Ort', 'Quatre outils en un', 'أربع أدوات في مكان واحد'],
  ['Create a story with your own words, import your own texts to read, open your saved stories, or see the words waiting for the next story.', 'با لغت‌های خودت داستان بساز، متن دلخواهت را وارد کن و بخوان، داستان‌های ذخیره‌شده را باز کن، یا لغت‌های منتظرِ داستان بعدی را ببین.', 'Crea una historia con tus palabras, importa textos para leer, abre tus historias guardadas o revisa las palabras para la próxima.', 'Erstelle eine Geschichte mit deinen Wörtern, importiere Texte, öffne gespeicherte Geschichten oder sieh die vorgemerkten Wörter.', 'Créez une histoire avec vos mots, importez des textes, rouvrez vos histoires ou voyez les mots prévus pour la prochaine.', 'أنشئ قصة بكلماتك، أو استورد نصوصاً للقراءة، أو افتح قصصك المحفوظة، أو اطّلع على كلمات القصة القادمة.'],
  items: [
    (Icons.auto_fix_high, ['Create story', 'ساخت داستان', 'Crear historia', 'Geschichte erstellen', 'Créer une histoire', 'إنشاء قصة']),
    (Icons.upload_file_outlined, ['Import & read', 'ایمپورت و خواندن', 'Importar y leer', 'Import & Lesen', 'Importer & lire', 'استيراد وقراءة']),
    (Icons.local_library_outlined, ['Saved', 'ذخیره‌شده‌ها', 'Guardado', 'Gespeichert', 'Enregistré', 'المحفوظات']),
    (Icons.bookmark_outline, ['Saved for next story', 'ذخیره برای داستان بعدی', 'Para la próxima historia', 'Für die nächste Geschichte', 'Pour la prochaine histoire', 'محفوظ للقصة القادمة']),
  ],
);

const _Step _stSettings = _Step(
  _Visual.rows,
  Icons.tune_rounded,
  ['Shape your story', 'داستان را تنظیم کن', 'Configura tu historia', 'Geschichte einstellen', 'Réglez votre histoire', 'اضبط قصتك'],
  ['In Create story, choose the language, your level (A1–C2), the type of content and the length.', 'در «ساخت داستان» زبان داستان، سطح خودت (A1 تا C2)، نوع محتوا و طول داستان را انتخاب کن.', 'En Crear historia elige el idioma, tu nivel (A1–C2), el tipo de contenido y la longitud.', 'Wähle unter „Geschichte erstellen“ Sprache, Niveau (A1–C2), Inhaltsart und Länge.', 'Dans Créer une histoire, choisissez la langue, le niveau (A1–C2), le type de contenu et la longueur.', 'في إنشاء قصة اختر اللغة ومستواك (A1–C2) ونوع المحتوى وطول القصة.'],
  items: [
    (Icons.language_rounded, ['Language', 'زبان داستان', 'Idioma', 'Sprache', 'Langue', 'اللغة']),
    (Icons.bar_chart_rounded, ['Level A1–C2', 'سطح A1 تا C2', 'Nivel A1–C2', 'Niveau A1–C2', 'Niveau A1–C2', 'المستوى A1–C2']),
    (Icons.category_rounded, ['Content type', 'نوع محتوا', 'Tipo de contenido', 'Inhaltsart', 'Type de contenu', 'نوع المحتوى']),
    (Icons.straighten_rounded, ['Length', 'طول داستان', 'Longitud', 'Länge', 'Longueur', 'الطول']),
  ],
);

const _Step _stCreate = _Step(
  _Visual.rows,
  Icons.edit_note_rounded,
  ['Add your words and create', 'لغت‌هایت را اضافه کن و بساز', 'Añade palabras y crea', 'Wörter hinzufügen und erstellen', 'Ajoutez vos mots et créez', 'أضف كلماتك وأنشئ'],
  ['Type the words you want to learn or pick from your saved ones, choose the translation languages, then create. Read it, listen to it and save it.', 'لغت‌هایی که می‌خواهی یاد بگیری را بنویس یا از ذخیره‌شده‌ها انتخاب کن، زبان‌های ترجمه را مشخص کن و داستان را بساز. بعد بخوان، گوش بده و ذخیره کن.', 'Escribe las palabras o elígelas de las guardadas, selecciona los idiomas de traducción y crea. Luego lee, escucha y guarda.', 'Wörter eintippen oder aus gespeicherten wählen, Übersetzungssprachen festlegen, erstellen. Dann lesen, hören, speichern.', 'Saisissez vos mots ou choisissez-les, sélectionnez les langues de traduction puis créez. Lisez, écoutez et enregistrez.', 'اكتب الكلمات أو اخترها من المحفوظة وحدد لغات الترجمة ثم أنشئ. بعدها اقرأ واستمع واحفظ.'],
  items: [
    (Icons.add_circle_outline_rounded, ['Your words', 'لغت‌های تو', 'Tus palabras', 'Deine Wörter', 'Vos mots', 'كلماتك']),
    (Icons.translate_rounded, ['Translation languages', 'زبان‌های ترجمه', 'Idiomas de traducción', 'Übersetzungssprachen', 'Langues de traduction', 'لغات الترجمة']),
    (Icons.auto_awesome_rounded, ['Create story', 'ساخت داستان', 'Crear historia', 'Geschichte erstellen', 'Créer une histoire', 'إنشاء قصة']),
  ],
  tip: ['Add at least one word before creating.', 'برای ساخت داستان حداقل یک لغت لازم است.', 'Añade al menos una palabra.', 'Füge mindestens ein Wort hinzu.', 'Ajoutez au moins un mot.', 'أضف كلمة واحدة على الأقل.'],
);

const _Step _stImport = _Step(
  _Visual.grid,
  Icons.upload_file_rounded,
  ['Read your own content', 'متن خودت را بخوان', 'Lee tu propio contenido', 'Eigene Inhalte lesen', 'Lisez vos contenus', 'اقرأ محتواك'],
  ['In Import & read, open a PDF, a photo, a web link or pasted text. Tap any word to see its translation. You can also translate SRT subtitle files.', 'در «ایمپورت و خواندن» PDF، عکس، لینک وب یا متنِ کپی‌شده را باز کن و روی هر لغت بزن تا ترجمه‌اش را ببینی. فایل زیرنویس SRT هم ترجمه می‌شود.', 'En Importar y leer abre un PDF, una foto, un enlace o texto pegado. Toca cualquier palabra para traducirla. También traduce subtítulos SRT.', 'Unter Import & Lesen: PDF, Foto, Weblink oder eingefügten Text öffnen. Jedes Wort antippen. Auch SRT-Untertitel übersetzbar.', 'Dans Importer & lire, ouvrez un PDF, une photo, un lien ou un texte collé. Touchez un mot pour le traduire. Les sous-titres SRT aussi.', 'في استيراد وقراءة افتح ملف PDF أو صورة أو رابطاً أو نصاً ملصقاً. المس أي كلمة لترجمتها. ويمكنك ترجمة ملفات SRT.'],
  items: [
    (Icons.picture_as_pdf_rounded, ['PDF', 'PDF', 'PDF', 'PDF', 'PDF', 'PDF']),
    (Icons.image_rounded, ['Photo', 'عکس', 'Foto', 'Foto', 'Photo', 'صورة']),
    (Icons.link_rounded, ['Link', 'لینک', 'Enlace', 'Link', 'Lien', 'رابط']),
    (Icons.content_paste_rounded, ['Paste text', 'متن دلخواه', 'Pegar texto', 'Text einfügen', 'Coller du texte', 'لصق نص']),
  ],
);

const _Step _grAdd = _Step(
  _Visual.rows,
  Icons.extension_rounded,
  ['Collect grammar notes', 'نکته‌های گرامری را جمع کن', 'Reúne notas de gramática', 'Grammatiknotizen sammeln', 'Rassemblez des notes', 'اجمع ملاحظات القواعد'],
  ['While reading, tap a word or select a sentence and choose “Add to Grammar”. The explanation is saved here.', 'وقتی متنی می‌خوانی، روی لغت بزن یا جمله را انتخاب کن و «افزودن به گرامر» را بزن. توضیحش همین‌جا ذخیره می‌شود.', 'Al leer, toca una palabra o selecciona una frase y elige «Añadir a Gramática». La explicación se guarda aquí.', 'Beim Lesen ein Wort antippen oder einen Satz markieren und „Zur Grammatik“ wählen. Die Erklärung landet hier.', 'En lisant, touchez un mot ou sélectionnez une phrase puis « Ajouter à la grammaire ». L’explication est enregistrée ici.', 'أثناء القراءة المس كلمة أو حدّد جملة واختر إضافة للقواعد، فيُحفظ الشرح هنا.'],
  items: [
    (Icons.touch_app_rounded, ['Tap a word', 'روی لغت بزن', 'Toca una palabra', 'Wort antippen', 'Touchez un mot', 'المس كلمة']),
    (Icons.extension_rounded, ['Add to Grammar', 'افزودن به گرامر', 'Añadir a Gramática', 'Zur Grammatik', 'Ajouter à la grammaire', 'إضافة للقواعد']),
  ],
  tip: ['Adding your own notes is a Pro feature.', 'افزودن نکته‌ی جدید مخصوص نسخه‌ی Pro است.', 'Añadir notas es una función Pro.', 'Eigene Notizen sind eine Pro-Funktion.', 'L’ajout de notes est réservé à Pro.', 'إضافة الملاحظات ميزة Pro.'],
);

const _Step _grBrowse = _Step(
  _Visual.grid,
  Icons.folder_open_rounded,
  ['Neatly organised', 'مرتب و دسته‌بندی‌شده', 'Todo ordenado', 'Übersichtlich sortiert', 'Bien organisé', 'منظّم ومرتّب'],
  ['Open a language card, then a topic card to see your notes, newest first. Use “Select / delete” to clean up.', 'اول کارت زبان و بعد کارت موضوع را باز کن تا نکته‌ها را از جدیدترین ببینی. برای پاک‌سازی از «انتخاب / حذف» استفاده کن.', 'Abre el idioma y luego el tema para ver tus notas, las nuevas primero. Usa Seleccionar/eliminar para limpiar.', 'Erst Sprache, dann Thema öffnen: neueste Notizen zuerst. Mit Auswählen/Löschen aufräumen.', 'Ouvrez la langue puis le thème pour voir vos notes, les plus récentes d’abord. Sélectionner/supprimer pour trier.', 'افتح بطاقة اللغة ثم الموضوع لرؤية ملاحظاتك، الأحدث أولاً. استخدم تحديد/حذف للتنظيف.'],
  items: [
    (Icons.public_rounded, ['Language', 'زبان', 'Idioma', 'Sprache', 'Langue', 'اللغة']),
    (Icons.topic_rounded, ['Topic', 'موضوع', 'Tema', 'Thema', 'Thème', 'الموضوع']),
  ],
);

const _Step _grAsk = _Step(
  _Visual.rows,
  Icons.forum_rounded,
  ['Ask your AI teacher', 'از معلم هوشمند بپرس', 'Pregunta a tu profesor IA', 'Frag deine KI-Lehrkraft', 'Interrogez votre prof IA', 'اسأل معلمك الذكي'],
  ['Under each note, type a follow-up question. You can edit your question or refresh the latest answer.', 'زیر هر نکته سؤال بعدی‌ات را بنویس. می‌توانی سؤال را ویرایش کنی یا آخرین جواب را رفرش کنی.', 'Debajo de cada nota escribe otra pregunta. Puedes editarla o regenerar la última respuesta.', 'Unter jeder Notiz nachfragen. Frage bearbeiten oder letzte Antwort neu laden.', 'Sous chaque note, posez une question. Modifiez-la ou actualisez la dernière réponse.', 'اكتب سؤالاً تحت كل ملاحظة. يمكنك تعديله أو تحديث آخر إجابة.'],
  items: [
    (Icons.send_rounded, ['Ask', 'بپرس', 'Preguntar', 'Fragen', 'Demander', 'اسأل']),
    (Icons.edit_outlined, ['Edit question', 'ویرایش سؤال', 'Editar pregunta', 'Frage bearbeiten', 'Modifier', 'تعديل السؤال']),
    (Icons.refresh_rounded, ['Refresh answer', 'رفرش جواب', 'Regenerar', 'Neu laden', 'Actualiser', 'تحديث الإجابة']),
  ],
);

const _Step _spSetup = _Step(
  _Visual.rows,
  Icons.record_voice_over_rounded,
  ['Set up your partner', 'هم‌صحبتت را آماده کن', 'Prepara a tu compañero', 'Gesprächspartner wählen', 'Préparez votre partenaire', 'جهّز شريك المحادثة'],
  ['Choose the practice language, a character and your level. The partner speaks to match them.', 'زبان تمرین، شخصیت و سطح خودت را انتخاب کن تا هم‌صحبت متناسب با آن حرف بزند.', 'Elige el idioma, un personaje y tu nivel. Tu compañero se adapta.', 'Übungssprache, Figur und Niveau wählen. Der Partner passt sich an.', 'Choisissez la langue, un personnage et votre niveau. Le partenaire s’adapte.', 'اختر لغة التمرين والشخصية ومستواك ليتحدث الشريك بما يناسبك.'],
  items: [
    (Icons.translate_rounded, ['Practice language', 'زبان تمرین', 'Idioma', 'Übungssprache', 'Langue', 'لغة التمرين']),
    (Icons.face_rounded, ['Character', 'شخصیت', 'Personaje', 'Figur', 'Personnage', 'الشخصية']),
    (Icons.bar_chart_rounded, ['Level', 'سطح', 'Nivel', 'Niveau', 'Niveau', 'المستوى']),
  ],
);

const _Step _spTalk = _Step(
  _Visual.grid,
  Icons.videocam_rounded,
  ['Chat or video call', 'چت یا تماس تصویری', 'Chat o videollamada', 'Chat oder Videoanruf', 'Chat ou appel vidéo', 'دردشة أو مكالمة فيديو'],
  ['Write a sentence and send it, or switch to the video call and simply speak.', 'جمله‌ات را بنویس و بفرست، یا به حالت تماس تصویری برو و راحت حرف بزن.', 'Escribe y envía una frase o cambia a videollamada y habla.', 'Satz schreiben und senden oder in den Videoanruf wechseln und sprechen.', 'Écrivez et envoyez, ou passez en appel vidéo et parlez.', 'اكتب جملة وأرسلها، أو انتقل إلى مكالمة الفيديو وتحدّث.'],
  items: [
    (Icons.chat_bubble_rounded, ['Chat', 'چت', 'Chat', 'Chat', 'Chat', 'دردشة']),
    (Icons.videocam_rounded, ['Video call', 'تماس تصویری', 'Videollamada', 'Videoanruf', 'Appel vidéo', 'مكالمة فيديو']),
  ],
  tip: ['The free version has a usage limit.', 'نسخه‌ی رایگان سقف استفاده دارد.', 'La versión gratuita tiene un límite.', 'Die Gratisversion ist begrenzt.', 'La version gratuite est limitée.', 'للنسخة المجانية حد استخدام.'],
);

const _Step _spHelp = _Step(
  _Visual.rows,
  Icons.lightbulb_rounded,
  ['Corrections and hints', 'اصلاح اشتباه و راهنمایی', 'Correcciones y pistas', 'Korrekturen und Tipps', 'Corrections et indices', 'التصحيح والتلميحات'],
  ['Your mistakes are corrected and explained as you go. Stuck? Tap “Hint: what do I say?” and pick a suggested sentence.', 'اشتباه‌هایت همان لحظه اصلاح و توضیح داده می‌شوند. گیر کردی؟ «راهنما: چی بگم؟» را بزن و یکی از جمله‌های پیشنهادی را انتخاب کن.', 'Tus errores se corrigen y explican al momento. ¿Atascado? Toca la pista y elige una frase.', 'Fehler werden sofort korrigiert und erklärt. Hängst du? Tipp antippen und Satz wählen.', 'Vos erreurs sont corrigées et expliquées. Bloqué ? Touchez l’indice et choisissez une phrase.', 'تُصحَّح أخطاؤك وتُشرح فوراً. تعثّرت؟ المس التلميح واختر جملة.'],
  items: [
    (Icons.edit_rounded, ['Corrections', 'تصحیحات', 'Correcciones', 'Korrekturen', 'Corrections', 'التصحيحات']),
    (Icons.lightbulb_outline_rounded, ['Hint: what do I say?', 'راهنما: چی بگم؟', 'Pista: ¿qué digo?', 'Tipp: Was sage ich?', 'Indice : que dire ?', 'تلميح: ماذا أقول؟']),
    (Icons.volume_up_rounded, ['Auto-read', 'خوانش خودکار', 'Lectura automática', 'Vorlesen', 'Lecture auto', 'قراءة تلقائية']),
  ],
);

const _Step _spKeep = _Step(
  _Visual.rows,
  Icons.history_rounded,
  ['Keep and continue', 'ذخیره کن و ادامه بده', 'Guarda y continúa', 'Speichern und fortsetzen', 'Gardez et continuez', 'احفظ وتابع'],
  ['Save a chat to History to continue it later, or save a correction to Grammar.', 'گفتگو را در تاریخچه ذخیره کن تا بعداً ادامه‌اش بدهی، یا تصحیح‌ها را به گرامر ببر.', 'Guarda el chat en el historial para seguir luego o lleva una corrección a Gramática.', 'Chat im Verlauf speichern und später fortsetzen oder Korrekturen in die Grammatik übernehmen.', 'Enregistrez la discussion dans l’historique ou une correction dans la grammaire.', 'احفظ المحادثة في السجل لمتابعتها لاحقاً أو احفظ التصحيح في القواعد.'],
  items: [
    (Icons.history_rounded, ['Save to history', 'ذخیره در تاریخچه', 'Guardar en historial', 'Im Verlauf speichern', 'Enregistrer dans l’historique', 'حفظ في السجل']),
    (Icons.extension_rounded, ['Save to grammar', 'ذخیره در گرامر', 'Guardar en gramática', 'In Grammatik speichern', 'Enregistrer en grammaire', 'حفظ في القواعد']),
  ],
);

const _Step _lsTopic = _Step(
  _Visual.grid,
  Icons.forum_rounded,
  ['Pick a situation', 'یک موقعیت انتخاب کن', 'Elige una situación', 'Situation wählen', 'Choisissez une situation', 'اختر موقفاً'],
  ['Filter by level or school stage, or search. Then open a topic card to see ready-made everyday conversations.', 'با سطح یا مقطع تحصیلی فیلتر کن یا جست‌وجو کن، بعد کارت یک موضوع را باز کن تا مکالمه‌های آماده‌ی روزمره را ببینی.', 'Filtra por nivel o etapa, o busca. Abre un tema para ver diálogos cotidianos.', 'Nach Niveau oder Stufe filtern oder suchen, dann ein Thema mit Alltagsdialogen öffnen.', 'Filtrez par niveau ou cycle, ou cherchez, puis ouvrez un thème de dialogues du quotidien.', 'صفِّ حسب المستوى أو المرحلة أو ابحث، ثم افتح موضوعاً لترى حوارات يومية جاهزة.'],
  items: [
    (Icons.bar_chart_rounded, ['Level', 'سطح', 'Nivel', 'Niveau', 'Niveau', 'المستوى']),
    (Icons.school_rounded, ['School stage', 'مقطع تحصیلی', 'Etapa escolar', 'Schulstufe', 'Cycle', 'المرحلة']),
    (Icons.search_rounded, ['Search', 'جست‌وجو', 'Buscar', 'Suchen', 'Chercher', 'بحث']),
    (Icons.grid_view_rounded, ['Topics', 'موضوع‌ها', 'Temas', 'Themen', 'Thèmes', 'المواضيع']),
  ],
  tip: ['A 🔒 lock marks Pro content.', 'علامت 🔒 یعنی محتوای نسخه‌ی Pro.', 'El 🔒 indica contenido Pro.', 'Das 🔒 markiert Pro-Inhalte.', 'Le 🔒 indique du contenu Pro.', 'علامة 🔒 تعني محتوى Pro.'],
);

const _Step _lsRead = _Step(
  _Visual.rows,
  Icons.chat_rounded,
  ['Read and listen', 'بخوان و گوش بده', 'Lee y escucha', 'Lesen und hören', 'Lisez et écoutez', 'اقرأ واستمع'],
  ['Each conversation shows what you hear and what you say, with translations. Tap a word for its card, or 🔊 to hear a line.', 'هر مکالمه جمله‌های «می‌شنوی» و «می‌گی» را با ترجمه نشان می‌دهد. برای کارت ترجمه روی لغت و برای شنیدن روی 🔊 بزن.', 'Cada diálogo muestra lo que oyes y lo que dices, con traducción. Toca una palabra o 🔊.', 'Jeder Dialog zeigt, was du hörst und sagst, mit Übersetzung. Wort antippen oder 🔊.', 'Chaque dialogue montre ce que vous entendez et dites, avec traduction. Touchez un mot ou 🔊.', 'يعرض كل حوار ما تسمعه وما تقوله مع الترجمة. المس كلمة أو 🔊.'],
  items: [
    (Icons.hearing_rounded, ['You hear', 'می‌شنوی', 'Oyes', 'Du hörst', 'Vous entendez', 'تسمع']),
    (Icons.record_voice_over_rounded, ['You say', 'می‌گی', 'Dices', 'Du sagst', 'Vous dites', 'تقول']),
    (Icons.volume_up_rounded, ['Listen', 'شنیدن', 'Escuchar', 'Anhören', 'Écouter', 'استماع']),
  ],
);

const _Step _lsPractice = _Step(
  _Visual.grid,
  Icons.videocam_rounded,
  ['Practise it out loud', 'بلند تمرینش کن', 'Practícalo en voz alta', 'Laut üben', 'Entraînez-vous à voix haute', 'تدرّب بصوت عالٍ'],
  ['Open a conversation and tap “Practice this conversation” to act it out in a video call. You can swap roles or just listen.', 'مکالمه را باز کن و «تمرین این مکالمه» را بزن تا در تماس تصویری اجرایش کنی. می‌توانی نقش‌ها را جابه‌جا کنی یا فقط گوش بدهی.', 'Abre un diálogo y toca practicar para representarlo en videollamada. Puedes cambiar de rol o solo escuchar.', 'Dialog öffnen und üben: im Videoanruf nachspielen, Rollen tauschen oder nur zuhören.', 'Ouvrez un dialogue et lancez l’entraînement en appel vidéo. Inversez les rôles ou écoutez seulement.', 'افتح حواراً وابدأ التمرين في مكالمة فيديو. يمكنك تبديل الأدوار أو الاستماع فقط.'],
  items: [
    (Icons.videocam_rounded, ['Video call', 'تماس تصویری', 'Videollamada', 'Videoanruf', 'Appel vidéo', 'مكالمة فيديو']),
    (Icons.swap_horiz_rounded, ['Swap roles', 'جابجایی نقش‌ها', 'Cambiar roles', 'Rollen tauschen', 'Inverser les rôles', 'تبديل الأدوار']),
    (Icons.headphones_rounded, ['Listen only', 'فقط گوش بده', 'Solo escuchar', 'Nur zuhören', 'Écouter seulement', 'استماع فقط']),
  ],
);

const _Step _lsProgress = _Step(
  _Visual.rows,
  Icons.check_circle_rounded,
  ['See your progress', 'پیشرفتت را ببین', 'Mira tu progreso', 'Fortschritt sehen', 'Suivez vos progrès', 'تابع تقدّمك'],
  ['Tick ○ on what you have finished. Topic cards show how far you have come.', 'کنار هر چیزی که تمام کرده‌ای ○ را بزن. کارت موضوع‌ها نشان می‌دهد چقدر جلو رفته‌ای.', 'Marca ○ lo terminado. Las tarjetas muestran tu avance.', 'Fertiges mit ○ abhaken. Die Karten zeigen deinen Stand.', 'Cochez ○ ce qui est terminé. Les cartes montrent votre avancée.', 'علّم ○ على ما أنهيته، وتُظهر بطاقات المواضيع مدى تقدّمك.'],
  items: [
    (Icons.check_circle_rounded, ['Finished', 'تمام‌شده', 'Terminado', 'Fertig', 'Terminé', 'منتهٍ']),
    (Icons.trending_up_rounded, ['Topic progress', 'پیشرفت موضوع', 'Progreso del tema', 'Themenfortschritt', 'Progression', 'تقدّم الموضوع']),
  ],
);

const _Step _rvAdd = _Step(
  _Visual.rows,
  Icons.style_rounded,
  ['Fill your Leitner box', 'جعبه‌ی لایتنر را پر کن', 'Llena tu caja Leitner', 'Leitner-Box füllen', 'Remplissez votre boîte', 'املأ صندوق لايتنر'],
  ['Tap any word in a text and choose “Add to Leitner”. It will come back here when it is time.', 'روی هر لغت در متن بزن و «افزودن به لایتنر» را انتخاب کن. سر موعد همین‌جا برمی‌گردد.', 'Toca una palabra y elige «Añadir a Leitner». Volverá a su debido tiempo.', 'Wort antippen und „Zu Leitner“ wählen. Es kommt zur richtigen Zeit zurück.', 'Touchez un mot puis « Ajouter à Leitner ». Il reviendra au bon moment.', 'المس أي كلمة واختر إضافة إلى لايتنر لتعود في موعدها.'],
  items: [
    (Icons.touch_app_rounded, ['Tap a word', 'روی لغت بزن', 'Toca una palabra', 'Wort antippen', 'Touchez un mot', 'المس كلمة']),
    (Icons.style_outlined, ['Add to Leitner', 'افزودن به لایتنر', 'Añadir a Leitner', 'Zu Leitner', 'Ajouter à Leitner', 'إضافة إلى لايتنر']),
  ],
  tip: ['Adding words to the box is a Pro feature.', 'افزودن لغت به جعبه مخصوص نسخه‌ی Pro است.', 'Añadir a la caja es función Pro.', 'Das Hinzufügen ist eine Pro-Funktion.', 'L’ajout est réservé à Pro.', 'الإضافة إلى الصندوق ميزة Pro.'],
);

const _Step _rvToday = _Step(
  _Visual.grid,
  Icons.play_arrow_rounded,
  ['Today’s review', 'مرور امروز', 'Repaso de hoy', 'Heutige Wiederholung', 'Révision du jour', 'مراجعة اليوم'],
  ['Start the review, recall the meaning, show the answer, then rate it: Hard, Good or Easy.', '«شروع مرور» را بزن، معنی را به یاد بیاور، «نمایش جواب» را بزن و بعد بگو سخت بود، خوب بود یا آسان.', 'Empieza, recuerda el significado, muestra la respuesta y califica: difícil, bien o fácil.', 'Starten, Bedeutung erinnern, Antwort zeigen und bewerten: schwer, gut oder leicht.', 'Commencez, rappelez-vous le sens, affichez la réponse et notez : difficile, bien ou facile.', 'ابدأ المراجعة وتذكّر المعنى ثم أظهر الإجابة وقيّمها: صعب أو جيد أو سهل.'],
  items: [
    (Icons.visibility_rounded, ['Show answer', 'نمایش جواب', 'Ver respuesta', 'Antwort zeigen', 'Voir la réponse', 'إظهار الإجابة']),
    (Icons.sentiment_very_dissatisfied_rounded, ['Hard', 'سخت', 'Difícil', 'Schwer', 'Difficile', 'صعب']),
    (Icons.sentiment_satisfied_rounded, ['Good', 'خوب', 'Bien', 'Gut', 'Bien', 'جيد']),
    (Icons.sentiment_very_satisfied_rounded, ['Easy', 'آسان', 'Fácil', 'Leicht', 'Facile', 'سهل']),
  ],
);

const _Step _rvTrack = _Step(
  _Visual.rows,
  Icons.local_fire_department_rounded,
  ['Keep the streak going', 'زنجیره را حفظ کن', 'Mantén la racha', 'Serie halten', 'Gardez votre série', 'حافظ على السلسلة'],
  ['Watch your weekly chart, Leitner boxes and daily streak. Use filters to review hard or new words only.', 'نمودار هفتگی، جعبه‌های لایتنر و زنجیره‌ی روزانه را دنبال کن. با فیلترها فقط سخت‌ها یا جدیدها را مرور کن.', 'Consulta el gráfico semanal, las cajas y tu racha. Filtra palabras difíciles o nuevas.', 'Wochendiagramm, Boxen und Serie im Blick. Nach schweren oder neuen Wörtern filtern.', 'Suivez le graphique, les boîtes et votre série. Filtrez les mots difficiles ou nouveaux.', 'تابع المخطط الأسبوعي والصناديق وسلسلتك اليومية، وصفِّ الكلمات الصعبة أو الجديدة.'],
  items: [
    (Icons.bar_chart_rounded, ['Weekly progress', 'پیشرفت هفتگی', 'Progreso semanal', 'Wochenfortschritt', 'Progrès hebdo', 'التقدّم الأسبوعي']),
    (Icons.inventory_2_rounded, ['Leitner boxes', 'جعبه‌های لایتنر', 'Cajas Leitner', 'Leitner-Boxen', 'Boîtes de Leitner', 'صناديق لايتنر']),
    (Icons.filter_alt_rounded, ['Filter', 'فیلتر', 'Filtro', 'Filter', 'Filtre', 'تصفية']),
  ],
);

const _Step _fvAdd = _Step(
  _Visual.rows,
  Icons.star_rounded,
  ['Tap the star', 'ستاره را بزن', 'Toca la estrella', 'Stern antippen', 'Touchez l’étoile', 'المس النجمة'],
  ['Press ⭐ on any word, expression or example. It appears here at once.', 'روی ⭐ کنار هر لغت، عبارت یا مثال بزن تا همین‌جا اضافه شود.', 'Pulsa ⭐ en cualquier palabra, expresión o ejemplo y aparecerá aquí.', 'Bei jedem Wort, Ausdruck oder Beispiel ⭐ antippen, schon steht es hier.', 'Touchez ⭐ sur un mot, une expression ou un exemple : il apparaît ici.', 'المس ⭐ بجانب أي كلمة أو عبارة أو مثال لتظهر هنا.'],
  items: [
    (Icons.star_rounded, ['Words', 'لغت‌ها', 'Palabras', 'Wörter', 'Mots', 'الكلمات']),
    (Icons.format_quote_rounded, ['Expressions', 'عبارت‌ها', 'Expresiones', 'Ausdrücke', 'Expressions', 'العبارات']),
    (Icons.auto_awesome_rounded, ['Examples', 'مثال‌ها', 'Ejemplos', 'Beispiele', 'Exemples', 'الأمثلة']),
  ],
);

const _Step _fvUse = _Step(
  _Visual.rows,
  Icons.headphones_rounded,
  ['Your personal list', 'فهرست شخصی تو', 'Tu lista personal', 'Deine persönliche Liste', 'Votre liste personnelle', 'قائمتك الخاصة'],
  ['Listen to your favourites with the player, and tap ⭐ again to remove one.', 'علاقه‌مندی‌هایت را با پلیر گوش بده و برای حذف، دوباره روی ⭐ بزن.', 'Escucha tus favoritos con el reproductor y toca ⭐ otra vez para quitarlos.', 'Favoriten mit dem Player anhören; erneut ⭐ antippen zum Entfernen.', 'Écoutez vos favoris avec le lecteur ; touchez ⭐ à nouveau pour retirer.', 'استمع إلى مفضلتك بالمشغّل والمس ⭐ مجدداً للإزالة.'],
  items: [
    (Icons.play_arrow_rounded, ['Play', 'پخش', 'Reproducir', 'Abspielen', 'Lire', 'تشغيل']),
    (Icons.star_border_rounded, ['Remove', 'حذف', 'Quitar', 'Entfernen', 'Retirer', 'إزالة']),
  ],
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
  '/story': _Guide('story', Icons.auto_stories_rounded,
      ['Story builder', 'داستان‌ساز', 'Creador de historias', 'Geschichten-Generator', 'Créateur d’histoires', 'صانع القصص'],
      [_stModes, _stSettings, _stCreate, _stImport]),
  '/grammar': _Guide('grammar', Icons.text_format_rounded,
      ['Grammar', 'گرامر', 'Gramática', 'Grammatik', 'Grammaire', 'القواعد'],
      [_grAdd, _grBrowse, _grAsk]),
  '/speaking': _Guide('speaking', Icons.mic_rounded,
      ['Talk', 'مکالمه', 'Práctica oral', 'Sprechübung', 'Oral', 'التحدّث'],
      [_spSetup, _spTalk, _spHelp, _spKeep]),
  '/conversations': _Guide('conversations', Icons.chat_bubble_rounded,
      ['Lessons', 'دروس', 'Lecciones', 'Lektionen', 'Leçons', 'دروس'],
      [_lsTopic, _lsRead, _lsPractice, _lsProgress]),
  '/review': _Guide('review', Icons.task_alt_rounded,
      ['Review', 'مرور', 'Repaso', 'Wiederholen', 'Révision', 'المراجعة'],
      [_rvAdd, _rvToday, _rvTrack]),
  '/favorites': _Guide('favorites', Icons.favorite_rounded,
      ['Favorites', 'علاقه‌مندی‌ها', 'Favoritos', 'Favoriten', 'Favoris', 'المفضّلة'],
      [_fvAdd, _fvUse]),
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
            child: ExcludeSemantics(child: _Mock(step.visual, step.items)),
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
  final List<(IconData, _T)> items;
  const _Mock(this.visual, this.items);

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
      case _Visual.grid:
        return LayoutBuilder(
          builder: (_, cons) => Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              for (final it in items)
                SizedBox(
                  width: (cons.maxWidth - 10) / 2,
                  child: box(Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(it.$1, color: c.teal, size: 28),
                    const SizedBox(height: 6),
                    Text(_pick(context, it.$2),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: c.ink,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700)),
                  ])),
                ),
            ],
          ),
        );

      case _Visual.rows:
        return Column(mainAxisSize: MainAxisSize.min, children: [
          for (final it in items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: box(Row(children: [
                Icon(it.$1, size: 19, color: c.gold),
                const SizedBox(width: 10),
                Expanded(child: label(_pick(context, it.$2))),
              ])),
            ),
        ]);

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
