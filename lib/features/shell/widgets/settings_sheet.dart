import 'admin_panel_row.dart';
import 'promo_card.dart';
import 'spotlight_tour.dart' show SpotlightTour;
import 'tour_extras.dart';
import 'dart:async';

import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app.dart';
import '../../../core/auth/worker_auth.dart';
import '../../../core/book/book_disk.dart';
import '../../../core/bridge/linlearn_bridge.dart';
import '../../../core/constants/app_font_sizes.dart';
import '../../../core/constants/app_fonts.dart';
import '../../../core/constants/app_languages.dart';
import '../../../core/constants/app_themes.dart';
import '../../../core/constants/supported_languages.dart';
import '../../../core/mascot/mascot_pin_provider.dart';
import '../../../core/models/text_prefs.dart';
import '../../../core/native/native_bridge.dart';
import '../../../core/providers/app_prefs_provider.dart';
import '../../../core/providers/language_selection_provider.dart';
import '../../../core/providers/linlearn_provider.dart';
import '../../../core/providers/native_sync_provider.dart';
import '../../../core/providers/text_prefs_provider.dart';
import '../../../core/storage/local_storage.dart' show sharedPrefsProvider;
import '../../../core/sync/cloud_sync.dart';
import '../../../core/theme/app_theme_colors.dart';
import '../../../core/widgets/call_icon.dart' show SetIcon;
import '../../../core/widgets/color_palette_dialog.dart';
import '../../auth/providers/auth_provider.dart';
import '../../tabs/_hope_panel.dart' show uiContentDirection;
import 'contact_us_button.dart';
import 'devices_section.dart';
import 'credits_page.dart';
import 'feature_dock.dart' show FeatureDockToggleRow;
import 'help_center.dart';
import 'settings_packs.dart';
import 'spotlight_tour.dart' show TourReplayButton;

// ═══════════════════════════════════════════════════════════════════
// تنظیمات — پنلِ کوچکِ کشویی از سمتِ چپ (مثل Hope)، یک صفحه‌ی واحد بدونِ پوشه
//
//  ترتیب: حساب ← زبانِ نرم‌افزار ← رنگ و تم ← نوعِ فونت ← اندازه‌ی فونت ←
//  اندازه‌ی فونتِ زبان‌های مقصد (+ بولد، فاصله‌ها) ← تقویم ← رنگِ هایلایت ←
//  آدمکِ متحرک ← صدای خوانش ← دکمه‌های شناورِ اندروید ← صدای آفلاین ←
//  همگام‌سازی ← دانلودِ آفلاین.
//  بخش‌های داخلی همان ویجت‌های قبلی‌اند و بدونِ تغییر کار می‌کنند.
// ═══════════════════════════════════════════════════════════════════
class SettingsSheet extends ConsumerStatefulWidget {
  const SettingsSheet({super.key});

  /// پنلِ کوچکِ کشویی از راست، زیرِ هدر — با لمسِ بیرونِ پنل یا بازگشتِ گوشی بسته می‌شود.
  static Future<void> show(BuildContext context) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'settings',
      barrierColor: Colors.black38,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, _, __) => Directionality(
        // جهتِ متن‌ها طبقِ زبانِ رابط (فارسی/عربی RTL، بقیه LTR)
        textDirection: uiContentDirection(ctx),
        child: const SettingsSheet(),
      ),
      transitionBuilder: (ctx, anim, _, child) => SlideTransition(
        position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
            .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
        child: child,
      ),
    );
  }

  @override
  ConsumerState<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends ConsumerState<SettingsSheet> {
  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final mq = MediaQuery.of(context);
    final width = (mq.size.width * 0.80).clamp(290.0, 440.0).toDouble();
    final top = mq.padding.top + 56;
    final maxH = mq.size.height - top - mq.padding.bottom - 70;
    Widget gap() => const SizedBox(height: 16);

    return Align(
      alignment: Alignment.topRight,
      child: Padding(
        padding: EdgeInsets.only(right: 8, top: top),
        child: SizedBox(
          width: width,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxH),
            child: Material(
              color: c.paper,
              elevation: 10,
              shadowColor: Colors.black54,
              clipBehavior: Clip.antiAlias,
              borderRadius: BorderRadius.circular(26),
              child: ListView(
                shrinkWrap: true,
                // تا بخشِ هدفِ راهنما ساخته شود و بتوان تا آن اسکرول کرد
                cacheExtent: SpotlightTour.highlightReadTrans.value ? 4000 : null,
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 18),
                children: [
                  const _AccountSection(),
                  gap(),
                  const _LanguageSection(),
                  gap(),
                  const _ThemeSection(),
                  gap(),
                  const _FontSection(),
                  gap(),
                  const _FontSizeSection(),
                  gap(),
                  const _TargetTextSection(),
                  gap(),
                  const _CalendarSection(),
                  gap(),
                  const _HighlightSection(),
                  gap(),
                  const _MascotSection(),
                  gap(),
                  const _TopicCardSizeSection(),
                  gap(),
                  // 🔔 یادآورِ روزانه‌ی مرورِ لغات (فقط اپِ اندروید)
                  if (_isAndroidApp) ...[
                    const _ReminderSection(),
                    gap(),
                  ],
                  const _VoiceEngineSection(),
                  // صداهای دانلودی (کیفیتِ بهتر) درست زیرِ «صدای خوانش»
                  Consumer(
                    builder: (ctx, ref, _) =>
                        ref.watch(_voiceEnginePrefProvider) == 'model'
                            ? const _OfflineTtsSection()
                            : const _PhoneVoiceGuide(),
                  ),
                  // حباب/دکمه‌های شناور فقط در اپِ اندروید معنا دارد
                  if (_isAndroidApp) ...[
                    gap(),
                    const _FloatingBubbleSection(),
                    gap(),
                  ],
                  if (_isAndroidApp) const _ReadTransBgSection(),
                  const _ReadTransFgSection(),
                  const _AudioSyncSection(),
                  const SizedBox(height: 4),
                  const _OfflineWordsButton(),
                  gap(),
                  const HelpCenterButton(),
                  const SizedBox(height: 8),
                  const TourReplayButton(),
                  const SizedBox(height: 8),
                  const ContactUsButton(),
                  const SizedBox(height: 8),
                  const AboutButton(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// مقیاس‌های Hope (SettingsMenu.jsx) — همه‌ی اندازه‌ها عیناً همان‌هاست:
//   عنوان ۱۲/w700/inkSoft + فاصله‌ی ۸ — فاصله‌ی بین بخش‌ها ۱۶
//   چیپ: padding 5×12، شعاع ۲۰، فونت ۱۲ — سواچ: ۳۴ (هایلایت ۳۰)، شعاع ۸
// ═══════════════════════════════════════════════════════════════════
const double _kGapAfterTitle = 8;
const double _kGapSection = 16;

class _SectionTitle extends StatelessWidget {
  final IconData? icon;
  final String? emoji;
  final String? img; // 🖼 آیکون تصویری (assets/icons/set_<img>.webp)
  final String label;

  const _SectionTitle({this.icon, this.emoji, this.img, required this.label});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Row(
      children: [
        if (img != null) ...[
          SetIcon(img!, size: 26),
          const SizedBox(width: 8),
        ] else if (icon != null) ...[
          Icon(icon, size: 14, color: c.inkSoft),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            (emoji != null && img == null) ? '$emoji $label' : label,
            style: TextStyle(
              color: c.inkSoft,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

/// سواچ مربعیِ Hope (swatchButtonStyle): شعاع ۸، حلقه‌ی سفید+طلایی وقتی انتخاب است.
class _Swatch extends StatelessWidget {
  final Color color;
  final bool selected;
  final double size;
  final VoidCallback onTap;
  final Widget? child;
  final String? tooltip;

  const _Swatch({
    required this.color,
    required this.selected,
    required this.onTap,
    this.size = 34,
    this.child,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final box = GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        margin: selected ? const EdgeInsets.all(2) : EdgeInsets.zero,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? c.gold : Colors.black.withOpacity(0.16),
            width: 1,
          ),
          boxShadow: selected
              ? [
                  const BoxShadow(color: Colors.white, spreadRadius: 2),
                  BoxShadow(color: c.gold, spreadRadius: 4),
                  BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 3,
                      offset: const Offset(0, 1)),
                ]
              : [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.12),
                      blurRadius: 2,
                      offset: const Offset(0, 1)),
                ],
        ),
        child: child,
      ),
    );
    final w = (tooltip == null || tooltip!.isEmpty)
        ? box
        : Tooltip(message: tooltip!, child: box);
    // جا برای حلقه‌ی بیرونی (۴px) تا با سواچ‌های کناری نخورد
    return Padding(padding: const EdgeInsets.all(2), child: w);
  }
}

// ═══════════════════════════════════════════════════════════════════
// Account — مثل Hope: آواتار ۳۰، نام ۱۳، ایمیل ۱۱، «خروج» متنیِ قرمز
// ═══════════════════════════════════════════════════════════════════
class _AccountSection extends ConsumerWidget {
  const _AccountSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    final L = context.l10n;

    final isGuest = ref.watch(guestModeProvider);
    String displayName = isGuest ? L.auth_guest_name : L.settings_guest_user;
    String displayEmail = '';
    bool isSignedIn = false;

    try {
      final repo = ref.read(authRepositoryProvider);
      final user = repo.currentSession?.user;
      if (user != null) {
        isSignedIn = true;
        displayEmail = user.email ?? '';
        final meta = user.userMetadata;
        displayName = ((meta?['name'] ?? meta?['full_name']) as String?) ??
            (displayEmail.contains('@')
                ? displayEmail.split('@').first
                : (displayEmail.isEmpty ? displayName : displayEmail));
      }
    } catch (_) {}

    final initial = displayName.trim().isNotEmpty
        ? displayName.trim().characters.first.toUpperCase()
        : '?';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(label: L.settings_account),
        const SizedBox(height: _kGapAfterTitle),
        Row(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c.gold, shape: BoxShape.circle),
              child: Text(
                initial,
                style: TextStyle(
                  color: c.paper,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: c.ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (displayEmail.isNotEmpty)
                    Text(
                      displayEmail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: c.inkSoft, fontSize: 11),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (!isSignedIn && isGuest) ...[
          const SizedBox(height: 14),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () async {
              // حالت مهمان تمام می‌شود ← روتر به صفحه‌ی ورود می‌رود
              await ref.read(guestModeProvider.notifier).leave();
              if (context.mounted) Navigator.pop(context);
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.cloud_sync_outlined, size: 14, color: c.teal),
                const SizedBox(width: 8),
                Text(L.settings_sign_in_to_sync,
                    style: TextStyle(color: c.teal, fontSize: 12)),
              ],
            ),
          ),
        ],
        if (isSignedIn) ...[
          const SizedBox(height: 14),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () async {
              try {
                // آخرین تغییرات قبل از خروج در حساب ذخیره شود
                await ref
                    .read(cloudSyncProvider)
                    .push()
                    .timeout(const Duration(seconds: 8));
              } catch (_) {}
              try {
                await WorkerAuth.releaseThisDevice(); // 🔒 جای این دستگاه آزاد شود
              } catch (_) {}
              try {
                await ref.read(authRepositoryProvider).signOut();
              } catch (_) {}
              // کشِ صفحه‌های ترجمه‌شده‌ی این حساب پاک شود (مدل‌های صوتی نه)
              try {
                await createBookDisk().clearAll();
              } catch (_) {}
              if (context.mounted) Navigator.pop(context);
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SetIcon('logout', size: 24),
                const SizedBox(width: 8),
                Text(L.settings_logout,
                    style: TextStyle(color: c.rose, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const DevicesSection(),
          const SizedBox(height: 14),
          const AdminPanelRow(),
          const PromoCard(),
          const SizedBox(height: 14),
          const _ClearCacheRow(),
        ],
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// Language — منوی کشویی: فونت ۱۳، padding 8×10، شعاع ۱۲
// ═══════════════════════════════════════════════════════════════════
class _LanguageSection extends ConsumerWidget {
  const _LanguageSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(appPrefsProvider);
    final notifier = ref.read(appPrefsProvider.notifier);
    final c = context.appColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(
            img: 'ui_language', label: context.l10n.settings_language_title),
        const SizedBox(height: _kGapAfterTitle),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.cardBorder),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: prefs.uiLang,
              isExpanded: true,
              isDense: true,
              icon: Icon(Icons.keyboard_arrow_down, size: 18, color: c.inkSoft),
              dropdownColor: c.surface,
              style: TextStyle(color: c.ink, fontSize: 13),
              items: kAppLanguages.values
                  .map((l) => DropdownMenuItem(
                        value: l.code,
                        child: Text(l.label),
                      ))
                  .toList(),
              onChanged: (v) {
                if (v != null) notifier.setUiLang(v);
              },
            ),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// Theme — سواچ‌های ۳۴×۳۴ با رنگِ swatch (نه گرادیانِ هدر)، فاصله‌ی ۸
// ═══════════════════════════════════════════════════════════════════
class _ThemeSection extends ConsumerWidget {
  const _ThemeSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(appPrefsProvider);
    final notifier = ref.read(appPrefsProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(
            img: 'theme', label: context.l10n.settings_theme_title),
        const SizedBox(height: _kGapAfterTitle),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            for (final t in kAppThemes.values)
              _Swatch(
                color: t.swatch,
                selected: t.key == prefs.theme,
                onTap: () => notifier.setTheme(t.key),
              ),
            // رنگِ دلخواهِ انتخاب‌شده از پالت
            if (customThemeHex(prefs.theme) != null)
              _Swatch(
                color: themePresetFor(prefs.theme).swatch,
                selected: true,
                tooltip: customThemeHex(prefs.theme),
                onTap: () {},
              ),
            // 🎨 پالت: انتخابِ رنگِ دلخواهِ تم
            _Swatch(
              color: Colors.white,
              selected: false,
              tooltip: context.l10n.settings_bubble_color_custom,
              onTap: () async {
                final v = await showColorPaletteDialog(
                  context,
                  initial: customThemeHex(prefs.theme) ??
                      colorToHex(themePresetFor(prefs.theme).swatch),
                  title: context.l10n.settings_theme_title,
                );
                if (v != null) notifier.setTheme(customThemeKey(v));
              },
              child: const Icon(Icons.palette_outlined, size: 18, color: Colors.black87),
            ),
          ],
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// Font
// ═══════════════════════════════════════════════════════════════════
class _FontSection extends ConsumerWidget {
  const _FontSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(appPrefsProvider);
    final notifier = ref.read(appPrefsProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(
            img: 'font', label: context.l10n.settings_font_title),
        const SizedBox(height: _kGapAfterTitle),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: kAppFonts.values.map((f) {
            return _ChoiceChip(
              label: f.label[prefs.uiLang] ?? f.label['en'] ?? f.label['fa'] ?? f.key,
              selected: f.key == prefs.font,
              onTap: () => notifier.setFont(f.key),
            );
          }).toList(),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// Font Size
// ═══════════════════════════════════════════════════════════════════
class _FontSizeSection extends ConsumerWidget {
  const _FontSizeSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(appPrefsProvider);
    final notifier = ref.read(appPrefsProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(label: context.l10n.settings_font_size_title),
        const SizedBox(height: _kGapAfterTitle),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: kAppFontSizes.values.map((s) {
            return _ChoiceChip(
              label: s.label[prefs.uiLang] ?? s.label['en'] ?? s.label['fa'] ?? s.key,
              selected: s.key == prefs.fontSize,
              onTap: () => notifier.setFontSize(s.key),
            );
          }).toList(),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// چیپ انتخاب — Hope: padding 5×12، شعاع ۲۰، فونت ۱۲، انتخاب‌شده = goldSoft
// ═══════════════════════════════════════════════════════════════════
class _ChoiceChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// داخل Expanded: متن وسط‌چین و در صورت طولانی بودن با «…» کوتاه می‌شود.
  final bool expand;
  final double hPad;
  final FontWeight? weight;

  const _ChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.expand = false,
    this.hPad = 12,
    this.weight,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        alignment: expand ? Alignment.center : null,
        padding: EdgeInsets.symmetric(horizontal: expand ? 4 : hPad, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? c.goldSoft : c.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? c.gold : c.cardBorder),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          softWrap: false,
          style: TextStyle(fontSize: 12, color: c.ink, fontWeight: weight),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// Target Text — مقیاس ۷۰..۱۶۰ (گام ۵، دکمه‌ها ±۱۰) و حالت بولد
// ═══════════════════════════════════════════════════════════════════
class _TargetTextSection extends ConsumerWidget {
  const _TargetTextSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textPrefs = ref.watch(textPrefsProvider);
    final notifier = ref.read(textPrefsProvider.notifier);
    final c = context.appColors;
    final L = context.l10n;
    final scale = textPrefs.scale.clamp(70, 160).toInt();

    Widget stepBtn(String t, String tip, VoidCallback onTap) => Tooltip(
          message: tip,
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.surface,
                shape: BoxShape.circle,
                border: Border.all(color: c.cardBorder),
              ),
              child: Text(t,
                  style: TextStyle(
                      color: c.ink, fontSize: 14, fontWeight: FontWeight.w700)),
            ),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(
            img: 'font', label: L.settings_target_font_size),
        const SizedBox(height: _kGapAfterTitle),
        Row(
          children: [
            stepBtn('−', L.settings_decrease,
                () => notifier.setScale((scale - 10).clamp(70, 160))),
            const SizedBox(width: 12),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: c.gold,
                  inactiveTrackColor: c.cardBorder,
                  thumbColor: c.gold,
                  overlayColor: c.gold.withOpacity(0.15),
                  trackHeight: 4,
                  overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                ),
                child: Slider(
                  value: scale.toDouble(),
                  min: 70,
                  max: 160,
                  divisions: 18,
                  onChanged: (v) => notifier.setScale(v.round()),
                ),
              ),
            ),
            const SizedBox(width: 12),
            stepBtn('+', L.settings_increase,
                () => notifier.setScale((scale + 10).clamp(70, 160))),
            const SizedBox(width: 12),
            SizedBox(
              width: 36,
              child: Text(
                '$scale%',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.inkSoft, fontSize: 12),
              ),
            ),
          ],
        ),
        const SizedBox(height: _kGapSection),
        _SectionTitle(label: L.settings_bold_target_title),
        const SizedBox(height: _kGapAfterTitle),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _BoldChip(
              label: L.settings_bold_none,
              value: TargetBoldMode.none,
              current: textPrefs.bold,
              onTap: () => notifier.setBold(TargetBoldMode.none),
            ),
            _BoldChip(
              label: L.settings_bold_original,
              value: TargetBoldMode.text,
              current: textPrefs.bold,
              onTap: () => notifier.setBold(TargetBoldMode.text),
            ),
            _BoldChip(
              label: L.settings_bold_translation,
              value: TargetBoldMode.translation,
              current: textPrefs.bold,
              onTap: () => notifier.setBold(TargetBoldMode.translation),
            ),
            _BoldChip(
              label: L.settings_bold_both,
              value: TargetBoldMode.both,
              current: textPrefs.bold,
              onTap: () => notifier.setBold(TargetBoldMode.both),
            ),
          ],
        ),
        const SizedBox(height: _kGapSection),
        Row(
          children: [
            Expanded(
              child: _SectionTitle(
                  img: 'spacing', label: L.settings_spacing_title),
            ),
            TextButton(
              onPressed: notifier.resetGaps,
              style: TextButton.styleFrom(
                foregroundColor: c.gold,
                visualDensity: VisualDensity.compact,
              ),
              child: Text(L.settings_spacing_reset),
            ),
          ],
        ),
        const SizedBox(height: _kGapAfterTitle),
        _GapSlider(
          label: L.settings_spacing_sentences,
          value: textPrefs.sentenceGap,
          min: TargetTextPrefs.minSentenceGap,
          max: TargetTextPrefs.maxSentenceGap,
          onChanged: notifier.setSentenceGap,
        ),
        const SizedBox(height: 4),
        _GapSlider(
          label: L.settings_spacing_languages,
          value: textPrefs.langGap,
          min: TargetTextPrefs.minLangGap,
          max: TargetTextPrefs.maxLangGap,
          onChanged: notifier.setLangGap,
        ),
      ],
    );
  }
}

/// اسلایدرِ فاصله (۱ واحد = ۱ پیکسل منطقی) با برچسب و مقدار
class _GapSlider extends StatelessWidget {
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  const _GapSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(label,
                  style: TextStyle(
                      color: c.ink, fontSize: 13, fontWeight: FontWeight.w600)),
            ),
            Text('$value',
                style: TextStyle(color: c.inkSoft, fontSize: 12)),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: c.gold,
            inactiveTrackColor: c.cardBorder,
            thumbColor: c.gold,
            overlayColor: c.gold.withOpacity(0.15),
            trackHeight: 4,
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
          ),
          child: Slider(
            value: value.clamp(min, max).toDouble(),
            min: min.toDouble(),
            max: max.toDouble(),
            divisions: max - min,
            onChanged: (v) => onChanged(v.round()),
          ),
        ),
      ],
    );
  }
}

class _BoldChip extends StatelessWidget {
  final String label;
  final TargetBoldMode value;
  final TargetBoldMode current;
  final VoidCallback onTap;

  const _BoldChip({
    required this.label,
    required this.value,
    required this.current,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _ChoiceChip(
      label: label,
      selected: value == current,
      onTap: onTap,
      weight: value == TargetBoldMode.none ? FontWeight.w400 : FontWeight.w700,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// Calendar — padding 5×14
// ═══════════════════════════════════════════════════════════════════
class _CalendarSection extends ConsumerWidget {
  const _CalendarSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current =
        ref.watch(appPrefsProvider.select((p) => p.calendarSystem));
    final notifier = ref.read(appPrefsProvider.notifier);
    final L = context.l10n;
    final labels = <CalendarSystem, String>{
      CalendarSystem.gregorian: L.settings_calendar_gregorian,
      CalendarSystem.jalali: L.settings_calendar_jalali,
      CalendarSystem.both: L.settings_calendar_both,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(img: 'calendar', label: L.settings_calendar_title),
        const SizedBox(height: _kGapAfterTitle),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: labels.entries
              .map((e) => _ChoiceChip(
                    label: e.value,
                    hPad: 14,
                    selected: e.key == current,
                    onTap: () => notifier.setCalendarSystem(e.key),
                  ))
              .toList(),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// Mascot — «نمایش / محو» (padding 6×14، w700) + دکمه‌ی ریست
// (در Hope انتخابِ کاراکتر/لباس/پس‌زمینه/ترتیب تب‌ها با فلگ خاموش است)
// ═══════════════════════════════════════════════════════════════════
class _MascotSection extends ConsumerWidget {
  const _MascotSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(appPrefsProvider.select((p) => p.mascotEnabled));
    final notifier = ref.read(appPrefsProvider.notifier);
    final c = context.appColors;
    final L = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(img: 'mascot', label: L.settings_mascot_walking_title),
        const SizedBox(height: _kGapAfterTitle),
        Row(
          children: [
            _ChoiceChip(
              label: L.settings_mascot_visible_show,
              selected: enabled,
              hPad: 14,
              weight: FontWeight.w700,
              onTap: () => notifier.setMascotEnabled(true),
            ),
            const SizedBox(width: 8),
            _ChoiceChip(
              label: L.settings_mascot_visible_fade,
              selected: !enabled,
              hPad: 14,
              weight: FontWeight.w700,
              onTap: () => notifier.setMascotEnabled(false),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: GestureDetector(
            onTap: () {
              ref.read(mascotPinProvider.notifier).reset();
              ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                SnackBar(content: Text(L.settings_mascot_reset_done)),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.cardBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SetIcon('mascot_reset', size: 26),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      L.settings_mascot_reset_button,
                      style: TextStyle(
                          color: c.ink,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// اندازه‌ی کارت‌های موضوعی (لیستی): ارتفاع، آیکون، نوشته‌ها، نوار پیشرفت و… با هم
// ═══════════════════════════════════════════════════════════════════
class _TopicCardSizeSection extends ConsumerWidget {
  const _TopicCardSizeSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scale =
        ref.watch(appPrefsProvider.select((p) => p.topicCardScale));
    final notifier = ref.read(appPrefsProvider.notifier);
    final c = context.appColors;
    final L = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(
            icon: Icons.view_agenda_outlined,
            label: L.settings_topic_card_size_title),
        const SizedBox(height: _kGapAfterTitle),
        Row(
          children: [
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: c.gold,
                  inactiveTrackColor: c.cardBorder,
                  thumbColor: c.gold,
                  overlayColor: c.gold.withOpacity(0.15),
                  trackHeight: 4,
                  overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                ),
                child: Slider(
                  value: scale.clamp(70, 150).toDouble(),
                  min: 70,
                  max: 150,
                  divisions: 16,
                  onChanged: (v) => notifier.setTopicCardScale(v.round()),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 40,
              child: Text(
                '$scale%',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.inkSoft, fontSize: 12),
              ),
            ),
          ],
        ),
        if (scale != 100) ...[
          const SizedBox(height: 4),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: GestureDetector(
              onTap: () => notifier.setTopicCardScale(100),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.cardBorder),
                ),
                child: Text(
                  L.settings_topic_card_size_reset,
                  style: TextStyle(
                      color: c.ink, fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// Highlight color — پنج رنگ اصلی؛ بقیه‌ی رنگ‌ها از «پالت» (🎨) انتخاب می‌شوند
// ═══════════════════════════════════════════════════════════════════
const List<String> _kHighlightPalette = [
  '#F7E98E', // زرد
  '#F7C48C', // نارنجی
  '#9AD98A', // سبز
  '#A9C7F0', // آبی
  '#F4AAC0', // صورتی
];

Color _hexToColor(String hex) {
  final h = hex.replaceFirst('#', '');
  return Color(int.parse('FF$h', radix: 16));
}

class _HighlightSection extends ConsumerWidget {
  const _HighlightSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    final current =
        ref.watch(appPrefsProvider.select((p) => p.highlightColor));
    final notifier = ref.read(appPrefsProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(
            img: 'highlight', label: context.l10n.settings_highlight_color_title),
        const SizedBox(height: _kGapAfterTitle),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            _Swatch(
              color: Colors.white,
              size: 30,
              selected: current == 'none',
              tooltip: context.l10n.settings_highlight_none,
              onTap: () => notifier.setHighlightColor('none'),
              child: Icon(Icons.close, size: 14, color: c.inkSoft),
            ),
            for (final hex in _kHighlightPalette)
              _Swatch(
                color: _hexToColor(hex),
                size: 30,
                selected: current.toUpperCase() == hex,
                tooltip: hex,
                onTap: () => notifier.setHighlightColor(hex),
              ),
            // رنگِ دلخواهِ قبلی (اگر از پالت پیشرفته انتخاب شده)
            if (current != 'none' &&
                RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(current) &&
                !_kHighlightPalette.contains(current.toUpperCase()))
              _Swatch(
                color: _hexToColor(current),
                size: 30,
                selected: true,
                tooltip: current,
                onTap: () {},
              ),
            // 🎨 پالتِ پیشرفته
            _Swatch(
              color: Colors.white,
              size: 30,
              selected: false,
              tooltip: context.l10n.settings_bubble_color_custom,
              onTap: () async {
                final v = await showColorPaletteDialog(
                  context,
                  initial: current == 'none' ? '#F7E98E' : current,
                  title: context.l10n.settings_highlight_color_title,
                );
                if (v != null) notifier.setHighlightColor(v);
              },
              child: const Icon(Icons.palette_outlined, size: 16),
            ),
          ],
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// Floating bubble — حباب شناور (ذره‌بین / ترجمه‌ی زنده) — فقط اندروید
// چیدمان دقیقاً مثل Hope: عنوان ← سه دکمه‌ی نوع ← رنگ ← ذره‌بین ←
// ترجمه‌ی زنده‌ی صدا (زبان صدا، بسته‌ی آفلاین، حالت آهنگ، نمایش، شروع، یوتیوب)
// ═══════════════════════════════════════════════════════════════════
/// 🔒 «تشخیص خودکارِ زبان» فعلاً در رابط پنهان است (کدش در نیتیو نگه داشته شده: LangDetect.ENABLED).
/// برای فعال‌سازیِ دوباره، هر دو را true کن.
const bool _kAutoLangUi = false;

/// کلیدِ موتورِ تشخیص گفتار: 'offline' (پیش‌فرض) یا 'google'
const String _kSpeechProviderKey = 'phrasebook-speech-provider';

class _FloatingBubbleSection extends ConsumerStatefulWidget {
  const _FloatingBubbleSection();

  @override
  ConsumerState<_FloatingBubbleSection> createState() =>
      _FloatingBubbleSectionState();
}

class _FloatingBubbleSectionState
    extends ConsumerState<_FloatingBubbleSection> {
  static const String _kKindKey = 'phrasebook-bubble-kind';
  static const String _kSrcKey = 'phrasebook-live-src-lang';
  static const String _kSrcMigKey = 'phrasebook-live-src-explicit-v3';
  static const String _kScreenInfoKey = 'phrasebook-screenrec-info-seen';
  static const String _kDispKey = 'phrasebook-live-display-mode';
  static const String _kColorKey = 'phrasebook-bubble-panel-color';

  static const String _defaultColor = '#1C2541';
  static const List<String> _colors = [
    '#1C2541', '#F4E9C6', '#14342B', '#3A1F2B', '#2B2B33', '#2E2352', '#0F3A44',
  ];

  static const List<String> _kinds = ['magnifier', 'live', 'both'];
  static const List<String> _displayModes = ['both', 'translation', 'original'];

  static const Map<String, String> _srcLangs = {
    'en': 'English', 'de': 'Deutsch', 'fr': 'Français', 'es': 'Español',
    'it': 'Italiano', 'tr': 'Türkçe', 'ar': 'العربية', 'ru': 'Русский',
    'ja': '日本語', 'ko': '한국어', 'zh': '中文', 'hi': 'हिन्दी',
    'pt': 'Português', 'nl': 'Nederlands', 'ur': 'اردو', 'fa': 'فارسی',
  };

  late String _kind;
  late String _src;
  bool _auto = false; // ✅ تیکِ «تشخیص خودکار»؛ زبانِ لیست (_src) سر جایش می‌ماند
  static const String _kAutoKey = 'phrasebook-live-src-auto';

  /// زبانی که واقعاً به STT می‌رسد
  String get _effSrc => _auto ? 'auto' : _src;
  late String _disp;
  late String _color;
  bool _busy = false;
  int _packEpoch = 0;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    final sp = ref.read(sharedPrefsProvider);
    final kind = sp.getString(_kKindKey);
    var src = sp.getString(_kSrcKey);
    // 🌐 مثل Hope: «زبان صدا» پیش‌فرض یک زبانِ صریح است (en). «auto» موتورِ Whisper لازم دارد و کندتر/نادرست‌تر است؛
    //    پس مقدارِ «auto»ِ ذخیره‌شده‌ی نسخه‌های قبلی یک‌بار به «en» برمی‌گردد (بعد از آن کاربر خودش می‌تواند auto بگذارد).
    if (sp.getBool(_kSrcMigKey) != true) {
      sp.setBool(_kSrcMigKey, true);
      if (src == null || src == 'auto') {
        src = 'en';
        sp.setString(_kSrcKey, 'en');
      }
    }
    // 🔒 تشخیصِ خودکار خاموش است: هر «auto»ِ ذخیره‌شده به «en» برمی‌گردد.
    if (!_kAutoLangUi && src == 'auto') {
      src = 'en';
      sp.setString(_kSrcKey, 'en');
    }
    _auto = sp.getBool(_kAutoKey) == true;
    final disp = sp.getString(_kDispKey);
    final color = sp.getString(_kColorKey);
    _kind = _kinds.contains(kind) ? kind! : 'both';
    _src = ((_kAutoLangUi && src == 'auto') || _srcLangs.containsKey(src))
        ? src!
        : 'en';
    _disp = _displayModes.contains(disp) ? disp! : 'both';
    _color = (color != null && RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(color))
        ? color.toUpperCase()
        : _defaultColor;
  }

  Future<void> _toggleAuto() async {
    final v = !_auto;
    setState(() {
      _auto = v;
      _packEpoch++;
    });
    await ref.read(sharedPrefsProvider).setBool(_kAutoKey, v);
    Future<void>.microtask(() => ref.read(nativeSyncProvider).pushLangs());
  }

  Future<void> _save(String key, String value) async {
    await ref.read(sharedPrefsProvider).setString(key, value);
  }

  String _kindLabel(AppLocalizations L, String k) {
    switch (k) {
      case 'magnifier':
        return L.settings_bubble_kind_magnifier;
      case 'live':
        return L.settings_bubble_kind_live;
      default:
        return L.settings_bubble_kind_both;
    }
  }

  Map<String, String> _displayMap(AppLocalizations L) => {
        'both': L.settings_display_both,
        'translation': L.settings_display_translation_only,
        'original': L.settings_display_original_only,
      };

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 3)),
    );
  }

  /// رنگ/حالت نمایش را (اگر سمت نیتیو پشتیبانی کند) به حباب می‌فرستد.
  Future<void> _pushOptions() =>
      LinLearnBridge.setBubbleOptions(panelColor: _color, displayMode: _disp);

  void _setColor(String hex) {
    final v = hex.toUpperCase();
    setState(() => _color = v);
    _save(_kColorKey, v);
    _pushOptions();
  }

  Future<void> _pickCustomColor() async {
    final v = await showColorPaletteDialog(
      context,
      initial: _color,
      title: context.l10n.settings_bubble_color_title,
    );
    if (v != null) _setColor(v);
  }

  /// یک‌بار توضیح ← صفحه‌ی تنظیمات ← با برگشت، خودکار ادامه می‌دهد (بدونِ «دوباره امتحان کن»).
  Future<bool> _ensureOverlay() async {
    if (await LinLearnBridge.canDrawOverlays()) return true;
    if (!mounted) return false;
    final ml = MaterialLocalizations.of(context);
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => _dirDialog(ctx, AlertDialog(
        title: Text(context.l10n.st_overlay_title),
        content: Text(context.l10n.st_overlay_body),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ml.cancelButtonLabel)),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(ml.continueButtonLabel)),
        ],
      )),
    );
    if (go != true) return false;
    await LinLearnBridge.requestOverlayPermission();
    for (var i = 0; i < 90 && mounted; i++) {
      await Future.delayed(const Duration(milliseconds: 700));
      if (await LinLearnBridge.canDrawOverlays()) return true;
    }
    return false;
  }

  /// توضیحِ شفافِ «ضبط صفحه» (MediaProjection) پیش از اولین ذره‌بین / ترجمه‌ی زنده؛ فقط یک‌بار.
  Future<bool> _ensureScreenRecordInfo() async {
    final sp = ref.read(sharedPrefsProvider);
    if (sp.getBool(_kScreenInfoKey) == true) return true;
    if (!mounted) return false;
    final ml = MaterialLocalizations.of(context);
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => _dirDialog(ctx, AlertDialog(
        title: Text(context.l10n.st_screenrec_title),
        content: SingleChildScrollView(
            child: Text(context.l10n.st_screenrec_body)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ml.cancelButtonLabel)),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(ml.continueButtonLabel)),
        ],
      )),
    );
    if (go != true) return false;
    await sp.setBool(_kScreenInfoKey, true);
    return true;
  }

  Future<void> _toggleBubble() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final notifier = ref.read(bubbleProvider.notifier);
      if (ref.read(bubbleProvider).running) {
        await notifier.stop();
      } else {
        if (!await _ensureOverlay()) return;
        if (_kind != 'live' && !await _ensureScreenRecordInfo()) return;
        await ref.read(nativeSyncProvider).pushLangs();
        await _pushOptions();
        await notifier.start(mode: _kind == 'live' ? 'translator' : _kind);
      }
    } catch (e) {
      _toast(context.l10n.st_error('$e'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleLive() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final notifier = ref.read(liveTranslatorProvider.notifier);
      if (ref.read(liveTranslatorProvider)) {
        await notifier.stop();
      } else {
        if (!await _ensureOverlay()) return;
        if (!await _ensureScreenRecordInfo()) return;
        // ترجمه‌ی زنده فقط آفلاین کار می‌کند: بسته‌ی زبانِ صدا باید روی گوشی باشد.
        if (!await _ensureSpeechPack(
            afterDownload: context.l10n.st_live_download_started)) {
          return;
        }
        await ref.read(nativeSyncProvider).pushLangs();
        await _pushOptions();
        await notifier.start(
          sourceLang: _src,
          targetLang: ref.read(appPrefsProvider).uiLang,
        );
        await _maybeStartMagnifier();
      }
    } catch (e) {
      _toast(context.l10n.st_error('$e'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// مثل ensureOfflineSpeechModel در Hope: اگر بسته‌ی آفلاینِ «زبان صدا» دانلود نشده، یک‌بار می‌پرسد و
  /// دانلود را شروع می‌کند. true = می‌شود ادامه داد، false = اول باید بسته دانلود شود.
  Future<bool> _ensureSpeechPack({required String afterDownload}) async {
    // موتورِ Google انتخاب شده: بسته‌ی آفلاین شرطِ شروع نیست (فقط پشتیبان است)
    if (ref.read(sharedPrefsProvider).getString(_kSpeechProviderKey) == 'google' &&
        !_auto) {
      return true;
    }
    // فرانسوی/آلمانی/اسپانیایی: اگر کاربر موتورِ «سرعت بالا» را انتخاب کرده، بسته‌ی همان زبان لازم است
    String? packKind;
    if (!_auto && kDedicatedPackLangs.contains(_src)) {
      packKind = 'speech';
    } else if (!_auto &&
        kLatinPackLangs.contains(_src) &&
        await LinLearnBridge.latinAsrEngine() == 'vosk') {
      packKind = 'vosk';
    }
    // زبان‌های بدونِ بسته‌ی اختصاصی (و «خودکار») از بسته‌ی چندزبانه استفاده می‌کنند (هر کیفیتی کافی است)
    if (packKind == null) {
      return _ensureAutoPack(
          afterDownload: afterDownload,
          langName: _auto ? null : _srcLangs[_src]);
    }
    final pack = await LinLearnBridge.packStatus(packKind, _src);
    if (pack == null || pack['downloaded'] == true) return true;
    if (!mounted) return false;
    if (pack['downloading'] == true) {
      _toast(_packPreparingMsg(context));
      return false;
    }
    // ⬇️ بدونِ دیالوگ: بی‌صدا شروع می‌شود و فقط پیامِ «در حال آماده‌سازی» نشان داده می‌شود
    await LinLearnBridge.packDownload(packKind, _src);
    if (mounted) {
      _toast(_packPreparingMsg(context));
      setState(() => _packEpoch++);
    }
    return false;
  }

  /// حالتِ «تشخیص خودکار»: اگر هیچ مدلِ Whisper روی گوشی نیست یک‌بار می‌پرسد و «base» را دانلود می‌کند.
  Future<bool> _ensureAutoPack(
      {required String afterDownload, String? langName}) async {
    Map<String, dynamic>? baseSt;
    for (final id in const ['base', 'small', 'tiny']) {
      final st = await LinLearnBridge.packStatus('song', id);
      if (st == null) return true; // پشتیبانی نمی‌شود/خطا: مانعِ شروع نشو
      if (st['downloaded'] == true) return true;
      if (id == 'base') baseSt = st;
      if (st['downloading'] == true) {
        if (mounted) _toast(_packPreparingMsg(context));
        return false;
      }
    }
    if (baseSt == null || !mounted) return false;
    await LinLearnBridge.packDownload('song', 'base');
    if (mounted) {
      _toast(_packPreparingMsg(context));
      setState(() => _packEpoch++);
    }
    return false;
  }

  /// زیرنویس زنده‌ی یوتیوب برای تشخیصِ ویدیوی در حال پخش و زمانِ پخش، «دسترسی به اعلان‌ها» می‌خواهد
  /// (دقیقاً مثل Hope: ytCheckAccess ← ytRequestAccess + پیام). با برگشت از تنظیمات خودکار ادامه می‌دهد.
  Future<bool> _ensureNotificationAccess() async {
    if (await LinLearnBridge.ytCheckAccess()) return true;
    if (!mounted) return false;
    final ml = MaterialLocalizations.of(context);
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => _dirDialog(ctx, AlertDialog(
        title: Text(context.l10n.st_notif_title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.l10n.st_notif_trust),
              const SizedBox(height: 10),
              Text(context.l10n.settings_notification_access_needed),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ml.cancelButtonLabel)),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(ml.continueButtonLabel)),
        ],
      )),
    );
    if (go != true) return false;
    await LinLearnBridge.ytRequestAccess();
    for (var i = 0; i < 90 && mounted; i++) {
      await Future.delayed(const Duration(milliseconds: 700));
      if (await LinLearnBridge.ytCheckAccess()) return true;
    }
    return false;
  }

  /// وقتی نوعِ حباب «هر دو» است، با شروعِ ترجمه‌ی زنده / زیرنویس یوتیوب، ذره‌بین هم خودکار روشن می‌شود.
  /// (اگر ذره‌بین از قبل روشن باشد، اندروید فقط آن را نگه می‌دارد.) خطا یا نپذیرفتنِ مجوز مانعِ ترجمه نمی‌شود.
  Future<void> _maybeStartMagnifier() async {
    if (_kind != 'both') return;
    try {
      if (!await _ensureScreenRecordInfo()) return;
      await LinLearnBridge.startBubble(mode: 'magnifier');
      await ref.read(bubbleProvider.notifier).syncFromNative();
    } catch (_) {}
  }

  /// ▶ زیرنویس زنده‌ی یوتیوب: مجوزِ نمایش روی برنامه‌ها ← دسترسی به اعلان‌ها ← حباب ← ytSetEnabled.
  /// زیرنویسِ یوتیوب به بسته‌ی تشخیصِ گفتار (STT) نیازی ندارد؛ پس هیچ پرسش/دانلودی جلوی آن گرفته نمی‌شود
  /// و دانلودِ بسته‌ها (در تنظیمات) هم‌زمان با پخشِ یوتیوب آزادانه ادامه دارد.
  /// بعد از اولین بار، با باز بودنِ حباب هر ویدیوی یوتیوب خودکار شناسایی و زیرنویسش باز می‌شود.
  Future<void> _startYoutube() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (!await _ensureOverlay()) return;
      if (!await _ensureNotificationAccess()) return;
      await ref.read(nativeSyncProvider).pushLangs();
      await _pushOptions();
      if (!ref.read(bubbleProvider).running) {
        // زیرنویسِ یوتیوب «ترجمه‌ی زنده» حساب نمی‌شود (سقفِ جدا دارد، سمتِ سرور)
        await ref
            .read(bubbleProvider.notifier)
            .start(mode: 'translator', countLive: false);
      }
      await _pushOptions();
      await LinLearnBridge.ytSetEnabled(true);
      await _maybeStartMagnifier();
    } catch (e) {
      _toast(context.l10n.st_error('$e'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final L = context.l10n;
    final bubbleRunning = ref.watch(bubbleProvider.select((s) => s.running));
    final liveRunning = ref.watch(liveTranslatorProvider);
    final showMagnifier = _kind != 'live';
    final showLive = _kind != 'magnifier';
    final note = TextStyle(color: c.inkSoft, fontSize: 11.5, height: 1.7);
    final small = TextStyle(
        color: c.inkSoft, fontSize: 12, fontWeight: FontWeight.w700);

    // کادر: border 1، شعاع ۱۶، padding 12/12/12/4، پس‌زمینه‌ی سفیدِ ۴۵٪
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      decoration: BoxDecoration(
        color: c.surface.withOpacity(0.45),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.cardBorder),
      ),
      child: !_isAndroid
          ? Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                L.settings_android_only,
                style: TextStyle(color: c.inkSoft, fontSize: 12.5),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      const SetIcon('bubble_buttons', size: 28),
                      const SizedBox(width: 8),
                      Flexible(
                  child: Text(
                    L.settings_floating_title,
                    style: TextStyle(
                        color: c.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w800),
                  ),
                      ),
                    ],
                  ),
                ),
                // سه دکمه‌ی نوع: grid ۳ ستون، gap 6، padding 7×4
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      for (var i = 0; i < _kinds.length; i++) ...[
                        if (i > 0) const SizedBox(width: 6),
                        Expanded(
                          child: _KindChip(
                            label: _kindLabel(L, _kinds[i]),
                            selected: _kind == _kinds[i],
                            onTap: () {
                              setState(() => _kind = _kinds[i]);
                              _save(_kKindKey, _kinds[i]);
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                // رنگ کادر حباب
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('🎨 ${L.settings_bubble_color_title}',
                      style: small),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final hex in _colors)
                        GestureDetector(
                          onTap: () => _setColor(hex),
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: _hexToColor(hex),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _color == hex ? c.gold : c.cardBorder,
                                width: 2,
                              ),
                              boxShadow: _color == hex
                                  ? [
                                      BoxShadow(
                                          color: c.goldSoft, spreadRadius: 2),
                                    ]
                                  : null,
                            ),
                          ),
                        ),
                      GestureDetector(
                        onTap: _pickCustomColor,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 34,
                              height: 30,
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: c.surface,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: c.cardBorder),
                              ),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: _hexToColor(_color),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(L.settings_bubble_color_custom,
                                style: TextStyle(
                                    color: c.inkSoft, fontSize: 11.5)),
                          ],
                        ),
                      ),
                      if (_color.toUpperCase() != _defaultColor)
                        GestureDetector(
                          onTap: () => _setColor(_defaultColor),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: c.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: c.cardBorder),
                            ),
                            child: Text(
                              L.settings_bubble_color_reset,
                              style: TextStyle(
                                  color: c.ink,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                // دکمه‌های شروع — درست زیر رنگ (مثل Hope)، نه ته کادر
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (showMagnifier) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            '🔍 ${L.settings_magnifier_title}',
                            style: TextStyle(
                                color: c.ink,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800),
                          ),
                        ),
                        _BubbleButton(
                          emoji: '🔍',
                          label: bubbleRunning
                              ? L.settings_magnifier_stop
                              : L.settings_magnifier_start,
                          busy: _busy,
                          onTap: _toggleBubble,
                        ),
                      ],
                      if (showLive) ...[
                        _BubbleButton(
                          img: 'live_translate',
                          emoji: '🎙',
                          label: liveRunning
                              ? L.settings_stop
                              : L.settings_live_audio_start,
                          busy: _busy,
                          onTap: _toggleLive,
                        ),
                        _BubbleButton(
                          img: 'yt_subtitles',
                          emoji: '▶️',
                          label: L.settings_youtube_start,
                          busy: _busy,
                          onTap: _startYoutube,
                        ),
                        // «نمایش: متن اصلی + ترجمه‌ها» درست زیرِ دکمه‌ی زیرنویس یوتیوب
                        _LabeledDrop(
                          label: L.settings_display_mode_label,
                          value: _disp,
                          items: _displayMap(L),
                          onChanged: (v) {
                            setState(() => _disp = v);
                            _save(_kDispKey, v);
                            _pushOptions();
                          },
                        ),
                      ],
                    ],
                  ),
                ),
                if (showLive) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 8),
                    child: Text('🎙 ${L.settings_live_audio_title}',
                        style: small),
                  ),
                  Opacity(
                    opacity: _auto ? 0.45 : 1,
                    child: IgnorePointer(
                      ignoring: _auto,
                      child: _LabeledDrop(
                        label: L.settings_audio_language,
                        value: _src,
                        items: <String, String>{
                          if (_kAutoLangUi) 'auto': L.settings_lang_auto,
                          ..._srcLangs,
                        },
                        onChanged: (v) {
                          setState(() => _src = v);
                          _save(_kSrcKey, v);
                          // مثل Hope: به حبابِ در حال اجرا هم خبر بده (setLanguages)
                          Future<void>.microtask(
                              () => ref.read(nativeSyncProvider).pushLangs());
                        },
                      ),
                    ),
                  ),
                  // ✅ تشخیص خودکارِ زبان: تیک (نه آیتمِ لیست)
                  InkWell(
                    onTap: _toggleAuto,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 24,
                            height: 24,
                            child: Checkbox(
                              value: _auto,
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              activeColor: context.appColors.gold,
                              onChanged: (_) => _toggleAuto(),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              L.settings_lang_auto.replaceFirst('🌐 ', ''),
                              style: TextStyle(
                                  color: context.appColors.inkSoft,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  _SpeechEngineSection(
                    offlinePack: LangPackTile(
                      key: ValueKey('speech-$_effSrc-$_packEpoch'),
                      lang: _effSrc,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(L.settings_live_audio_description, style: note),
                  ),
                ],
                // داکِ ابزارها (لبه‌ی راست): نمایش/پنهان
                const FeatureDockToggleRow(),
              ],
            ),
    );
  }
}

/// دکمه‌ی نوع حباب (ذره‌بین / ترجمه / هر دو): padding 7×4، شعاع ۲۰، فونت ۱۲/w700.
class _KindChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _KindChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? c.goldSoft : c.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? c.gold : c.cardBorder),
        ),
        child: Text(
          label,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              color: c.ink, fontSize: 12, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _BubbleButton extends StatelessWidget {
  final String label;
  final String? emoji;
  final String? img; // 🖼 آیکون تصویری (set_<img>.webp)
  final bool busy;
  final VoidCallback onTap;

  const _BubbleButton({
    required this.label,
    required this.busy,
    required this.onTap,
    this.emoji,
    this.img,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: busy ? null : onTap,
        child: Opacity(
          opacity: busy ? 0.6 : 1,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: c.goldSoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: c.gold),
            ),
            child: Row(
              children: [
                if (img != null) ...[
                  SetIcon(img!, size: 28),
                  const SizedBox(width: 8),
                ] else if (emoji != null) ...[
                  Text(emoji!, style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: c.ink,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// دکمه‌ی ساده با کادر (بدون رنگ طلایی) — مثل «دانلودِ همه‌ی صداها».
class _PlainButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final String? img; // 🖼 آیکون تصویری (set_<img>.webp)

  const _PlainButton({required this.label, required this.onTap, this.img});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: c.cardBorder),
        ),
        child: img == null
            ? Text(
                label,
                style: TextStyle(
                  color: c.ink,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              )
            : Row(
                children: [
                  SetIcon(img!, size: 28),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        color: c.ink,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// منوی کشویی کوچک Hope: فونت ۱۲٫۵، padding 6×8، شعاع ۱۰.
class _DropBox extends StatelessWidget {
  final String value;
  final Map<String, String> items;
  final ValueChanged<String> onChanged;

  const _DropBox({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.cardBorder),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: items.containsKey(value) ? value : null,
          isExpanded: true,
          isDense: true,
          icon: Icon(Icons.keyboard_arrow_down, size: 18, color: c.inkSoft),
          dropdownColor: c.surface,
          style: TextStyle(color: c.ink, fontSize: 12.5),
          items: items.entries
              .map((e) => DropdownMenuItem(
                    value: e.key,
                    child: Text(e.value, overflow: TextOverflow.ellipsis),
                  ))
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}

/// «برچسب + لیست کشویی» در یک ردیف (زبان صدا، کیفیت، نمایش) — برچسب ۱۲/w700/inkSoft.
class _LabeledDrop extends StatelessWidget {
  final String label;
  final String value;
  final Map<String, String> items;
  final ValueChanged<String> onChanged;

  const _LabeledDrop({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Text(label,
              style: TextStyle(
                  color: c.inkSoft, fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(width: 8),
          Expanded(
            child: _DropBox(value: value, items: items, onChanged: onChanged),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// موتورِ تشخیص گفتارِ ترجمه‌ی زنده — یک کارتِ جمع‌وجور:
//   [ آفلاین | Google ] ← یک خط توضیح ← (فقط آفلاین) بسته‌ی زبان + «تنظیمات پیشرفته».
// مدل‌ها و حالتِ آهنگ داخلِ یک برگه‌ی پایین‌کشو هستند تا صفحه شلوغ نشود.
// Google = SpeechRecognizerِ خودِ اندروید (اینترنت + اندروید ۱۳+)؛ اگر کار نکند خودکار آفلاین می‌شود.
// ═══════════════════════════════════════════════════════════════════
class _SpeechEngineSection extends ConsumerStatefulWidget {
  /// کاشیِ بسته‌ی زبانِ صدا (فقط در حالتِ آفلاین نشان داده می‌شود)
  final Widget offlinePack;
  const _SpeechEngineSection({required this.offlinePack});

  @override
  ConsumerState<_SpeechEngineSection> createState() =>
      _SpeechEngineSectionState();
}

class _SpeechEngineSectionState extends ConsumerState<_SpeechEngineSection> {
  late String _provider;
  bool _supported = true; // اندروید ۱۳+
  bool _available = true; // سرویسِ تشخیص گفتارِ گوگل روی گوشی

  bool get _googleOk => _supported && _available;

  @override
  void initState() {
    super.initState();
    final v = ref.read(sharedPrefsProvider).getString(_kSpeechProviderKey);
    _provider = v == 'google' ? 'google' : 'offline';
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    final st = await LinLearnBridge.speechProviderStatus();
    if (!mounted || st == null) return;
    setState(() {
      _supported = st['googleSupported'] != false;
      _available = st['googleAvailable'] != false;
      final p = st['provider'];
      if (p == 'google' || p == 'offline') _provider = p as String;
    });
    ref.read(sharedPrefsProvider).setString(_kSpeechProviderKey, _provider);
  }

  Future<void> _set(String v) async {
    if (v == _provider) return;
    if (v == 'google' && !_googleOk) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.settings_stt_google_unavailable)),
      );
      return;
    }
    setState(() => _provider = v);
    await ref.read(sharedPrefsProvider).setString(_kSpeechProviderKey, v);
    await LinLearnBridge.speechProviderSet(v);
  }

  Widget _segment(String id, String title, String caption,
      {bool enabled = true}) {
    final c = context.appColors;
    final sel = _provider == id;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _set(id),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: sel ? c.gold : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Opacity(
            opacity: enabled ? 1 : 0.5,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title,
                    style: TextStyle(
                        color: c.ink,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 1),
                Text(caption,
                    style: TextStyle(
                        color: sel ? c.ink.withOpacity(0.75) : c.inkSoft,
                        fontSize: 10.5)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _advancedRow() {
    final c = context.appColors;
    final L = context.l10n;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => OfflinePacksSheet.show(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        child: Row(
          children: [
            const SetIcon('offline_packs', size: 30),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(L.packs_hub_title,
                      style: TextStyle(
                          color: c.ink,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700)),
                  Text(L.packs_hub_sub,
                      style: TextStyle(color: c.inkSoft, fontSize: 11)),
                ],
              ),
            ),
            Icon(
              rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
              size: 20,
              color: c.inkSoft,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAndroidApp) return const SizedBox.shrink();
    final c = context.appColors;
    final L = context.l10n;
    final google = _provider == 'google';
    final warn = !_supported
        ? L.settings_stt_google_needs_13
        : (!_available ? L.settings_stt_google_missing : null);
    final hintStyle = TextStyle(color: c.inkSoft, fontSize: 11.5, height: 1.6);
    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.surface.withOpacity(0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SetIcon('stt_engine', size: 28),
              const SizedBox(width: 8),
              Flexible(
                child: Text(L.settings_stt_title,
                    style: TextStyle(
                        color: c.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: c.cardBorder.withOpacity(0.35),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                _segment('offline', L.settings_stt_seg_offline,
                    L.settings_stt_badge_offline),
                const SizedBox(width: 3),
                _segment('google', L.settings_stt_seg_google,
                    L.settings_stt_badge_online,
                    enabled: _googleOk),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(google ? L.settings_stt_google_hint : L.settings_stt_offline_hint,
              style: hintStyle),
          if (warn != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('⚠️ $warn',
                  style: hintStyle.copyWith(fontWeight: FontWeight.w600)),
            ),
          if (!google) ...[
            widget.offlinePack,
            const Divider(height: 14),
            _advancedRow(),
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// صدای خوانش / صدای آفلاین باکیفیت / همگام‌سازی متن و صوت — معادل Hope
// پیش‌فرض: صدای خودِ گوشی. بسته‌های باکیفیت فقط با دکمه‌ی خودِ کاربر دانلود
// می‌شوند (هیچ دانلود خودکاری وجود ندارد).
// ═══════════════════════════════════════════════════════════════════
/// پیامِ دوستانه وقتی مدلِ تشخیص گفتار هنوز در حال آماده‌سازیِ خودکار است (بدونِ اشاره به «دانلود»).
String _packPreparingMsg(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'fa'
        ? 'دستیار تشخیص گفتار در حال آماده‌سازیِ نهایی است ✨ چند دقیقه‌ی دیگه دوباره امتحان کن.'
        : 'Speech recognition is getting ready ✨ Please try again in a few minutes.';

bool get _isAndroidApp =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

/// انتخابِ موتورِ صدا ('model' = صدای اپ، 'phone' = صدای گوشی) — بین
/// «انتخابگر» و «لیستِ دانلود/راهنما» مشترک است تا با هر تغییر بلافاصله عوض شوند.
final _voiceEnginePrefProvider = StateProvider<String>((ref) =>
    ref.read(sharedPrefsProvider).getString('voiceEnginePref') == 'phone'
        ? 'phone'
        : 'model');

class _VoiceEngineSection extends ConsumerStatefulWidget {
  const _VoiceEngineSection();

  @override
  ConsumerState<_VoiceEngineSection> createState() =>
      _VoiceEngineSectionState();
}

class _VoiceEngineSectionState extends ConsumerState<_VoiceEngineSection> {
  static const String _key = 'voiceEnginePref';
  // پیش‌فرض = صدای اپ (در صورت دانلود بودن مدل)؛ فقط اگر کاربر خودش «صدای گوشی» را زده باشد 'phone' است.
  String get _pref => ref.watch(_voiceEnginePrefProvider);

  void _set(String v) {
    ref.read(_voiceEnginePrefProvider.notifier).state = v;
    ref.read(sharedPrefsProvider).setString(_key, v);
  }

  Widget _option(BuildContext context, String label, bool selected,
      VoidCallback onTap) {
    final c = context.appColors;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? c.gold : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: c.cardBorder),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: c.ink,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAndroidApp) return const SizedBox.shrink();
    final c = context.appColors;
    final L = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(img: 'tts_voice', label: L.settings_voice_engine_title),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _option(context, L.settings_voice_engine_app,
                    _pref == 'model', () => _set('model')),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _option(context, L.settings_voice_engine_phone,
                    _pref == 'phone', () => _set('phone')),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            L.settings_voice_engine_hint,
            style: TextStyle(color: c.inkSoft, fontSize: 11, height: 1.6),
          ),
        ],
      ),
    );
  }
}

/// وقتی «صدای گوشی» انتخاب است: به‌جای لیستِ دانلود، راهنمای نصبِ صداها از تنظیماتِ گوشی.
class _PhoneVoiceGuide extends StatelessWidget {
  const _PhoneVoiceGuide();

  @override
  Widget build(BuildContext context) {
    if (!_isAndroidApp) return const SizedBox.shrink();
    final c = context.appColors;
    final L = context.l10n;
    final fa = Localizations.localeOf(context).languageCode == 'fa';
    final steps = fa
        ? 'تنظیمات گوشی ⟵ زبان و ورودی ⟵ تبدیل متن به گفتار ⟵ موتور گوگل ⟵ نصب داده‌ی صوتی زبان‌ها'
        : 'Phone Settings ⟶ Language & input ⟶ Text-to-speech output ⟶ Google engine ⟶ Install voice data';
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: c.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '📲 ${L.settings_voice_install_packs}',
              style: TextStyle(
                  color: c.ink, fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              L.settings_voice_install_packs_hint,
              style: TextStyle(color: c.inkSoft, fontSize: 11, height: 1.6),
            ),
            const SizedBox(height: 6),
            Text(
              steps,
              style: TextStyle(
                  color: c.ink,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  height: 1.7),
            ),
          ],
        ),
      ),
    );
  }
}

class _OfflineTtsSection extends StatefulWidget {
  const _OfflineTtsSection();

  @override
  State<_OfflineTtsSection> createState() => _OfflineTtsSectionState();
}

class _OfflineTtsSectionState extends State<_OfflineTtsSection> {
  /// زبان‌هایی که بسته‌ی صدای آفلاین دارند (ترتیب مثل Hope).
  static const List<String> _downloadable = [
    'en', 'es', 'de', 'fa', 'fr', 'it', 'hi', 'tr', 'ar', 'zh', 'ko', 'ja',
    'pt', 'da', 'ckb',
  ];
  static const List<String> _extraDownloadable = ['ru'];
  static const List<String> _phoneOnly = <String>[];

  bool _allRunning = false;
  bool _allCancel = false;
  String? _current;
  int _epoch = 0;
  bool _expanded = false; // لیستِ زبان‌ها: جمع (پیش‌فرض) / باز

  List<String> get _all => [
        ..._downloadable,
        ..._phoneOnly,
        ..._extraDownloadable,
      ];

  List<String> get _toDownload => [..._downloadable, ..._extraDownloadable];

  String _label(BuildContext context, String code) {
    final fa = Localizations.localeOf(context).languageCode == 'fa';
    for (final l in kSupportedLanguages) {
      if (l.code == code) return fa ? l.faLabel : l.enLabel;
    }
    return code.toUpperCase();
  }

  void _toast(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  /// فقط با دکمه‌ی خودِ کاربر: بسته‌ها یکی‌یکی دانلود می‌شوند.
  Future<void> _downloadAll() async {
    if (_allRunning) {
      _allCancel = true;
      final cur = _current;
      if (cur != null) await LinLearnBridge.packCancel('tts', cur);
      return;
    }
    setState(() {
      _allRunning = true;
      _allCancel = false;
    });
    try {
      for (final code in _toDownload) {
        if (_allCancel || !mounted) break;
        final st = await LinLearnBridge.packStatus('tts', code);
        if (st == null) {
          _toast(context.l10n.st_download_failed);
          break;
        }
        if (st['downloaded'] == true) continue;
        _current = code;
        final ok = await LinLearnBridge.packDownload('tts', code);
        if (!ok) {
          _toast(context.l10n.st_download_failed);
          break;
        }
        if (mounted) setState(() => _epoch++);
        while (mounted && !_allCancel) {
          await Future<void>.delayed(const Duration(seconds: 2));
          final s = await LinLearnBridge.packStatus('tts', code);
          if (s == null || s['downloading'] != true) break;
        }
      }
    } finally {
      _current = null;
      if (mounted) {
        setState(() {
          _allRunning = false;
          _epoch++;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAndroidApp) return const SizedBox.shrink();
    final L = context.l10n;
    final n = '${_toDownload.length}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PlainButton(
            img: 'download_voices',
            label: _allRunning
                ? '⏹ ${L.settings_tts_stop_all(n)}'
                : L.settings_tts_download_all(n),
            onTap: _downloadAll,
          ),
          // هدرِ کرکره‌ای: بزن تا لیستِ دانلودِ زبان‌ها باز/جمع شود
          Builder(builder: (context) {
            final c = context.appColors;
            final fa = Localizations.localeOf(context).languageCode == 'fa';
            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        fa ? 'لیست زبان‌ها' : 'Language list',
                        style: TextStyle(
                            color: c.ink,
                            fontSize: 13,
                            fontWeight: FontWeight.w700),
                      ),
                    ),
                    AnimatedRotation(
                      turns: _expanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(Icons.keyboard_arrow_down,
                          size: 22, color: c.inkSoft),
                    ),
                  ],
                ),
              ),
            );
          }),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: _expanded
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final code in _all)
                        TtsPackRow(
                          key: ValueKey('tts-$code-$_epoch'),
                          code: code,
                          label: _label(context, code),
                          phoneOnly: _phoneOnly.contains(code),
                        ),
                    ],
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

/// 🌐 خواندنِ ترجمه‌ها هنگامِ پخش در پس‌زمینه (فقط ترجمه‌هایی که قبلاً آماده شده‌اند)
class _ReadTransBgSection extends ConsumerStatefulWidget {
  const _ReadTransBgSection();

  @override
  ConsumerState<_ReadTransBgSection> createState() =>
      _ReadTransBgSectionState();
}

class _ReadTransBgSectionState extends ConsumerState<_ReadTransBgSection> {
  static const String _key = 'zflut-read-trans-bg';
  late bool _on;

  @override
  void initState() {
    super.initState();
    _on = ref.read(sharedPrefsProvider).getBool(_key) ?? true;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final fa = Localizations.localeOf(context).languageCode == 'fa';
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '🌐 ${fa ? 'خواندن ترجمه‌ها در پس‌زمینه' : 'Read translations in background'}',
                  style: TextStyle(
                      color: c.ink, fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                Text(
                  fa
                      ? 'هنگام پخش با اپ بسته/قفل‌شده و در حبابِ شناور/ذره‌بین، بعد از هر جمله ترجمه‌ی همه‌ی زبان‌هایی که انتخاب کرده‌ای (مبدأ و مقصدها) به‌ترتیب خوانده می‌شود (فقط اگر ترجمه شده باشد).'
                      : 'When playing in the background or from the floating bubble/magnifier, each line\'s translations in all your selected languages are read in order (only if already translated).',
                  style: TextStyle(color: c.inkSoft, fontSize: 11, height: 1.6),
                ),
              ],
            ),
          ),
          Switch(
            value: _on,
            activeColor: c.gold,
            onChanged: (v) {
              setState(() => _on = v);
              ref.read(sharedPrefsProvider).setBool(_key, v);
            },
          ),
        ],
      ),
        ],
      ),
    );
  }
}

/// 🌐 خواندنِ ترجمه‌ها وقتی داخلِ خودِ اپ هستی — همه‌ی زبان‌های انتخاب‌شده (مبدأ + مقصدها)
class _ReadTransFgSection extends ConsumerStatefulWidget {
  const _ReadTransFgSection();

  @override
  ConsumerState<_ReadTransFgSection> createState() =>
      _ReadTransFgSectionState();
}

class _ReadTransFgSectionState extends ConsumerState<_ReadTransFgSection> {
  static const String _key = 'zflut-read-trans-fg';
  static const String _keyEx = 'zflut-read-examples';
  static const String _keyExTr = 'zflut-read-example-trans';
  late bool _on;
  late bool _ex;
  late bool _exTr;

  // متن‌ها: fa / en / de / es / fr / ar (زبان‌های اپ)؛ زبانِ ناموجود ← انگلیسی
  static const Map<String, Map<String, String>> _t = {
    'exTitle': {
      'fa': 'خواندن مثال‌ها',
      'en': 'Read examples',
      'de': 'Beispiele vorlesen',
      'es': 'Leer los ejemplos',
      'fr': 'Lire les exemples',
      'ar': 'قراءة الأمثلة',
    },
    'exHint': {
      'fa': 'جمله‌های مثال‌ساز',
      'en': 'Sentences from the example maker',
      'de': 'Sätze aus dem Beispiel-Generator',
      'es': 'Frases del generador de ejemplos',
      'fr': 'Phrases du générateur d’exemples',
      'ar': 'جمل من مولّد الأمثلة',
    },
    'exTrTitle': {
      'fa': 'خواندن ترجمه‌ی مثال‌ها',
      'en': 'Read example translations',
      'de': 'Übersetzungen der Beispiele vorlesen',
      'es': 'Leer las traducciones de los ejemplos',
      'fr': 'Lire les traductions des exemples',
      'ar': 'قراءة ترجمة الأمثلة',
    },
    'exTrHint': {
      'fa': 'ترجمه‌ی جمله‌های مثال‌ساز',
      'en': 'Translations of the example-maker sentences',
      'de': 'Übersetzungen der Beispiel-Sätze',
      'es': 'Traducciones de las frases de ejemplo',
      'fr': 'Traductions des phrases d’exemple',
      'ar': 'ترجمة جمل مولّد الأمثلة',
    },
  };

  @override
  void initState() {
    super.initState();
    final p = ref.read(sharedPrefsProvider);
    _on = p.getBool(_key) ?? true;
    _ex = p.getBool(_keyEx) ?? true;
    _exTr = p.getBool(_keyExTr) ?? true;
  }

  String _s(BuildContext context, String k) {
    final m = _t[k]!;
    return m[Localizations.localeOf(context).languageCode] ?? m['en']!;
  }

  /// یک سطرِ فرعی: عنوان + توضیحِ یک‌خطی + سوییچِ کوچک. [enabled] false = کم‌رنگ و غیرفعال.
  Widget _subRow(BuildContext context,
      {required String title,
      required String hint,
      required bool value,
      required ValueChanged<bool> onChanged,
      String? img,
      bool enabled = true}) {
    final c = context.appColors;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Row(
        children: [
          if (img != null) ...[
            SetIcon(img, size: 28),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        color: c.ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 1),
                Text(hint,
                    style: TextStyle(color: c.inkSoft, fontSize: 10.5)),
              ],
            ),
          ),
          Transform.scale(
            scale: 0.85,
            child: Switch(
              value: value,
              activeColor: c.gold,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              onChanged: enabled ? onChanged : null,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final fa = Localizations.localeOf(context).languageCode == 'fa';
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TtsGuideFrame(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '🌐 ${fa ? 'خواندن ترجمه‌ها داخل برنامه' : 'Read translations inside the app'}',
                        style: TextStyle(
                            color: c.ink,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        fa
                            ? 'هنگام پخش داخل برنامه، بعد از هر لغت/مثال، ترجمه‌ی همه‌ی زبان‌هایی که انتخاب کرده‌ای (مبدأ و مقصدها) به‌ترتیب خوانده می‌شود.'
                            : 'While playing inside the app, after each word/example the translations in all your selected languages (source and targets) are read in order.',
                        style: TextStyle(
                            color: c.inkSoft, fontSize: 11, height: 1.6),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _on,
                  activeColor: c.gold,
                  onChanged: (v) {
                    setState(() => _on = v);
                    ref.read(sharedPrefsProvider).setBool(_key, v);
                  },
                ),
              ],
            ),
          ),
          // ⚙️ گزینه‌های فرعیِ مثال‌ساز: تورفته با خطِ کناری تا شلوغ نشود
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 6, top: 4),
            child: Container(
              padding: const EdgeInsetsDirectional.only(start: 10),
              decoration: BoxDecoration(
                border: BorderDirectional(
                    start: BorderSide(color: c.goldSoft, width: 2)),
              ),
              child: Column(
                children: [
                  _subRow(
                    context,
                    img: 'read_examples',
                    title: _s(context, 'exTitle'),
                    hint: _s(context, 'exHint'),
                    value: _ex,
                    onChanged: (v) {
                      setState(() => _ex = v);
                      ref.read(sharedPrefsProvider).setBool(_keyEx, v);
                    },
                  ),
                  _subRow(
                    context,
                    title: _s(context, 'exTrTitle'),
                    hint: _s(context, 'exTrHint'),
                    value: _exTr,
                    enabled: _ex && _on,
                    onChanged: (v) {
                      setState(() => _exTr = v);
                      ref.read(sharedPrefsProvider).setBool(_keyExTr, v);
                    },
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

class _AudioSyncSection extends ConsumerStatefulWidget {
  const _AudioSyncSection();

  @override
  ConsumerState<_AudioSyncSection> createState() => _AudioSyncSectionState();
}

class _AudioSyncSectionState extends ConsumerState<_AudioSyncSection> {
  static const String _key = 'syncModelSize';
  late String _size;

  @override
  void initState() {
    super.initState();
    final v = ref.read(sharedPrefsProvider).getString(_key);
    _size = (v == 'fast' || v == 'balanced') ? v! : 'balanced';
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAndroidApp) return const SizedBox.shrink();
    final c = context.appColors;
    final L = context.l10n;
    final sizes = {
      'fast': '${L.settings_sync_model_fast} ~100MB',
      'balanced': '${L.settings_sync_model_balanced} ~160MB',
    };
    final mb = _size == 'fast' ? 100 : 160;
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(img: 'sync_audio', label: L.settings_sync_title),
          const SizedBox(height: 6),
          _LabeledDrop(
            label: L.settings_quality,
            value: _size,
            items: sizes,
            onChanged: (v) {
              setState(() => _size = v);
              ref.read(sharedPrefsProvider).setString(_key, v);
            },
          ),
          PackTile(
            kind: 'sync',
            id: _size,
            title: '',
            bare: true,
            approxMb: mb,
            downloadLabel: (m) => L.settings_sync_download('$m'),
          ),
          const SizedBox(height: 8),
          Text(
            L.settings_sync_description,
            style: TextStyle(color: c.inkSoft, fontSize: 12, height: 1.7),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => OfflinePacksSheet.show(context),
              icon: const SetIcon('offline_packs', size: 26),
              label: Text(L.packs_hub_title,
                  style: TextStyle(
                      color: c.ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}

class _OfflineWordsButton extends StatelessWidget {
  const _OfflineWordsButton();

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => OfflineWordsDialog.show(context),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: c.cardBorder),
        ),
        child: Row(
          children: [
            const SetIcon('offline_words', size: 28),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                context.l10n.settings_offline_download,
                style: TextStyle(
                    color: c.ink, fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// دیالوگ‌های تنظیمات هم طبقِ زبانِ رابط جهت می‌گیرند.
Widget _dirDialog(BuildContext ctx, Widget child) =>
    Directionality(textDirection: uiContentDirection(ctx), child: child);

// ═══════════════════════════════════════════════════════════════════
// 🔔 یادآورِ روزانه: هر روز سرِ ساعتِ انتخابی یک نوتیفیکیشنِ «وقتِ مرورِ لغات» می‌آید
// (مثلِ Duolingo/Anki). ساعت پیش‌فرض ۲۰:۰۰؛ بعد از ریستارتِ گوشی هم برقرار می‌ماند.
// ═══════════════════════════════════════════════════════════════════
const String _kRemOn = 'reminderOn';
const String _kRemH = 'reminderHour';
const String _kRemM = 'reminderMinute';

const Map<String, List<String>> _kRemText = {
  // کد زبان: [عنوانِ بخش, روشن, خاموش, توضیح, عنوانِ نوتیفیکیشن, متنِ نوتیفیکیشن, ساعت]
  'fa': ['یادآورِ روزانه', 'روشن', 'خاموش', 'هر روز در ساعتِ انتخابی یادآوریِ مرورِ لغات می‌آید.', 'وقتِ مرورِ لغاته 📚', 'چند دقیقه مرور کن تا لغاتی که یاد گرفتی از یادت نره.', 'ساعت'],
  'en': ['Daily reminder', 'On', 'Off', 'Get a reminder to review your words every day at this time.', 'Time to review your words 📚', 'A few minutes of review keeps new words from fading.', 'Time'],
  'ar': ['تذكير يومي', 'تشغيل', 'إيقاف', 'سيصلك كل يوم تذكير لمراجعة كلماتك في هذا الوقت.', 'حان وقت مراجعة الكلمات 📚', 'بضع دقائق من المراجعة تحفظ لك الكلمات الجديدة.', 'الوقت'],
  'de': ['Tägliche Erinnerung', 'An', 'Aus', 'Täglich zu dieser Uhrzeit an die Wortwiederholung erinnert werden.', 'Zeit, deine Wörter zu wiederholen 📚', 'Ein paar Minuten Wiederholung, damit neue Wörter bleiben.', 'Uhrzeit'],
  'es': ['Recordatorio diario', 'Sí', 'No', 'Recibe cada día a esta hora un aviso para repasar tus palabras.', 'Hora de repasar tus palabras 📚', 'Unos minutos de repaso evitan que olvides lo aprendido.', 'Hora'],
  'fr': ['Rappel quotidien', 'Oui', 'Non', 'Reçois chaque jour à cette heure un rappel pour réviser tes mots.', 'C’est l’heure de réviser tes mots 📚', 'Quelques minutes de révision évitent d’oublier.', 'Heure'],
};

class _ReminderSection extends ConsumerStatefulWidget {
  const _ReminderSection();

  @override
  ConsumerState<_ReminderSection> createState() => _ReminderSectionState();
}

class _ReminderSectionState extends ConsumerState<_ReminderSection> {
  late bool _on;
  late TimeOfDay _t;

  @override
  void initState() {
    super.initState();
    final sp = ref.read(sharedPrefsProvider);
    _on = sp.getBool(_kRemOn) ?? false;
    _t = TimeOfDay(hour: sp.getInt(_kRemH) ?? 20, minute: sp.getInt(_kRemM) ?? 0);
  }

  List<String> _tx(BuildContext context) =>
      _kRemText[Localizations.localeOf(context).languageCode] ?? _kRemText['en']!;

  Future<void> _apply(BuildContext context) async {
    final sp = ref.read(sharedPrefsProvider);
    final tx = _tx(context);
    await sp.setBool(_kRemOn, _on);
    await sp.setInt(_kRemH, _t.hour);
    await sp.setInt(_kRemM, _t.minute);
    try {
      await NativeBridge.instance.reminderSet(
        enabled: _on,
        hour: _t.hour,
        minute: _t.minute,
        title: tx[4],
        body: tx[5],
      );
    } catch (_) {}
  }

  Future<void> _pick(BuildContext context) async {
    final r = await showTimePicker(context: context, initialTime: _t);
    if (r == null || !mounted) return;
    setState(() {
      _t = r;
      _on = true;
    });
    // ignore: use_build_context_synchronously
    await _apply(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final tx = _tx(context);
    final hh = _t.hour.toString().padLeft(2, '0');
    final mm = _t.minute.toString().padLeft(2, '0');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(img: 'reminder', label: tx[0]),
        const SizedBox(height: _kGapAfterTitle),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _ChoiceChip(
              label: tx[1],
              selected: _on,
              hPad: 14,
              weight: FontWeight.w700,
              onTap: () {
                setState(() => _on = true);
                _apply(context);
              },
            ),
            _ChoiceChip(
              label: tx[2],
              selected: !_on,
              hPad: 14,
              weight: FontWeight.w700,
              onTap: () {
                setState(() => _on = false);
                _apply(context);
              },
            ),
            GestureDetector(
              onTap: () => _pick(context),
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _on ? c.gold : c.cardBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.access_time_rounded, size: 14, color: c.ink),
                    const SizedBox(width: 5),
                    Text('$hh:$mm',
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                            fontSize: 12,
                            color: c.ink,
                            fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(tx[3], style: TextStyle(color: c.inkSoft, fontSize: 11, height: 1.5)),
      ],
    );
  }
}


// ═══════════════════════════════════════════════════════════════════
// پاک‌کردنِ حافظه‌ی موقت — فقط کشِ صفحه‌های ترجمه‌شده؛ لاگین، مدل‌های صوتی و داستان‌های ذخیره‌شده دست نمی‌خورند.
class _ClearCacheRow extends StatefulWidget {
  const _ClearCacheRow();
  @override
  State<_ClearCacheRow> createState() => _ClearCacheRowState();
}

class _ClearCacheRowState extends State<_ClearCacheRow> {
  bool _busy = false;
  bool _done = false;

  Future<void> _run() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _done = false;
    });
    try {
      final d = createBookDisk();
      await d.clearAll();
      await d.cleanTemp();
    } catch (_) {}
    if (mounted) {
      setState(() {
        _busy = false;
        _done = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _run,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _done
              ? Icon(Icons.check_circle_outline, size: 14, color: c.inkSoft)
              : const SetIcon('clear_cache', size: 24),
          const SizedBox(width: 8),
          Text(
              _busy
                  ? '...'
                  : _done
                      ? 'حافظه‌ی موقت پاک شد'
                      : 'پاک کردن حافظه‌ی موقت',
              style: TextStyle(color: c.inkSoft, fontSize: 12)),
        ],
      ),
    );
  }
}
