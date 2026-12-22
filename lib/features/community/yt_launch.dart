// ▶ باز کردنِ مستقیمِ ویدیوی یوتیوب + روشن‌شدنِ خودکارِ کادرِ زیرنویسِ زنده.
//
// با لمسِ کارتِ ویدیو دیگر صفحه‌ی جزئیات باز نمی‌شود؛ یوتیوب باز می‌شود و حباب/زیرنویسِ یوتیوب
// (همان کاری که «تنظیمات ← زیرنویس یوتیوب» می‌کند) خودکار آماده می‌شود.
// اگر مجوزی (نمایش روی برنامه‌ها / دسترسی به اعلان‌ها) هنوز داده نشده، فقط یک‌بار پرسیده می‌شود؛
// اگر کاربر نپذیرد، یوتیوب بدونِ زیرنویس باز می‌شود. هیچ AI/اعتباری مصرف نمی‌شود.
import 'dart:async';

import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app.dart';
import '../../core/bridge/linlearn_bridge.dart';
import '../../core/native/native_bridge.dart';
import '../../core/providers/linlearn_provider.dart';
import '../../core/providers/native_sync_provider.dart';
import '../../core/storage/local_storage.dart' show sharedPrefsProvider;

const String _kDispKey = 'phrasebook-live-display-mode';
const String _kColorKey = 'phrasebook-bubble-panel-color';

bool _opening = false; // لمسِ پشت‌سرهم، چند بار یوتیوب/حباب را باز نکند

Future<void> openYoutubeWithSubtitles(BuildContext context, String url) async {
  final link = url.trim();
  if (link.isEmpty || _opening) return;
  _opening = true;
  try {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      ProviderContainer? container;
      try {
        container = ProviderScope.containerOf(context, listen: false);
      } catch (_) {}
      if (container != null) {
        // 🚀 اگر مجوزها داده شده و حباب روشن است، منتظرِ آماده‌سازیِ زیرنویس نمی‌مانیم:
        //    اول همان ویدیو باز می‌شود (لمس فوراً جواب می‌دهد)، بعد زیرنویس در پس‌زمینه روشن می‌شود.
        var fast = false;
        try {
          fast = await _liveBubbleRunning() &&
              await LinLearnBridge.canDrawOverlays() &&
              await LinLearnBridge.ytCheckAccess();
        } catch (_) {}
        if (fast) {
          await _open(link);
          final c = container;
          unawaited(() async {
            try {
              await _prepareSubtitles(context, c);
            } catch (_) {}
          }());
          return;
        }
        try {
          await _prepareSubtitles(context, container);
        } catch (_) {/* زیرنویس نشد؛ یوتیوب در هر حال باز می‌شود */}
      }
    }
    await _open(link);
  } finally {
    Future.delayed(const Duration(seconds: 2), () => _opening = false);
  }
}

/// فقط حبابِ «ترجمه‌ی زنده»؛ bubbleProvider وقتی تنها ذره‌بین روشن است هم running=true می‌دهد.
Future<bool> _liveBubbleRunning() async {
  try {
    return (await NativeBridge.instance.isRunning())['running'] == true;
  } catch (_) {
    return false;
  }
}

Future<void> _open(String link) async {
  try {
    await NativeBridge.instance.openExternal(url: link);
  } catch (_) {}
}

Future<bool> _ask(BuildContext context, String title, String body) async {
  if (!context.mounted) return false;
  final ml = MaterialLocalizations.of(context);
  final go = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(child: Text(body)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ml.cancelButtonLabel)),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ml.continueButtonLabel)),
      ],
    ),
  );
  return go == true;
}

Future<bool> _prepareSubtitles(BuildContext context, ProviderContainer container) async {
  // 1) نمایش روی برنامه‌ها
  if (!await LinLearnBridge.canDrawOverlays()) {
    if (!context.mounted) return false;
    final L = context.l10n;
    if (!await _ask(context, L.st_overlay_title, L.st_overlay_body)) return false;
    await LinLearnBridge.requestOverlayPermission();
    var ok = false;
    for (var i = 0; i < 90; i++) {
      await Future.delayed(const Duration(milliseconds: 700));
      if (await LinLearnBridge.canDrawOverlays()) {
        ok = true;
        break;
      }
    }
    if (!ok) return false;
  }
  // 2) دسترسی به اعلان‌ها (برای تشخیصِ ویدیو و زمانِ پخش)
  if (!await LinLearnBridge.ytCheckAccess()) {
    if (!context.mounted) return false;
    final L = context.l10n;
    if (!await _ask(context, L.st_notif_title,
        '${L.st_notif_trust}\n\n${L.settings_notification_access_needed}')) {
      return false;
    }
    await LinLearnBridge.ytRequestAccess();
    var ok = false;
    for (var i = 0; i < 90; i++) {
      await Future.delayed(const Duration(milliseconds: 700));
      if (await LinLearnBridge.ytCheckAccess()) {
        ok = true;
        break;
      }
    }
    if (!ok) return false;
  }
  // 3) حباب + زیرنویسِ یوتیوب (مثلِ تنظیمات)
  await container.read(nativeSyncProvider).pushLangs();
  final sp = container.read(sharedPrefsProvider);
  final color = sp.getString(_kColorKey);
  final disp = sp.getString(_kDispKey);
  await LinLearnBridge.setBubbleOptions(
    panelColor: (color != null && RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(color)) ? color.toUpperCase() : null,
    displayMode: const ['both', 'translation', 'original'].contains(disp) ? disp : null,
  );
  if (!await _liveBubbleRunning()) {
    // زیرنویسِ یوتیوب «ترجمه‌ی زنده» حساب نمی‌شود
    await container.read(bubbleProvider.notifier).start(mode: 'translator', countLive: false);
  }
  await LinLearnBridge.ytSetEnabled(true);
  return true;
}
