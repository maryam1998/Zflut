import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/card_view_provider.dart';
import '../theme/app_theme_colors.dart';

/// 🗂️ دکمه‌ی آیکونیِ نمای کارت‌ها: هر لمس بینِ سه‌تایی و ردیفی جابه‌جا می‌شود.
/// آیکون، نمایی را نشان می‌دهد که با لمس به آن می‌روی.
class CardViewToggle extends ConsumerWidget {
  /// هر تب scope خودش را می‌دهد تا نمایشِ کارت‌ها مستقل باشد
  final String scope;

  /// اگر داده شود دکمه مربعی با همین اندازه می‌شود (هم‌قدِ کادرِ جستجو)
  final double? size;
  const CardViewToggle({super.key, required this.scope, this.size});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    final list = ref.watch(cardViewForProvider(scope)) == CardViewMode.list;
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(size == null ? 10 : 12),
        side: BorderSide(color: c.cardBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => ref
            .read(cardViewForProvider(scope).notifier)
            .set(list ? CardViewMode.grid : CardViewMode.list),
        child: SizedBox(
          width: size ?? 40,
          height: size ?? 36,
          child: Icon(
            list ? Icons.grid_view_rounded : Icons.view_list_rounded,
            size: 20,
            color: c.teal,
          ),
        ),
      ),
    );
  }
}
