// 🔊 قاعده‌های تلفظ: یک حرف/ترکیبِ حرف در چه جاهایی چه صدایی می‌دهد (مثلاً c انگلیسی: «س» یا «ک»).
// متنِ قاعده‌ها و معنی‌ها فقط انگلیسی ذخیره شده و سیستمِ ترجمه‌ی اپ آن‌ها را به زبانِ کاربر می‌آورد.
// هر نمونه: «کلمه|IPA|معنی»؛ نمونه‌ها با « ; » از هم جدا می‌شوند. صدای هر کلمه با TTS پخش می‌شود.

/// یک کلمه‌ی نمونه.
class PEx {
  final String w;
  final String ipa;
  final String gloss;
  const PEx(this.w, this.ipa, this.gloss);
}

/// یک قاعده (یا استثنا).
class PRule {
  /// حرف/حرف‌هایی که قاعده درباره‌شان است (روی نشان نمایش داده می‌شود)
  final String letters;

  /// توضیحِ قاعده (انگلیسی؛ ترجمه می‌شود)
  final String en;
  final List<PEx> ex;

  /// توضیحِ فارسیِ دست‌نویس (اختیاری). اگر باشد و زبانِ اپ فارسی باشد، به‌جای ترجمه‌ی خودکار نشان داده می‌شود.
  final String? fa;
  const PRule(this.letters, this.en, this.ex, {this.fa});
}

class PLang {
  final String lang;
  final List<PRule> rules;
  const PLang(this.lang, this.rules);
}

PRule _r(String letters, String en, String exs, {String? fa}) {
  final out = <PEx>[];
  for (final item in exs.split(' ; ')) {
    final p = item.split('|');
    if (p.length < 2) continue;
    out.add(PEx(p[0].trim(), p[1].trim(), p.length > 2 ? p[2].trim() : ''));
  }
  return PRule(letters, en, out, fa: fa);
}

final List<PLang> kPronLangs = [
  // ───────────────────────── انگلیسی ─────────────────────────
  PLang('en', [
    _r('c', 'C says /s/ (like S) before e, i, y.',
        'city|/ˈsɪti/|city ; cent|/sɛnt/|cent ; cycle|/ˈsaɪkəl/|cycle ; face|/feɪs/|face'),
    _r('c', 'C says /k/ before a, o, u or a consonant.',
        'cat|/kæt/|cat ; cold|/koʊld/|cold ; cup|/kʌp/|cup ; clap|/klæp/|clap'),
    _r('g', 'G often says /dʒ/ (like J) before e, i, y — but not always (get, give, girl).',
        'gem|/dʒɛm/|gem ; giant|/ˈdʒaɪənt/|giant ; gym|/dʒɪm/|gym ; get|/gɛt/|get'),
    _r('g', 'G says /g/ before a, o, u or a consonant.',
        'go|/goʊ/|go ; game|/geɪm/|game ; gum|/gʌm/|gum ; green|/griːn/|green'),
    _r('s', 'S says /s/ at the start of a word, and /z/ between vowels or after a voiced sound.',
        'sun|/sʌn/|sun ; rose|/roʊz/|rose ; easy|/ˈiːzi/|easy ; dogs|/dɒgz/|dogs'),
    _r('s', 'S can also say /ʃ/ (sh) or /ʒ/ before -ure / -ion.',
        'sugar|/ˈʃʊgər/|sugar ; sure|/ʃʊr/|sure ; vision|/ˈvɪʒən/|vision ; measure|/ˈmɛʒər/|measure'),
    _r('a_e  i_e  o_e  u_e', 'Silent E at the end makes the vowel say its name (long vowel).',
        'cape|/kæp/ → /keɪp/|cap → cape ; kite|/kɪt/ → /kaɪt/|kit → kite ; hope|/hɒp/ → /hoʊp/|hop → hope ; cute|/kʌt/ → /kjuːt/|cut → cute'),
    _r('ch  sh  th  ph', 'Two letters, one sound.',
        'chair|/tʃɛr/|chair ; ship|/ʃɪp/|ship ; think|/θɪŋk/|think (voiceless) ; this|/ðɪs/|this (voiced) ; phone|/foʊn/|phone'),
    _r('ch', 'CH in words from French or Greek says /ʃ/ or /k/.',
        'chef|/ʃɛf/|chef ; school|/skuːl/|school ; Christmas|/ˈkrɪsməs/|Christmas'),
    _r('kn  wr  mb  gh', 'Some letters are silent.',
        'knee|/niː/|knee ; write|/raɪt/|write ; lamb|/læm/|lamb ; night|/naɪt/|night'),
    _r('gh', 'GH says /f/ in a few words, and /g/ at the start.',
        'laugh|/læf/|laugh ; enough|/ɪˈnʌf/|enough ; ghost|/goʊst/|ghost'),
    _r('y', 'Y is a consonant /j/ at the start; a vowel in the middle or end.',
        'yes|/jɛs/|yes ; my|/maɪ/|my (one syllable: /aɪ/) ; happy|/ˈhæpi/|happy (longer word: /i/) ; gym|/dʒɪm/|gym'),
    _r('ee  ea', 'EE and EA usually say /iː/.',
        'see|/siː/|see ; tea|/tiː/|tea ; read|/riːd/|read ; bread|/brɛd/|bread (exception)'),
    _r('oo', 'OO is long /uː/ or short /ʊ/.',
        'moon|/muːn/|moon ; food|/fuːd/|food ; book|/bʊk/|book ; good|/gʊd/|good'),
    _r('ai  ay', 'AI and AY say /eɪ/.',
        'rain|/reɪn/|rain ; train|/treɪn/|train ; day|/deɪ/|day ; play|/pleɪ/|play'),
    _r('ou  ow', 'OU and OW can say /aʊ/ (ow!) or /oʊ/ (go).',
        'house|/haʊs/|house ; cow|/kaʊ/|cow ; snow|/snoʊ/|snow ; show|/ʃoʊ/|show'),
    _r('-ed', 'The ending -ed says /t/, /d/ or /ɪd/ depending on the sound before it.',
        'walked|/wɔːkt/|walked ; played|/pleɪd/|played ; wanted|/ˈwɒntɪd/|wanted ; needed|/ˈniːdɪd/|needed'),
    _r('ough', 'OUGH has many sounds. Learn these words one by one.',
        'through|/θruː/|through ; though|/ðoʊ/|though ; tough|/tʌf/|tough ; cough|/kɒf/|cough ; bought|/bɔːt/|bought'),
  ]),

  // ───────────────────────── اسپانیایی ─────────────────────────
  PLang('es', [
    _r('c', 'C says /s/ (in Spain: /θ/ like th) before e, i; /k/ before a, o, u.',
        'cena|/ˈsena/|dinner ; cielo|/ˈsjelo/|sky ; casa|/ˈkasa/|house ; cuna|/ˈkuna/|cradle'),
    _r('g', 'G says /x/ (a rough h) before e, i; /g/ before a, o, u.',
        'gente|/ˈxente/|people ; gimnasio|/ximˈnasjo/|gym ; gato|/ˈgato/|cat ; gusto|/ˈgusto/|taste'),
    _r('gu  gü', 'GU before e, i says /g/ (the U is silent). Ü says the U: /gw/.',
        'guerra|/ˈgera/|war ; guitarra|/giˈtara/|guitar ; pingüino|/pinˈgwino/|penguin'),
    _r('h', 'H is always silent.',
        'hola|/ˈola/|hello ; hotel|/oˈtel/|hotel ; hermano|/erˈmano/|brother'),
    _r('j', 'J always says /x/ (a rough h).',
        'jugo|/ˈxugo/|juice ; hijo|/ˈixo/|son ; ojo|/ˈoxo/|eye'),
    _r('ll  y', 'LL and Y say a /j/-like sound (varies by country).',
        'llave|/ˈʝaβe/|key ; calle|/ˈkaʝe/|street ; yo|/ʝo/|I'),
    _r('qu', 'QU says /k/ — the U is silent.',
        'queso|/ˈkeso/|cheese ; quién|/kjen/|who ; parque|/ˈparke/|park'),
    _r('ñ', 'Ñ says /ɲ/ like \'ny\' in canyon.',
        'niño|/ˈniɲo/|boy ; año|/ˈaɲo/|year ; mañana|/maˈɲana/|tomorrow'),
    _r('r  rr', 'One R is a quick tap; RR (and R at the start) is a trill. It can change the word!',
        'pero|/ˈpeɾo/|but ; perro|/ˈpero/|dog ; rojo|/ˈroxo/|red'),
    _r('b  v', 'B and V sound the same: /b/.',
        'vaca|/ˈbaka/|cow ; bota|/ˈbota/|boot ; vino|/ˈbino/|wine'),
    _r('z', 'Z says /s/ (in Spain: /θ/).',
        'zapato|/saˈpato/|shoe ; cruz|/krus/|cross ; azul|/aˈsul/|blue'),
    _r('stress', 'No accent mark: words ending in a vowel, n or s are stressed on the second-to-last syllable; others on the last. An accent mark overrides this.',
        'casa|/ˈkasa/|house ; hablan|/ˈablan/|they speak ; ciudad|/sjuˈdað/|city ; café|/kaˈfe/|coffee ; canción|/kanˈsjon/|song'),
    _r('á é í ó ú', 'An accent mark shows which syllable is stressed; it does not change the vowel. It can also separate two words that look the same.',
        'teléfono|/teˈlefono/|phone ; canción|/kanˈsjon/|song ; sí|/si/|yes (si = if) ; él|/el/|he (el = the)'),
  ]),

  // ───────────────────────── آلمانی ─────────────────────────
  PLang('de', [
    _r('ch', 'After e, i, ä, ö, ü, l, n, r: soft /ç/ (like a hissing h).',
        'ich|/ɪç/|I ; Milch|/mɪlç/|milk ; Mädchen|/ˈmɛːtçən/|girl'),
    _r('ch', 'After a, o, u, au: rough /x/ (from the throat).',
        'Bach|/bax/|brook ; Buch|/buːx/|book ; auch|/aʊx/|also ; noch|/nɔx/|still'),
    _r('s', 'S before a vowel says /z/ (like English Z); at the end it says /s/.',
        'Sonne|/ˈzɔnə/|sun ; Rose|/ˈroːzə/|rose ; Haus|/haʊs/|house'),
    _r('ß  ss', 'ß and ss say /s/. ß comes after a long vowel; ss after a short one.',
        'Straße|/ˈʃtraːsə/|street ; Fuß|/fuːs/|foot ; Wasser|/ˈvasɐ/|water'),
    _r('sp  st', 'At the start of a word, SP and ST say /ʃp/ and /ʃt/ (like SH).',
        'Sport|/ʃpɔʁt/|sport ; Stein|/ʃtaɪn/|stone ; spielen|/ˈʃpiːlən/|to play'),
    _r('w  v', 'W says /v/. V usually says /f/.',
        'Wasser|/ˈvasɐ/|water ; Vater|/ˈfaːtɐ/|father ; viel|/fiːl/|much'),
    _r('z', 'Z always says /ts/.',
        'Zeit|/tsaɪt/|time ; Zug|/tsuːk/|train ; tanzen|/ˈtantsən/|to dance'),
    _r('sch  tsch', 'SCH says /ʃ/; TSCH says /tʃ/.',
        'Schule|/ˈʃuːlə/|school ; schön|/ʃøːn/|beautiful ; Deutsch|/dɔɪtʃ/|German'),
    _r('ei  ie', 'EI says /aɪ/ (like \'eye\'); IE says /iː/ (like \'ee\'). The second letter decides!',
        'nein|/naɪn/|no ; Wein|/vaɪn/|wine ; Liebe|/ˈliːbə/|love ; Bier|/biːɐ/|beer'),
    _r('eu  äu', 'EU and ÄU say /ɔʏ/ (like \'oy\').',
        'neu|/nɔɪ/|new ; Häuser|/ˈhɔɪzɐ/|houses ; Freund|/fʁɔɪnt/|friend'),
    _r('ä  ö  ü', 'Umlauts change the vowel: ä ≈ /ɛ/, ö ≈ /ø/ (round your lips for \'e\'), ü ≈ /y/ (round your lips for \'ee\').',
        'Käse|/ˈkɛːzə/|cheese ; schön|/ʃøːn/|beautiful ; grün|/gʁyːn/|green'),
    _r('b  d  g', 'At the end of a word, B, D, G sound like P, T, K.',
        'Hund|/hʊnt/|dog ; Tag|/taːk/|day ; ab|/ap/|off'),
    _r('vowels', 'A vowel before a double consonant is short; before one consonant it is often long.',
        'Mutter|/ˈmʊtɐ/|mother ; Hut|/huːt/|hat ; Stadt|/ʃtat/|city ; Staat|/ʃtaːt/|state'),
  ]),

  // ───────────────────────── فرانسوی ─────────────────────────
  PLang('fr', [
    _r('c  ç', 'C says /s/ before e, i, y, and /k/ before a, o, u. Ç always says /s/.',
        'ciel|/sjɛl/|sky ; café|/kafe/|coffee ; garçon|/gaʁsɔ̃/|boy ; français|/fʁɑ̃sɛ/|French'),
    _r('g', 'G says /ʒ/ before e, i, y, and /g/ before a, o, u.',
        'girafe|/ʒiʁaf/|giraffe ; gens|/ʒɑ̃/|people ; gâteau|/gɑto/|cake ; gomme|/gɔm/|eraser'),
    _r('gu  gn', 'GU before e, i says /g/. GN says /ɲ/ (like \'ny\').',
        'guitare|/gitaʁ/|guitar ; guerre|/gɛʁ/|war ; montagne|/mɔ̃taɲ/|mountain'),
    _r('s', 'S between vowels says /z/; SS says /s/. It changes the word!',
        'rose|/ʁoz/|rose ; maison|/mɛzɔ̃/|house ; poisson|/pwasɔ̃/|fish ; poison|/pwazɔ̃/|poison'),
    _r('final consonants', 'Most final consonants are silent.',
        'petit|/pəti/|small ; grand|/gʁɑ̃/|big ; trop|/tʁo/|too much ; nous|/nu/|we'),
    _r('c  r  f  l', 'Exception: final C, R, F, L are often pronounced (think \'CaReFuL\').',
        'sac|/sak/|bag ; bonjour|/bɔ̃ʒuʁ/|hello ; chef|/ʃɛf/|chief ; bol|/bɔl/|bowl'),
    _r('an  on  in  un', 'Nasal vowels: the vowel goes through the nose and the N is not pronounced.',
        'dans|/dɑ̃/|in ; bon|/bɔ̃/|good ; vin|/vɛ̃/|wine ; un|/œ̃/|one'),
    _r('ou  u', 'OU says /u/ (oo). U says /y/ (round your lips for \'ee\').',
        'rouge|/ʁuʒ/|red ; tout|/tu/|all ; tu|/ty/|you ; rue|/ʁy/|street'),
    _r('eu  oi', 'EU says /ø/ or /œ/. OI says /wa/.',
        'bleu|/blø/|blue ; peur|/pœʁ/|fear ; moi|/mwa/|me ; roi|/ʁwa/|king'),
    _r('eau  au', 'EAU and AU say /o/.',
        'eau|/o/|water ; beau|/bo/|beautiful ; chaud|/ʃo/|hot'),
    _r('h', 'H is always silent.',
        'homme|/ɔm/|man ; hôtel|/otɛl/|hotel ; heure|/œʁ/|hour'),
    _r('ch  qu', 'CH says /ʃ/. QU says /k/.',
        'chat|/ʃa/|cat ; chaud|/ʃo/|hot ; qui|/ki/|who ; quand|/kɑ̃/|when'),
    _r('ill', 'ILL usually says /ij/.',
        'fille|/fij/|girl ; famille|/famij/|family ; ville|/vil/|city (exception)'),
    _r('liaison', 'A silent final consonant is pronounced before a vowel.',
        'les amis|/le.z‿ami/|the friends ; vous avez|/vu.z‿ave/|you have ; un ami|/œ̃.n‿ami/|a friend'),
    _r('é  è  ê  ë', 'É says /e/ (closed). È and Ê say /ɛ/ (open, like \'e\' in bed). Ë and Ï mean the vowel is said on its own.',
        'été|/ete/|summer ; père|/pɛʁ/|father ; fête|/fɛt/|party ; Noël|/nɔɛl/|Christmas'),
    _r('à  ù  â  î  ô  û', 'These accents usually do not change the sound. They separate words that sound the same or show a lost letter.',
        'où|/u/|where (ou = or) ; à|/a/|to, at (a = has) ; château|/ʃɑto/|castle ; île|/il/|island'),
  ]),

  // ───────────────────────── ایتالیایی ─────────────────────────
  PLang('it', [
    _r('c', 'C says /tʃ/ (like CH) before e, i; /k/ before a, o, u.',
        'cena|/ˈtʃena/|dinner ; ciao|/ˈtʃao/|hi ; casa|/ˈkaza/|house ; cosa|/ˈkɔza/|thing'),
    _r('ch', 'CH says /k/ before e, i.',
        'che|/ke/|what ; chi|/ki/|who ; pochi|/ˈpɔki/|few'),
    _r('g', 'G says /dʒ/ (like J) before e, i; /g/ before a, o, u.',
        'gelato|/dʒeˈlato/|ice cream ; giorno|/ˈdʒorno/|day ; gatto|/ˈgatto/|cat ; gusto|/ˈgusto/|taste'),
    _r('gh', 'GH says /g/ before e, i.',
        'spaghetti|/spaˈgetti/|spaghetti ; ghiaccio|/ˈgjattʃo/|ice ; funghi|/ˈfungi/|mushrooms'),
    _r('sc', 'SC says /ʃ/ (like SH) before e, i; /sk/ otherwise.',
        'pesce|/ˈpeʃʃe/|fish ; scimmia|/ˈʃimmja/|monkey ; scuola|/ˈskwɔla/|school'),
    _r('gli  gn', 'GLI says /ʎ/ (like \'lli\' in million). GN says /ɲ/ (like \'ny\').',
        'figlio|/ˈfiʎʎo/|son ; famiglia|/faˈmiʎʎa/|family ; gnocchi|/ˈɲɔkki/|gnocchi ; bagno|/ˈbaɲɲo/|bathroom'),
    _r('double letters', 'Double consonants are held longer — and can change the word.',
        'pala|/ˈpala/|shovel ; palla|/ˈpalla/|ball ; caro|/ˈkaro/|dear ; carro|/ˈkarro/|cart ; nono|/ˈnɔno/|ninth ; nonno|/ˈnɔnno/|grandfather'),
    _r('z', 'Z says /ts/ or /dz/.',
        'pizza|/ˈpittsa/|pizza ; grazie|/ˈgrattsje/|thanks ; zero|/ˈdzɛro/|zero'),
    _r('h', 'H is always silent.',
        'ho|/ɔ/|I have ; hanno|/ˈanno/|they have ; hotel|/oˈtɛl/|hotel'),
    _r('s', 'S between vowels often says /z/; otherwise /s/.',
        'casa|/ˈkaza/|house ; rosa|/ˈrɔza/|rose ; sole|/ˈsole/|sun'),
    _r('stress', 'Stress is usually on the second-to-last syllable. A written accent marks a final stress.',
        'amico|/aˈmiko/|friend ; città|/tʃitˈta/|city ; caffè|/kafˈfɛ/|coffee'),
    _r('à  è  é  ì  ò  ù', 'A written accent marks a stressed final vowel. È is open /ɛ/ and é is closed /e/.',
        'città|/tʃitˈta/|city ; caffè|/kafˈfɛ/|coffee ; perché|/perˈke/|why ; è|/ɛ/|is'),
  ]),

  // ───────────────────────── ترکی ─────────────────────────
  PLang('tr', [
    _r('c', 'C says /dʒ/ (like J in \'jam\') — never /k/ or /s/.',
        'cam|/dʒam/|glass ; ceviz|/dʒeviz/|walnut ; cadde|/dʒadde/|avenue'),
    _r('ç  ş', 'Ç says /tʃ/ (CH). Ş says /ʃ/ (SH).',
        'çay|/tʃaj/|tea ; çocuk|/tʃodʒuk/|child ; şeker|/ʃeker/|sugar ; kuş|/kuʃ/|bird'),
    _r('ğ', 'Ğ is silent: it lengthens the vowel before it.',
        'dağ|/daː/|mountain ; yağmur|/jaːmuɾ/|rain ; öğretmen|/øːɾetmen/|teacher'),
    _r('ı  i', 'Dotless ı says /ɯ/ (like \'uh\' with spread lips). Dotted i says /i/.',
        'kız|/kɯz/|girl ; ışık|/ɯʃɯk/|light ; iki|/iki/|two ; bin|/bin/|thousand'),
    _r('ö  ü', 'Ö says /ø/ and Ü says /y/ — round your lips as for \'oo\', but say \'e\' or \'ee\'.',
        'göz|/gøz/|eye ; öğrenci|/øːɾendʒi/|student ; gün|/gyn/|day ; üç|/ytʃ/|three'),
    _r('j  y', 'J says /ʒ/ (like the S in \'measure\'). Y says /j/.',
        'jüri|/ʒyɾi/|jury ; yok|/jok/|no ; yol|/jol/|road'),
    _r('h', 'H is always pronounced, even at the end of a syllable.',
        'halı|/halɯ/|carpet ; sabah|/sabah/|morning ; mehmet|/mehmet/|Mehmet'),
    _r('vowel harmony', 'The vowels of a suffix match the last vowel of the word (front/back).',
        'evler|/evleɾ/|houses (ev + ler) ; kızlar|/kɯzlaɾ/|girls (kız + lar) ; gözler|/gøzleɾ/|eyes (göz + ler)'),
    _r('stress', 'Stress is usually on the last syllable.',
        'kalem|/kaˈlem/|pen ; kitap|/kiˈtap/|book ; öğretmen|/øːɾetˈmen/|teacher'),
  ]),

  // ───────────────────────── روسی ─────────────────────────
  PLang('ru', [
    _r('о', 'Unstressed О sounds like /a/ (akanye). Only stressed О says /o/.',
        'молоко|/məlɐˈko/|milk ; вода|/vɐˈda/|water ; хорошо|/xərɐˈʂo/|good'),
    _r('е  я', 'Unstressed Е and Я sound like a weak /ɪ/.',
        'река|/rʲɪˈka/|river ; язык|/jɪˈzɨk/|language ; весна|/vʲɪsˈna/|spring'),
    _r('ь  ъ', 'Ь (soft sign) softens the consonant before it. Ъ (hard sign) separates sounds.',
        'мат|/mat/|mate (chess) ; мать|/matʲ/|mother ; брат|/brat/|brother ; объект|/ɐbˈjekt/|object'),
    _r('ы  и', 'Ы says /ɨ/ (say \'ee\' with your tongue pulled back). И says /i/.',
        'мы|/mɨ/|we ; ты|/tɨ/|you ; мир|/mʲir/|world ; быть|/bɨtʲ/|to be'),
    _r('ч  щ', 'Ч says /tɕ/ (soft CH). Щ says a long soft /ɕː/.',
        'чай|/tɕaj/|tea ; ночь|/notɕ/|night ; борщ|/borɕː/|borscht ; щётка|/ˈɕːotkə/|brush'),
    _r('ж  ш  ц', 'Ж, Ш, Ц are always hard — even before и or е.',
        'жена|/ʐɨˈna/|wife ; шесть|/ʂɛsʲtʲ/|six ; цирк|/tsɨrk/|circus'),
    _r('б  д  г', 'At the end of a word, voiced consonants sound voiceless: Б → /p/, Д → /t/, Г → /k/.',
        'хлеб|/xlʲep/|bread ; год|/got/|year ; друг|/druk/|friend'),
    _r('-ого  -его', 'In -ОГО / -ЕГО endings, Г says /v/.',
        'его|/jɪˈvo/|his ; сегодня|/sɪˈvodʲnʲə/|today ; ничего|/nʲɪtɕɪˈvo/|nothing'),
    _r('ё', 'Ё always says /jo/ and is always stressed.',
        'ёлка|/ˈjolkə/|fir tree ; всё|/fsʲo/|everything ; идёт|/ɪˈdʲot/|goes'),
  ]),

  // ───────────────────────── فارسی ─────────────────────────
  PLang('fa', [
    _r('و', 'و can say /v/, /u/ or /o/. After خ it is often silent (خو).',
        'ورزش|/væɾzeʃ/|sport ; دو|/doː/|two ; او|/oː/|he/she ; خواهر|/xɒːhæɾ/|sister ; خواب|/xɒːb/|sleep'),
    _r('ی', 'ی can say /j/ (consonant) or /i/ (vowel).',
        'یخ|/jæx/|ice ; یک|/jek/|one ; ایران|/iɾɒːn/|Iran'),
    _r('ا  آ', 'آ at the start says long /ɒː/. ا at the start carries a short vowel (a/e/o).',
        'آب|/ɒːb/|water ; اسب|/æsb/|horse ; اینجا|/indʒɒː/|here ; او|/oː/|he/she'),
    _r('short vowels', 'Short vowels (a, e, o) are usually not written — you learn them with the word.',
        'کتاب|/ketɒːb/|book ; مدرسه|/mædɾese/|school ; دختر|/doxtæɾ/|girl'),
    _r('ث  س  ص', 'These three all say /s/. Only spelling tells them apart.',
        'ثروت|/sɑɾvæt/|wealth ; سیب|/sib/|apple ; صبح|/sobh/|morning'),
    _r('ز  ذ  ض  ظ', 'These four all say /z/.',
        'زمین|/zæmin/|earth ; ذرت|/zoɾæt/|corn ; ضرب|/zæɾb/|multiplication ; ظرف|/zæɾf/|dish'),
    _r('ق  غ', 'Both say the same throaty /ɣ/ (or /q/).',
        'قلم|/ɣælæm/|pen ; غذا|/ɣæzɒː/|food ; باغ|/bɒːɣ/|garden'),
    _r('ه', 'At the end of a word ه usually says /e/.',
        'خانه|/xɒːne/|house ; بچه|/bætʃtʃe/|child ; نامه|/nɒːme/|letter'),
    _r('ezafe', 'The link sound -e joins a noun to what follows (not written).',
        'کتابِ من|/ketɒːb-e mæn/|my book ; خانه‌ی بزرگ|/xɒːne-je bozoɾg/|big house ; دوستِ خوب|/dust-e xub/|good friend'),
    _r('ـَ  ـِ  ـُ', 'Three short-vowel marks sit above or below a letter: zabar ـَ = /æ/, zir ـِ = /e/, pish ـُ = /o/. They are usually left out in print, but they appear in dictionaries and children\'s books.',
        'سَر|/sær/|head ; دِل|/del/|heart ; گُل|/ɡol/|flower ; دَر|/dæɾ/|door'),
    _r('ـّ', 'Tashdid doubles the consonant: hold the sound a little longer.',
        'مُدَرِّس|/modæɾːes/|teacher ; مَکّه|/mækːe/|Mecca ; اَلّا|/ælːɒː/|except'),
    _r('ـْ', 'Sokun means no vowel after the letter, so two consonants meet.',
        'دَرْس|/dæɾs/|lesson ; هَفْت|/hæft/|seven ; مَکْتَب|/mæktæb/|school'),
    _r('ـً', 'Tanvin adds a final -an (written over alef). It marks adverbs borrowed from Arabic.',
        'مَثَلاً|/mæsælæn/|for example ; لُطْفاً|/lotfæn/|please ; اِحْتِمالاً|/ehtemɒːlæn/|probably'),
  ]),

  // ───────────────────────── عربی ─────────────────────────
  PLang('ar', [
    _r('ال', 'Before \'sun letters\' (ت ث د ذ ر ز س ش ص ض ط ظ ل ن) the L of ال is not pronounced; the next letter doubles.',
        'الشمس|/aʃ‑ʃams/|the sun ; النور|/an‑nuːr/|the light ; القمر|/al‑qamar/|the moon (moon letter) ; الكتاب|/al‑kitaːb/|the book'),
    _r('ة', 'Ta marbuta (ة) says /a/ at the end of a word (and /t/ when something follows).',
        'مدرسة|/madrasa/|school ; مدرسة كبيرة|/madrasatun kabiːra/|a big school ; سيارة|/sajjaːra/|car'),
    _r('ص  ض  ط  ظ', 'Emphatic letters are \'heavy\': the tongue is pulled back and the nearby vowels get deeper.',
        'صباح|/sˤabaːħ/|morning ; ضوء|/dˤawʔ/|light ; طالب|/tˤaːlib/|student ; ظل|/ðˤill/|shadow'),
    _r('ع  ح  خ  غ', 'Throat letters have no English equivalent — listen and repeat.',
        'عين|/ʕajn/|eye ; حليب|/ħaliːb/|milk ; خبز|/xubz/|bread ; غرفة|/ɣurfa/|room'),
    _r('ا  و  ي', 'Alif, waw and ya make long vowels (aa, uu, ii). Short vowels are marks, usually not written.',
        'كتاب|/kitaːb/|book ; نور|/nuːr/|light ; طريق|/tˤariːq/|road'),
    _r('ّ', 'Shadda doubles the consonant: hold it a little longer.',
        'مدرّس|/mudarris/|teacher ; كبّر|/kabbar/|he enlarged ; شدّة|/ʃidda/|intensity'),
    _r('ق', 'ق is /q/ (deep in the throat). In many dialects it says /ʔ/ or /g/ instead.',
        'قلم|/qalam/|pen ; قمر|/qamar/|moon ; قهوة|/qahwa/|coffee'),
    _r('ـَ  ـِ  ـُ', 'Fatha ـَ = /a/, kasra ـِ = /i/, damma ـُ = /u/. They are written above or below the letter, but usually left out except in the Quran and learner texts.',
        'كَتَبَ|/kataba/|he wrote ; بِنْت|/bint/|girl ; كُتُب|/kutub/|books'),
    _r('ـْ', 'Sukun means no vowel: the consonant closes the syllable.',
        'مَكْتَب|/maktab/|office ; دَرْس|/dars/|lesson ; بَحْر|/baħr/|sea'),
    _r('ـً  ـٍ  ـٌ', 'Tanwin adds a final -an, -in or -un to a noun. The -an is written over an alef.',
        'شُكْرًا|/ʃukran/|thank you ; كِتَابٍ|/kitaːbin/|a book (of) ; كِتَابٌ|/kitaːbun/|a book'),
  ]),

  // ───────────────────────── هندی ─────────────────────────
  PLang('hi', [
    _r('schwa', 'The inherent \'a\' is dropped at the end of a word, and often in the middle.',
        'कमल|/kəməl/|lotus (kamal) ; रात|/raːt/|night ; नमक|/nəmək/|salt ; समझ|/səməd͡ʒʰ/|understanding'),
    _r('क ख  ग घ', 'Aspirated letters (ख, घ, छ, झ …) carry a puff of air; plain ones do not.',
        'कमल|/kəməl/|lotus ; खरगोश|/kʰəɾɡoːʃ/|rabbit ; गाय|/ɡaːj/|cow ; घर|/ɡʱəɾ/|house'),
    _r('त थ  ट ठ', 'Dental letters (त थ द ध) touch the teeth; retroflex letters (ट ठ ड ढ) curl the tongue back.',
        'तारा|/taːɾaː/|star ; टमाटर|/ʈəmaːʈəɾ/|tomato ; दवा|/d̪əʋaː/|medicine ; डाक|/ɖaːk/|mail'),
    _r('ं  ँ', 'Anusvara (ं) and chandrabindu (ँ) nasalize the vowel.',
        'हंस|/ɦəns/|swan ; माँ|/mãː/|mother ; यहाँ|/jəɦãː/|here'),
    _r('़', 'A dot (nukta) below a letter gives a different sound: ज़ /z/, फ़ /f/.',
        'ज़ू|/zuː/|zoo ; फ़ोन|/foːn/|phone ; जल|/dʒəl/|water'),
    _r('क्ष  ज्ञ  त्र', 'Conjunct letters have their own sounds.',
        'क्षमा|/kʃəmaː/|forgiveness ; ज्ञान|/ɡjaːn/|knowledge ; पत्र|/pət̪ɾ/|letter'),
    _r('ा  ि  ी  ु  ू', 'Vowel signs (matras) replace the inherent \'a\'. ा = aa, ि = i, ी = ee, ु = u, ू = oo. ि is written before the letter but read after it.',
        'काम|/kaːm/|work ; किताब|/kɪtaːb/|book ; कीमत|/kiːmət/|price ; कुत्ता|/kʊtːaː/|dog ; कूदना|/kuːd̪naː/|to jump'),
    _r('े  ै  ो  ौ', 'These signs make e, ai, o, au. They sit above the letter (े ै) or after it (ो ौ).',
        'केला|/keːlaː/|banana ; कैसा|/kɛːsaː/|how ; कोट|/koːʈ/|coat ; कौआ|/kɔːaː/|crow'),
    _r('्', 'Halant removes the inherent vowel and joins two consonants.',
        'पक्का|/pəkːaː/|sure ; सच्चा|/sətʃːaː/|true ; विद्या|/ʋɪdjaː/|knowledge'),
  ]),

  // ───────────────────────── چینی ─────────────────────────
  PLang('zh', [
    _r('Mandarin', 'Mandarin Chinese (Putonghua) is the most spoken native language in the world and the standard language of China. Other varieties, like Cantonese, sound very different. Pinyin writes Mandarin sounds with Latin letters.',
        '普通话|pǔtōnghuà|Mandarin (common speech) ; 汉语|Hànyǔ|Chinese language ; 中文|zhōngwén|Chinese ; 你好|nǐ hǎo|hello',
        fa: 'ماندارین (پوتونگهوا) زبانِ رسمیِ چین و پرگویشورترین زبانِ مادریِ دنیاست. گویش‌های دیگه مثل کانتونی خیلی فرق دارن. پین‌یین راهیه که صدای ماندارین رو با حروفِ لاتین می‌نویسه.'),
    _r('tones', 'Chinese has 4 tones (+ neutral). The same syllable with a different tone is a different word.',
        '妈|mā (1st tone)|mom ; 麻|má (2nd tone)|hemp ; 马|mǎ (3rd tone)|horse ; 骂|mà (4th tone)|to scold',
        fa: 'چینی ۴ آهنگ داره (به‌علاوهٔ یک آهنگِ خنثی). یک هجای یکسان با آهنگِ متفاوت، کلمهٔ دیگه‌ایه. (تمرینِ گوشیِ آهنگ‌ها: قدمِ ۴ مسیرِ چینی)'),
    _r('3rd + 3rd', 'Two third tones in a row: the first becomes second tone.',
        '你好|nǐ hǎo → ní hǎo|hello ; 很好|hěn hǎo → hén hǎo|very good ; 水果|shuǐguǒ → shuíguǒ|fruit',
        fa: 'وقتی دو آهنگِ سوم پشتِ هم بیان، اولی مثلِ آهنگِ دوم خونده می‌شه. برای همین 你好 رو ní hǎo می‌خونیم، ولی nǐ hǎo می‌نویسیم.'),
    _r('不  bù', '不 is bù, but before a 4th tone it becomes bú.',
        '不好|bù hǎo|not good ; 不是|bú shì|is not ; 不对|bú duì|not right',
        fa: '不 تنهایی bù خونده می‌شه، ولی قبل از آهنگِ چهارم می‌شه bú.'),
    _r('一  yī', '一 is yī alone; before a 4th tone it becomes yí, before 1st/2nd/3rd tones it becomes yì.',
        '一个|yí gè|one (of) ; 一天|yì tiān|one day ; 一起|yì qǐ|together',
        fa: '一 تنهایی yī ـه. قبل از آهنگِ چهارم می‌شه yí و قبل از آهنگ‌های ۱ و ۲ و ۳ می‌شه yì.'),
    _r('b p  d t  g k', 'b, d, g are plain (no puff); p, t, k have a strong puff of air.',
        '爸|bà|dad ; 怕|pà|afraid ; 大|dà|big ; 他|tā|he ; 个|gè|measure word ; 可|kě|can',
        fa: 'b و d و g ساده‌ان (بدونِ فوت)؛ p و t و k با فوتِ قوی گفته می‌شن. دستت رو جلوی دهنت بگیر و فرقش رو حس کن.'),
    _r('j q x  zh ch sh', 'j, q, x use a flat tongue; zh, ch, sh curl the tongue back.',
        '鸡|jī|chicken ; 七|qī|seven ; 西|xī|west ; 猪|zhū|pig ; 吃|chī|to eat ; 书|shū|book',
        fa: 'j و q و x با زبانِ صاف و نزدیکِ دندون‌ها گفته می‌شن؛ zh و ch و sh با نوکِ زبانِ برگشته به عقب.'),
    _r('ü  u', 'After j, q, x the letter u is really ü: ju, qu, xu say /y/.',
        '去|qù|to go ; 鱼|yú|fish ; 绿|lǜ|green ; 学|xué|to study',
        fa: 'بعد از j و q و x حرفِ u در واقع ü ـه: ju و qu و xu با لب‌های گرد و صدایی شبیهِ «ای» گفته می‌شن.'),
    _r('-n  -ng', '-n ends with the tongue up (an, en); -ng ends in the throat (ang, eng).',
        '山|shān|mountain ; 汤|tāng|soup ; 门|mén|door ; 风|fēng|wind',
        fa: '-n با نوکِ زبانِ بالا تموم می‌شه (an، en)؛ -ng از ته گلو تموم می‌شه (ang، eng).'),
    _r('ā á ǎ à', 'The tone mark goes on the main vowel: a first, then e or o. In iu and ui it goes on the last vowel.',
        '好|hǎo|good ; 来|lái|to come ; 学|xué|to study ; 六|liù|six ; 对|duì|correct',
        fa: 'علامتِ آهنگ روی صدادارِ اصلی میاد: اول a، بعد e یا o. تو iu و ui روی صدادارِ آخر میاد.'),
    _r('no mark', 'A syllable with no mark is neutral: short, light and soft.',
        '妈妈|māma|mom ; 谢谢|xièxie|thanks ; 你好吗|nǐ hǎo ma|how are you? ; 朋友|péngyou|friend',
        fa: 'هجایی که علامت نداره آهنگِ خنثی داره: کوتاه، سبک و نرم.'),
  ]),

  // ───────────────────────── ژاپنی ─────────────────────────
  PLang('ja', [
    _r('は  へ  を', 'As particles, は is read \'wa\', へ is read \'e\', and を is read \'o\'.',
        '私は学生です|watashi wa gakusei desu|I am a student ; 学校へ行く|gakkō e iku|go to school ; 水を飲む|mizu o nomu|drink water'),
    _r('long vowels', 'Long vowels are held about twice as long and change the word.',
        'おばさん|/obasan/|aunt ; おばあさん|/obaːsan/|grandmother ; ビル|/biɾu/|building ; ビール|/biːɾu/|beer'),
    _r('っ', 'Small っ doubles the next consonant (a short pause).',
        'きて|/kite/|come ; きって|/kitte/|stamp ; がっこう|/ɡakkoː/|school'),
    _r('ん', 'ん changes with the next sound: n, m or ng.',
        'さんぽ|/sampo/|walk ; ほんや|/hoɲja/|bookshop ; ぎんこう|/ɡiŋkoː/|bank'),
    _r('゛ ゜', 'Two dots (dakuten) voice a sound: か → が. A circle (handakuten) turns は-row into ぱ-row.',
        'かぎ|/kaɡi/|key ; ぶた|/buta/|pig ; ぱん|/pan/|bread'),
    _r('し  ち  つ  ふ', 'Some kana are irregular: し = shi, ち = chi, つ = tsu, ふ = fu.',
        'すし|/sɯɕi/|sushi ; ちかてつ|/tɕikatetsɯ/|subway ; つくえ|/tsɯkɯe/|desk ; ふじさん|/ɸɯdʑisan/|Mt. Fuji'),
    _r('です  ます', 'The vowels in です and ます are often barely pronounced: /des/, /mas/.',
        'です|/desɯ/ → /des/|is ; ます|/masɯ/ → /mas/|(polite verb ending) ; たべます|/tabemasɯ/|eat'),
    _r('きゃ  しゅ  ちょ', 'Small ゃ ゅ ょ blend into one syllable.',
        'きゃく|/kʲakɯ/|guest ; しゅみ|/ɕɯmi/|hobby ; ちょうど|/tɕoːdo/|exactly'),
    _r('ー', 'In katakana the long mark ー stretches the vowel before it, about two beats.',
        'コーヒー|/koːçiː/|coffee ; ケーキ|/keːki/|cake ; タクシー|/takɯɕiː/|taxi ; ラーメン|/ɾaːmeɴ/|ramen'),
  ]),

  // ───────────────────────── کره‌ای ─────────────────────────
  PLang('ko', [
    _r('ㄱ ㅋ ㄲ', 'Three versions of K: plain ㄱ, aspirated ㅋ (strong puff), tense ㄲ (tight, no puff).',
        '가|/ka/|(ga) ; 카|/kʰa/|(ka) ; 까|/k͈a/|(kka) ; 꿈|/k͈um/|dream'),
    _r('ㄱ ㄷ ㅂ ㅈ', 'Between vowels, ㄱ ㄷ ㅂ ㅈ become voiced (g, d, b, j).',
        '가구|/kaɡu/|furniture ; 바다|/pada/|sea ; 아버지|/abɔdʑi/|father ; 바지|/padʑi/|pants'),
    _r('받침', 'Final consonants (받침) are pronounced in one of 7 ways: ㅋ ㄲ → /k/, ㅅ ㅈ ㅊ ㅌ → /t/, ㅍ → /p/.',
        '부엌|/pu.ʌk/|kitchen ; 꽃|/k͈ot/|flower ; 앞|/ap/|front ; 옷|/ot/|clothes'),
    _r('liaison', 'A final consonant moves to the next syllable if it starts with a vowel (ㅇ).',
        '한국어|/hanɡuɡɔ/|Korean language ; 음악이|/ɯmaɡi/|music (subject) ; 꽃이|/k͈otɕʰi/|flower (subject)'),
    _r('nasalization', 'ㄱ ㄷ ㅂ before ㄴ or ㅁ become ㅇ ㄴ ㅁ.',
        '국물|/kuŋmul/|soup ; 입니다|/imnida/|is ; 먹는|/mʌŋnɯn/|eating'),
    _r('ㄹ', 'ㄹ is /ɾ/ (a tap) between vowels or at the start, and /l/ at the end of a syllable.',
        '라면|/ɾamjʌn/|ramen ; 사랑|/saɾaŋ/|love ; 말|/mal/|horse/word ; 물|/mul/|water'),
    _r('ㅅ  ㅆ', 'ㅅ before ㅣ sounds like /ɕ/ (soft sh). ㅆ is the tense version.',
        '시|/ɕi/|hour ; 사랑|/saɾaŋ/|love ; 쌀|/s͈al/|rice'),
    _r('ㅔ  ㅐ', 'ㅔ and ㅐ now sound almost the same: /e/.',
        '네|/ne/|yes ; 내|/nɛ/|my ; 개|/kɛ/|dog ; 게|/ke/|crab'),
  ]),
];

PLang? pronLangOf(String lang) {
  for (final l in kPronLangs) {
    if (l.lang == lang) return l;
  }
  return null;
}
