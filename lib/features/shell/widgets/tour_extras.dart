import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_prefs_provider.dart';
import '../../../core/storage/local_storage.dart' show sharedPrefsProvider;
import '../../../core/theme/app_theme_colors.dart';
import 'spotlight_tour.dart' show SpotlightTour;

const String kTourPendingKey = 'zflut-tour-pending-v1';
const String _kSpeakHintKey = 'zflut-speak-delay-hint-v1';

// [پیامِ تأخیر، راهنمای خواندن ترجمه، توضیحِ گزینه، فهمیدم، رد کردن، ادامه]
const Map<String, List<String>> _m = {
  'en': ['Reading may take a moment to start.', 'If you don’t want translations read aloud, you can change this in Settings.', 'Turn this switch on or off to control reading translations aloud. You can turn it off now.', 'Got it', 'Skip', 'Continue'],
  'fa': ['شروع خواندن ممکن است کمی با تأخیر همراه باشد.', 'اگر نمی‌خواهید ترجمه‌ها با صدا خوانده شوند، می‌توانید این قابلیت را از قسمت تنظیمات تغییر دهید.', 'با این کلید می‌توانی خواندن صوتی ترجمه‌ها را فعال یا غیرفعال کنی. همین حالا می‌توانی خاموشش کنی.', 'فهمیدم', 'رد کردن', 'ادامه'],
  'es': ['La lectura puede tardar un poco en empezar.', 'Si no quieres que se lean las traducciones en voz alta, puedes cambiarlo en Ajustes.', 'Activa o desactiva la lectura en voz alta de las traducciones. Puedes desactivarla ahora.', 'Entendido', 'Omitir', 'Continuar'],
  'de': ['Das Vorlesen startet eventuell mit etwas Verzögerung.', 'Wenn Übersetzungen nicht vorgelesen werden sollen, kannst du das in den Einstellungen ändern.', 'Mit diesem Schalter aktivierst oder deaktivierst du das Vorlesen der Übersetzungen.', 'Verstanden', 'Überspringen', 'Weiter'],
  'fr': ['La lecture peut mettre un instant à démarrer.', 'Si vous ne voulez pas que les traductions soient lues, vous pouvez le modifier dans les réglages.', 'Cet interrupteur active ou désactive la lecture à voix haute des traductions.', 'Compris', 'Passer', 'Continuer'],
  'ar': ['قد يتأخر بدء القراءة قليلاً.', 'إذا لم ترغب بقراءة الترجمات بصوت عالٍ، يمكنك تغيير ذلك من الإعدادات.', 'بهذا المفتاح تفعّل أو توقف القراءة الصوتية للترجمات. يمكنك إيقافها الآن.', 'فهمت', 'تخطي', 'متابعة'],
};

List<String> _text(String lang) => _m[lang] ?? _m['en']!;

TextDirection _dir(String lang) =>
    lang == 'fa' || lang == 'ar' ? TextDirection.rtl : TextDirection.ltr;

/// فقط اولین لمسِ بلندگو، در هر بخشی که جمله دارد
void maybeShowSpeakDelayHint(BuildContext context, WidgetRef ref) {
  final p = ref.read(sharedPrefsProvider);
  if (p.getBool(_kSpeakHintKey) ?? false) return;
  p.setBool(_kSpeakHintKey, true);
  final lang = ref.read(appPrefsProvider).uiLang;
  showDialog<void>(
    context: context,
    builder: (ctx) => Directionality(
      textDirection: _dir(lang),
      child: AlertDialog(
        content: Text(_text(lang)[0]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(_text(lang)[3])),
        ],
      ),
    ),
  );
}

/// هر جا ترجمه‌ی جمله روی صفحه آمد (راهنما فقط بارِ اول نشان داده می‌شود)
void noteTranslationShown() {
  WidgetsBinding.instance
      .addPostFrameCallback((_) => SpotlightTour.startTranslationReading());
}

/// true = برو به تنظیمات
Future<bool> showTtsIntro(BuildContext context, String lang) async {
  final r = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => Directionality(
      textDirection: _dir(lang),
      child: AlertDialog(
        content: Text(_text(lang)[1]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(_text(lang)[4])),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(_text(lang)[5])),
        ],
      ),
    ),
  );
  return r ?? false;
}

/// کادرِ راهنما دقیقاً دورِ گزینه؛ سوییچِ داخلش قابلِ استفاده می‌ماند.
class TtsGuideFrame extends ConsumerWidget {
  final Widget child;
  const TtsGuideFrame({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    final lang = ref.watch(appPrefsProvider).uiLang;
    return ValueListenableBuilder<bool>(
      valueListenable: SpotlightTour.highlightReadTrans,
      builder: (context, on, _) {
        if (!on) return child;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) {
            Scrollable.ensureVisible(context,
                alignment: 0.3, duration: const Duration(milliseconds: 300));
          }
        });
        return Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            border: Border.all(color: c.gold, width: 3),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(children: [
            child,
            const Divider(),
            Text(_text(lang)[2],
                textDirection: _dir(lang),
                style: TextStyle(color: c.ink, fontSize: 12, height: 1.6)),
            TextButton(
              onPressed: () => SpotlightTour.highlightReadTrans.value = false,
              child: Text(_text(lang)[3]),
            ),
          ]),
        );
      },
    );
  }
}

const Map<String, Map<String, List<String>>> kTourText = {
  'es': {
    'lang': ['Tus idiomas', 'Gestiona los idiomas en la cabecera: toca los círculos para elegir varios a la vez y toca uno elegido para quitarlo.'],
    'dock_live': ['Traducción en vivo', 'Sigue el audio de cualquier vídeo o pódcast del teléfono con subtítulos traducidos.'],
    'dock_yt': ['Subtítulos de YouTube', 'Mira YouTube con subtítulos en tu idioma y toca una palabra para guardarla.'],
    'dock_mag': ['Lupa', 'Arrastra la lupa sobre texto, fotos o vídeos para traducir y escuchar.'],
    'account': ['Menú y ajustes', 'Temas, fuentes, voces, tu cuenta y la ayuda.'],
    'tabs': ['Secciones', 'Cambia entre las secciones principales de la app.'],
    'play': ['Reproducir', 'Inicia o pausa la lectura en voz alta.'],
    'next': ['Siguiente', 'Salta a la siguiente frase.'],
    'repeat': ['Repetir', 'Repite para practicar.'],
    'ab': ['Repetir A–B', 'Marca un inicio y un final para repetir ese tramo.'],
    'rec': ['Grabar', 'Graba tu voz para practicar la pronunciación.'],
    'speed': ['Velocidad', 'Ajusta la velocidad de lectura.'],
    'top': ['Volver arriba', 'Sube al principio de la página.'],
  },
  'de': {
    'lang': ['Deine Sprachen', 'Verwalte Sprachen oben: Tippe auf Kreise, um mehrere zugleich zu wählen; tippe erneut, um eine abzuwählen.'],
    'dock_live': ['Live-Übersetzung', 'Folge dem Ton von Videos oder Podcasts mit übersetzten Untertiteln.'],
    'dock_yt': ['YouTube-Untertitel', 'Sieh YouTube mit Untertiteln in deiner Sprache und speichere Wörter per Tippen.'],
    'dock_mag': ['Lupe', 'Ziehe die Lupe über Text, Fotos oder Videos zum Übersetzen und Anhören.'],
    'account': ['Menü und Einstellungen', 'Designs, Schriften, Stimmen, Konto und Hilfe.'],
    'tabs': ['Bereiche', 'Wechsle zwischen den Hauptbereichen.'],
    'play': ['Abspielen', 'Vorlesen starten oder pausieren.'],
    'next': ['Weiter', 'Zum nächsten Satz springen.'],
    'repeat': ['Wiederholen', 'Zum Üben wiederholen.'],
    'ab': ['A–B-Schleife', 'Markiere Anfang und Ende, um den Abschnitt zu wiederholen.'],
    'rec': ['Aufnehmen', 'Nimm deine Stimme auf und übe die Aussprache.'],
    'speed': ['Tempo', 'Lesegeschwindigkeit anpassen.'],
    'top': ['Nach oben', 'Zurück zum Seitenanfang.'],
  },
  'fr': {
    'lang': ['Vos langues', 'Gérez les langues dans l’en-tête : touchez les cercles pour en choisir plusieurs, touchez à nouveau pour désélectionner.'],
    'dock_live': ['Traduction en direct', 'Suivez le son d’une vidéo ou d’un podcast avec des sous-titres traduits.'],
    'dock_yt': ['Sous-titres YouTube', 'Regardez YouTube sous-titré dans votre langue et touchez un mot pour l’enregistrer.'],
    'dock_mag': ['Loupe', 'Faites glisser la loupe sur un texte, une photo ou une vidéo pour traduire et écouter.'],
    'account': ['Menu et réglages', 'Thèmes, polices, voix, compte et aide.'],
    'tabs': ['Sections', 'Passez d’une section principale à l’autre.'],
    'play': ['Lecture', 'Lancez ou mettez en pause la lecture à voix haute.'],
    'next': ['Suivant', 'Passez à la phrase suivante.'],
    'repeat': ['Répéter', 'Répétez pour vous entraîner.'],
    'ab': ['Boucle A–B', 'Marquez un début et une fin pour répéter ce passage.'],
    'rec': ['Enregistrer', 'Enregistrez votre voix pour travailler la prononciation.'],
    'speed': ['Vitesse', 'Réglez la vitesse de lecture.'],
    'top': ['Haut de page', 'Revenez en haut.'],
  },
  'ar': {
    'lang': ['لغاتك', 'أدر اللغات من الأعلى: المس الدوائر لاختيار عدة لغات معاً، والمس المختارة مرة أخرى لإلغائها.'],
    'dock_live': ['الترجمة الفورية', 'تابع صوت أي فيديو أو بودكاست مع ترجمة مكتوبة.'],
    'dock_yt': ['ترجمة يوتيوب', 'شاهد يوتيوب بترجمة بلغتك والمس أي كلمة لحفظها.'],
    'dock_mag': ['العدسة', 'اسحب العدسة فوق نص أو صورة أو فيديو للترجمة والاستماع.'],
    'account': ['القائمة والإعدادات', 'السمات والخطوط والأصوات وحسابك والمساعدة.'],
    'tabs': ['الأقسام', 'تنقّل بين الأقسام الرئيسية.'],
    'play': ['تشغيل', 'ابدأ القراءة الصوتية أو أوقفها مؤقتاً.'],
    'next': ['التالي', 'انتقل إلى الجملة التالية.'],
    'repeat': ['تكرار', 'كرّر للتدرّب.'],
    'ab': ['تكرار A–B', 'حدّد بداية ونهاية لتكرار المقطع.'],
    'rec': ['تسجيل', 'سجّل صوتك لتتدرّب على النطق.'],
    'speed': ['السرعة', 'اضبط سرعة القراءة.'],
    'top': ['للأعلى', 'عُد إلى أعلى الصفحة.'],
  },
};
