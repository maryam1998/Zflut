import 'package:flutter/gestures.dart' show DelayedMultiDragGestureRecognizer, MultiDragGestureRecognizer;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app.dart';
import '../../../core/constants/supported_languages.dart';
import '../../../core/providers/language_selection_provider.dart';
import '../../../core/theme/app_theme_colors.dart';
import '../../../core/widgets/lang_flag.dart';

class LanguagePicker extends ConsumerWidget {
  const LanguagePicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    final sel = ref.watch(languageSelectionProvider);
    final notifier = ref.read(languageSelectionProvider.notifier);

    // زبان مادری
    final nativeOrder = ref.watch(nativeOrderProvider);
    final nativeDefaults = kSupportedLanguages.map((l) => l.code).toList();
    final nativeOrderList = nativeOrder.isEmpty
        ? nativeDefaults
        : [
            ...nativeOrder.where(nativeDefaults.contains),
            ...nativeDefaults.where((cc) => !nativeOrder.contains(cc)),
          ];
    final nativeLanguages = nativeOrderList
        .map((code) => kSupportedLanguages.firstWhere((l) => l.code == code))
        .toList();

    // زبان‌های مقصد
    final targetDisplayOrder = ref.watch(targetDisplayOrderProvider);
    final selected = sel.targets.toList();
    final selectedLangs = selected
        .map((code) => kSupportedLanguages.firstWhere(
              (l) => l.code == code,
              orElse: () => kSupportedLanguages.first,
            ))
        .toList();
    final unselectedCodes = targetDisplayOrder.isEmpty
        ? kSupportedLanguages
            .where((l) => !selected.contains(l.code))
            .map((l) => l.code)
            .toList()
        : [
            ...targetDisplayOrder.where((cc) =>
                !selected.contains(cc) &&
                kSupportedLanguages.any((l) => l.code == cc)),
            ...kSupportedLanguages
                .map((l) => l.code)
                .where((cc) =>
                    !selected.contains(cc) &&
                    !targetDisplayOrder.contains(cc)),
          ];
    final unselectedLangs = unselectedCodes
        .map((code) => kSupportedLanguages.firstWhere((l) => l.code == code))
        .toList();

    return Container(
      color: c.headerFrom,
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionLabel(text: context.l10n.phrasebook_native_language),
          const SizedBox(height: 3),
          _DragRow(
            key: const ValueKey('native-row'),
            languages: nativeLanguages,
            selectedCodes: {sel.native},
            onTap: (code) => notifier.setNative(code),
            onReorder: (oldIdx, newIdx) {
              ref
                  .read(nativeOrderProvider.notifier)
                  .reorder(nativeOrderList, oldIdx, newIdx);
            },
          ),

          const SizedBox(height: 6),

          _SectionLabel(text: context.l10n.phrasebook_target_languages),
          const SizedBox(height: 3),
          _DragRow(
            key: const ValueKey('target-row'),
            languages: [...selectedLangs, ...unselectedLangs],
            selectedCodes: selected.toSet(),
            onTap: (code) => notifier.toggleTarget(code),
            onReorder: (oldIdx, newIdx) {
              if (oldIdx < selected.length && newIdx <= selected.length) {
                notifier.reorderTargets(oldIdx, newIdx);
              } else {
                final allLangs = [...selectedLangs, ...unselectedLangs]
                    .map((l) => l.code)
                    .toList();
                ref
                    .read(targetDisplayOrderProvider.notifier)
                    .reorder(allLangs, oldIdx, newIdx);
              }
            },
          ),

          if (sel.targets.length > 1) ...[
            const SizedBox(height: 8),
            _SectionLabel(
              text: context.l10n.phrasebook_translation_order,
              small: true,
            ),
            const SizedBox(height: 4),
            _ReorderableChips(
              targets: sel.targets,
              onReorder: notifier.reorderTargets,
              onRemove: notifier.removeTarget,
            ),
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
class _SectionLabel extends StatelessWidget {
  final String text;
  final bool small;
  const _SectionLabel({required this.text, this.small = false});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          text,
          style: TextStyle(
            color: c.headerText.withOpacity(small ? 0.55 : 0.75),
            fontSize: small ? 10 : 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
class _DragRow extends StatelessWidget {
  final List<SupportedLanguage> languages;
  final Set<String> selectedCodes;
  final ValueChanged<String> onTap;
  final void Function(int oldIndex, int newIndex) onReorder;

  const _DragRow({
    super.key,
    required this.languages,
    required this.selectedCodes,
    required this.onTap,
    required this.onReorder,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;

    return SizedBox(
      // دایره‌ی ۴۰ (با کادر) + فاصله + کدِ زبان + جا برای هاله
      height: 66,
      child: ReorderableListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        itemCount: languages.length,
        onReorder: onReorder,
        buildDefaultDragHandles: false,
        proxyDecorator: (child, index, animation) {
          return AnimatedBuilder(
            animation: animation,
            builder: (context, _) {
              return Transform.scale(
                scale: 1.0 + (animation.value * 0.12),
                child: Material(
                  color: Colors.transparent,
                  child: child,
                ),
              );
            },
          );
        },
        itemBuilder: (context, i) {
          final lang = languages[i];
          final active = selectedCodes.contains(lang.code);
          return Padding(
            key: ValueKey('circle-${lang.code}'),
            // ۱۱ + دو حاشیه‌ی ۲ پیکسلی = ۱۵ پیکسل فاصله بین پرچم‌ها
            padding: const EdgeInsetsDirectional.only(end: 11),
            child: Center(
              child: _CircleItem(
              index: i,
              code: lang.code,
              abbr: lang.abbr,
              active: active,
              c: c,
              onTap: () => onTap(lang.code),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
class _CircleItem extends StatelessWidget {
  final int index;
  final String code;
  final String abbr;
  final bool active;
  final AppThemeColorsExt c;
  final VoidCallback onTap;

  const _CircleItem({
    required this.index,
    required this.code,
    required this.abbr,
    required this.active,
    required this.c,
    required this.onTap,
  });

  static const double _flagSize = 36;
  static const double _ringWidth = 2;
  static const double _outerSize = _flagSize + _ringWidth * 2;
  static const Duration _duration = Duration(milliseconds: 180);

  @override
  Widget build(BuildContext context) {
    return _QuickDragStartListener(
      index: index,
      child: Semantics(
        button: true,
        selected: active,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: _outerSize,
                height: _outerSize,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // کادرِ طلایی + هاله (جای آن همیشه رزرو است تا ردیف تکان نخورد)
                    Positioned.fill(
                      child: AnimatedContainer(
                        duration: _duration,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: active ? c.gold : Colors.transparent,
                            width: _ringWidth,
                          ),
                          boxShadow: active
                              ? [
                                  BoxShadow(
                                    color: c.gold.withOpacity(0.4),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                      ),
                    ),
                    Positioned(
                      left: _ringWidth,
                      top: _ringWidth,
                      child: LangFlag(code: code, size: _flagSize),
                    ),
                    // تیک: نسبت به لبه‌ی پرچم top: -2 و right: -2
                    if (active)
                      Positioned(
                        top: _ringWidth - 2,
                        right: _ringWidth - 2,
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: c.gold,
                          ),
                          // حاشیه روی پس‌زمینه کشیده می‌شود تا آیکون ۱۰ پیکسلی جا شود
                          foregroundDecoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: c.headerFrom, width: 1.5),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.check_rounded,
                            size: 10,
                            color: c.headerTo,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              // ۳ + حاشیه‌ی ۲ پیکسلی = ۵ پیکسل فاصله از پرچم
              const SizedBox(height: 3),
              MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.2,
                child: Text(
                  abbr,
                  style: TextStyle(
                    color: active ? c.gold : c.headerText,
                    fontSize: 11,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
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

// ═══════════════════════════════════════════════════════════════════
class _ReorderableChips extends StatelessWidget {
  final List<String> targets;
  final void Function(int oldIndex, int newIndex) onReorder;
  final void Function(String code) onRemove;

  const _ReorderableChips({
    required this.targets,
    required this.onReorder,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ReorderableListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        itemCount: targets.length,
        onReorder: onReorder,
        buildDefaultDragHandles: false,
        proxyDecorator: (child, index, animation) {
          return Material(
            color: Colors.transparent,
            elevation: 4,
            borderRadius: BorderRadius.circular(999),
            child: child,
          );
        },
        itemBuilder: (context, index) {
          final code = targets[index];
          return Padding(
            key: ValueKey('chip-$code'),
            padding: const EdgeInsetsDirectional.only(end: 7),
            child: _OrderChip(
              index: index,
              code: code,
              onRemove: () => onRemove(code),
            ),
          );
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
class _OrderChip extends StatelessWidget {
  final int index;
  final String code;
  final VoidCallback onRemove;

  const _OrderChip({
    required this.index,
    required this.code,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return _QuickDragStartListener(
      index: index,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: c.cardBorder, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: onRemove,
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: c.rose.withOpacity(0.15),
                ),
                alignment: Alignment.center,
                child: Icon(Icons.close, size: 11, color: c.rose),
              ),
            ),
            const SizedBox(width: 5),
            Text(
              langDisplayName(context, code),
              style: TextStyle(
                color: c.ink,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 5),
            Icon(
              Icons.drag_indicator,
              size: 14,
              color: c.inkSoft.withOpacity(0.5),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
/// شروعِ جابجایی با نگه‌داشتنِ کوتاه (۱۵۰ms) به‌جای لمسِ طولانیِ پیش‌فرض (۵۰۰ms)،
/// تا کاربر با یک «نگه‌دار و بکش» ساده دایره را جابه‌جا کند.
/// اسکرولِ معمولیِ ردیف (کشیدنِ سریع) همچنان کار می‌کند.
class _QuickDragStartListener extends ReorderableDragStartListener {
  const _QuickDragStartListener({
    required super.child,
    required super.index,
  });

  @override
  MultiDragGestureRecognizer createRecognizer() {
    return DelayedMultiDragGestureRecognizer(
      delay: const Duration(milliseconds: 150),
      debugOwner: this,
    );
  }
}
