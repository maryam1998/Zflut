// 🗂 کارت‌های موضوعیِ گرامر — رایگان، آفلاین و بدونِ AI (فقط قاعده و کلمه‌ی کلیدی).
//
// ترتیب: موضوعِ دستیِ کاربر ← خودِ لغتِ انتخاب‌شده ← متنِ پرسش‌ها ← ساختارِ جمله.
import '../../core/models/grammar_note.dart';
import '../story/story_topic.dart' show StoryCardInfo;

const Map<String, StoryCardInfo> kGrammarCards = {
  'have': StoryCardInfo('🤲', 'have / has / had', 'have / has / had', 0xFF1B8578),
  'be': StoryCardInfo('🟰', 'فعلِ بودن (to be)', 'Verb “to be”', 0xFF3A7CA5),
  'do': StoryCardInfo('🛠️', 'do / does / did', 'do / does / did', 0xFF8B5E3C),
  'future': StoryCardInfo('🔮', 'آینده', 'Future', 0xFF7A5FA8),
  'modal': StoryCardInfo('🚦', 'افعالِ کمکیِ وجهی', 'Modal verbs', 0xFFD9752E),
  'conditional': StoryCardInfo('🔀', 'جمله‌ی شرطی', 'Conditionals', 0xFFB85A72),
  'usedto': StoryCardInfo('🔁', 'عادتِ گذشته (used to)', 'used to', 0xFFC99A2E),
  'passive': StoryCardInfo('🔄', 'مجهول', 'Passive voice', 0xFF4B6584),
  'perfect': StoryCardInfo('✅', 'زمان‌های کامل', 'Perfect tenses', 0xFF2E9E7B),
  'past': StoryCardInfo('⏪', 'گذشته', 'Past tenses', 0xFF6B5B95),
  'continuous': StoryCardInfo('⏳', 'استمراری', 'Continuous', 0xFF3A7CA5),
  'subjunctive': StoryCardInfo('💭', 'وجهِ التزامی', 'Subjunctive', 0xFF7A5FA8),
  'serestar': StoryCardInfo('⚖️', 'ser / estar', 'ser / estar', 0xFFC62828),
  'porpara': StoryCardInfo('🎯', 'por / para', 'por / para', 0xFFAD3A86),
  'case': StoryCardInfo('🧱', 'حالت‌های دستوری', 'Grammatical cases', 0xFF5B4FA8),
  'article': StoryCardInfo('🔤', 'حرفِ تعریف', 'Articles', 0xFFC99A2E),
  'preposition': StoryCardInfo('📍', 'حرفِ اضافه', 'Prepositions', 0xFF2E9E7B),
  'pronoun': StoryCardInfo('👤', 'ضمیرها', 'Pronouns', 0xFFD9752E),
  'comparison': StoryCardInfo('📊', 'مقایسه', 'Comparisons', 0xFF1B8578),
  'question': StoryCardInfo('❓', 'سؤالی و منفی', 'Questions & negation', 0xFF3A7CA5),
  'correction': StoryCardInfo('🗣️', 'تصحیحِ مکالمه', 'Conversation fixes', 0xFFB23B3B),
  'vocab': StoryCardInfo('📚', 'لغت و عبارت', 'Words & phrases', 0xFF374151),
  'other': StoryCardInfo('🗂️', 'سایرِ جمله‌ها', 'Other sentences', 0xFF6B7280),
};

StoryCardInfo grammarCardInfo(String key) {
  if (key.startsWith('c:')) {
    final name = key.substring(2);
    return StoryCardInfo('🏷️', name, name, 0xFF1B8578);
  }
  return kGrammarCards[key] ?? kGrammarCards['other']!;
}

int grammarCardOrder(String key) {
  if (key.startsWith('c:')) return 0;
  return 10 + kGrammarCards.keys.toList().indexOf(key);
}

/// لغتِ کلیدی → موضوع، برای هر زبان
const Map<String, Map<String, String>> _kWords = {
  'en': {
    'have': 'have have has had having',
    'be': 'be am is are was were been being',
    'do': 'do does did done doing',
    'future': 'will shall gonna',
    'modal': 'can could should would must may might ought',
    'conditional': 'if unless',
    'article': 'a an the',
    'preposition': 'in on at for from to with by about of into onto over under between through since during',
    'pronoun': 'i you he she it we they me him her us them my your his its our their mine yours hers ours theirs myself yourself himself herself themselves who whom whose which',
    'comparison': 'than more most less least better best worse worst',
    'question': 'what where when why how not never',
  },
  'es': {
    'serestar': 'ser estar soy eres es somos sois son estoy estás está estamos estáis están era eran estaba estaban fue',
    'have': 'haber tener he has ha hemos han había tengo tienes tiene tenemos tienen tenía',
    'porpara': 'por para',
    'article': 'el la los las un una unos unas',
    'preposition': 'a de en con sin sobre entre desde hasta hacia',
    'pronoun': 'yo tú él ella nosotros ellos me te se nos lo le les',
    'conditional': 'si',
    'comparison': 'más menos mejor peor',
    'question': 'qué dónde cuándo cómo no nunca',
  },
  'de': {
    'be': 'sein bin bist ist sind seid war waren gewesen',
    'have': 'haben habe hast hat habt hatte hatten gehabt',
    'future': 'werde wirst wird werden',
    'modal': 'können kann müssen muss sollen soll dürfen darf wollen will mögen möchte könnte sollte',
    'article': 'der die das den dem des ein eine einen einem einer',
    'preposition': 'in an auf mit nach bei von zu aus für ohne gegen um über unter vor zwischen',
    'pronoun': 'ich du er sie es wir ihr mich dich mir dir ihm ihn uns euch sich',
    'conditional': 'wenn falls',
    'question': 'was wo wann warum wie nicht kein',
  },
  'fr': {
    'be': 'être suis es est sommes êtes sont était étaient',
    'have': 'avoir ai as a avons avez ont avait avaient',
    'article': 'le la les un une des du',
    'preposition': 'à de en dans avec pour sans sur sous chez vers',
    'pronoun': 'je tu il elle nous vous ils elles me te se lui leur',
    'conditional': 'si',
    'question': 'que où quand pourquoi comment ne pas jamais',
  },
  'it': {
    'be': 'essere sono sei è siamo siete era erano',
    'have': 'avere ho hai ha abbiamo avete hanno aveva',
    'article': 'il lo la i gli le un uno una',
    'preposition': 'di a da in con su per tra fra',
  },
  'tr': {
    'preposition': 'için ile gibi kadar göre',
    'question': 'ne nerede neden nasıl değil',
  },
};

/// کلمه‌ها/نام‌های دستوری در خودِ پرسش (فارسی، انگلیسی و…) — دقیق‌تر اول
const List<(String, String)> _kTerms = [
  ('usedto', r'used to'),
  ('conditional', r'شرط|conditional|if clause'),
  ('passive', r'مجهول|passive|pasiv'),
  ('subjunctive', r'التزامی|subjunctive|subjuntivo|subjonctif|konjunktiv'),
  ('perfect', r'ماضی نقلی|حال کامل|گذشته کامل|present perfect|past perfect|perfekt'),
  ('continuous', r'استمراری|continuous|progressive'),
  ('serestar', r'ser (y|و|vs\.?|and|/) ?estar'),
  ('porpara', r'por (y|و|vs\.?|and|/) ?para'),
  ('case', r'akkusativ|dativ|genitiv|nominativ|accusative|dative|genitive|مفعولی|اضافی|падеж'),
  ('modal', r'modal|وجهی'),
  ('article', r'حرف تعریف|article|artículo|artikel'),
  ('preposition', r'حرف اضافه|preposition|preposición|präposition'),
  ('pronoun', r'ضمیر|ضمایر|pronoun|pronombre|pronomen'),
  ('comparison', r'صفت برتر|صفت عالی|مقایسه|comparative|superlative'),
  ('future', r'زمان آینده|future tense'),
  ('past', r'زمان گذشته|گذشته ساده|past simple|simple past|pretérito|imperfecto|präteritum'),
];

/// ساختارِ جمله‌ی انگلیسی — ترتیب مهم است
const List<(String, String)> _kEnPatterns = [
  ('usedto', r'\bused to\b'),
  ('conditional', r'\bif\b|\bunless\b'),
  ('passive', r'\b(am|is|are|was|were|be|been|being) \w+(ed|en)\b'),
  ('perfect', r'\b(have|has|had) (\w+(ed|en)|been|done|gone|made|seen)\b'),
  ('continuous', r'\b(am|is|are|was|were) \w+ing\b'),
  ('future', r'\bwill\b|\bgoing to\b|\bgonna\b'),
  ('modal', r'\b(can|could|should|would|must|may|might)\b'),
  ('comparison', r'\b(more|less) \w+ than\b|\b\w+er than\b'),
  ('have', r'\b(have|has|had)\b'),
  ('past', r'\b(did|went|was|were|saw|took|came|got)\b|\b\w{3,}ed\b'),
  ('be', r'\b(am|is|are)\b'),
];

String _norm(String s) => s
    .toLowerCase()
    .replaceAll('’', "'")
    .replaceAll('‌', ' ') // نیم‌فاصله
    .replaceAll("n't", ' not')
    .replaceAll("'ve", ' have')
    .replaceAll("'ll", ' will')
    .replaceAll("'re", ' are')
    .replaceAll("'m", ' am');

List<String> _tokens(String s) => _norm(s)
    .split(RegExp(r'[^\p{L}\p{M}]+', unicode: true))
    .where((w) => w.isNotEmpty)
    .toList();

String? _byWord(String lang, String word) {
  for (final e in (_kWords[lang] ?? const <String, String>{}).entries) {
    if (e.value.split(' ').contains(word)) return e.key;
  }
  return null;
}

String? _byPattern(List<(String, String)> list, String text) {
  for (final p in list) {
    if (RegExp(p.$2, caseSensitive: false).hasMatch(text)) return p.$1;
  }
  return null;
}

// ⚡ تشخیصِ موضوع با چند عبارتِ منظم است → برای هر یادداشت فقط یک‌بار حساب می‌شود.
final Expando<String> _keyCache = Expando<String>();

String grammarCardKey(GrammarNote n) => _keyCache[n] ??= _computeCardKey(n);

String _computeCardKey(GrammarNote n) {
  if (n.topic.isNotEmpty) return n.topic;
  // متنِ واردشده لغت ندارد؛ موضوع از روی عنوان تشخیص داده می‌شود
  final word = (n.word.trim().isEmpty && n.fromUser ? n.title : n.word).trim();
  if (word.isEmpty) return 'correction';
  final lang = n.langCode.split(RegExp('[-_]')).first;
  final norm = _norm(word);
  if (norm.contains('used to')) return 'usedto';
  final tokens = _tokens(word);
  if (tokens.length == 1) {
    final k = _byWord(lang, tokens.first);
    if (k != null) return k;
  }
  final asked = _byPattern(
      _kTerms, _norm(n.thread.map((t) => t.question).join(' ')));
  if (asked != null) return asked;
  // یک لغتِ تنها (house) موضوعِ دستوری ندارد
  if (tokens.length == 1) return 'vocab';
  if (lang == 'en') {
    final k = _byPattern(_kEnPatterns, norm);
    if (k != null) return k;
  } else {
    for (final t in tokens) {
      final k = _byWord(lang, t);
      if (k != null && !const {'article', 'pronoun', 'preposition'}.contains(k)) {
        return k;
      }
    }
  }
  return tokens.length <= 3 ? 'vocab' : 'other';
}
