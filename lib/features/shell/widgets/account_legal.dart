// 📁 مسیر: lib/features/shell/widgets/account_legal.dart
//
// 📄 لینکِ سیاستِ حریم خصوصی و 🗑️ حذفِ حساب (در بخشِ حسابِ تنظیمات).

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/auth/worker_auth.dart';
import '../../../core/storage/local_storage.dart' show sharedPrefsProvider;
import '../../../core/sync/account_vault.dart';
import '../../../core/sync/app_restarter.dart';
import '../../../core/theme/app_theme_colors.dart';
import '../../../core/tts/tts_config.dart';
import '../../auth/providers/auth_provider.dart';

class AccountLegalRows extends ConsumerStatefulWidget {
  final bool signedIn;
  const AccountLegalRows({super.key, required this.signedIn});

  @override
  ConsumerState<AccountLegalRows> createState() => _AccountLegalRowsState();
}

class _AccountLegalRowsState extends ConsumerState<AccountLegalRows> {
  bool _busy = false;

  String _t(String f, String e) =>
      Localizations.localeOf(context).languageCode == 'fa' ? f : e;

  Future<void> _delete() async {
    setState(() => _busy = true);
    // اشتراکِ فعال دارد؟ (برای هشدارِ دقیق)
    bool? pro;
    var days = 0;
    try {
      await WorkerAuth.ensureFresh();
      final r = await Dio().post<dynamic>('${TtsConfig.backendUrl}/api/account/delete',
          data: {'check': true}, options: Options(headers: WorkerAuth.headers));
      final m = r.data as Map;
      pro = m['pro'] == true;
      days = (m['days'] as num?)?.toInt() ?? 0;
    } catch (_) {}
    if (!mounted) return;
    setState(() => _busy = false);
    final subNote = pro == false
        ? ''
        : pro == null
            ? _t('\n\nاگر اشتراک دارید، با ثبت‌نامِ دوباره با همین ایمیل برمی‌گردد.',
                '\n\nIf you have a subscription, it returns when you sign up again with this email.')
            : days > 0
                ? _t('\n\nشما $days روز اشتراک دارید. اگر دوباره با همین ایمیل ثبت‌نام کنید برمی‌گردد (زمانِ آن همچنان می‌گذرد).',
                    '\n\nYou have $days days of subscription left. It returns if you sign up again with this email (the time keeps running).')
                : _t('\n\nشما اشتراکِ دائمی دارید. اگر دوباره با همین ایمیل ثبت‌نام کنید برمی‌گردد.',
                    '\n\nYou have a lifetime subscription. It returns if you sign up again with this email.');
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_t('حذفِ همیشگیِ حساب؟', 'Delete account permanently?')),
        content: Text(_t(
                'حساب و همه‌ی داده‌های شما پاک می‌شود و برنمی‌گردد.',
                'Your account and all your data will be erased. This cannot be undone.') +
            subNote),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(_t('انصراف', 'Cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(_t('حذف حساب', 'Delete account'))),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final failText = _t('حذف انجام نشد. اینترنت را بررسی کنید یا به پشتیبانی ایمیل بزنید.',
        'Could not delete. Check your connection or email support.');
    try {
      final repo = ref.read(authRepositoryProvider);
      final sp = ref.read(sharedPrefsProvider);
      final uid = repo.currentSession!.user.id;
      await WorkerAuth.ensureFresh();
      await Dio().post<dynamic>('${TtsConfig.backendUrl}/api/account/delete',
          options: Options(headers: WorkerAuth.headers));
      try {
        await repo.signOut();
      } catch (_) {}
      AppRestarter.restartWith(() => AccountVault.forget(sp, uid));
    } catch (_) {
      messenger?.showSnackBar(SnackBar(content: Text(failText)));
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    Widget row(IconData icon, String text, Color color, VoidCallback? onTap) =>
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 8),
                Text(text, style: TextStyle(color: color, fontSize: 12)),
              ],
            ),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        row(Icons.privacy_tip_outlined, _t('سیاست حریم خصوصی', 'Privacy policy'), c.teal,
            () => launchUrl(Uri.parse('${TtsConfig.backendUrl}/privacy'),
                mode: LaunchMode.externalApplication)),
        if (widget.signedIn)
          row(
              Icons.delete_forever_outlined,
              _busy ? _t('در حال حذف…', 'Deleting…') : _t('حذف حساب', 'Delete account'),
              c.rose,
              _busy ? null : _delete),
      ],
    );
  }
}
