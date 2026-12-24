// 👑 انتخاب و کپیِ متن فقط برای مدیر: نگه‌داشتن روی متن → انتخاب → «کپی» (مثلِ کپیِ معمولیِ گوشی).
// برای کاربرِ عادی هیچ چیزی تغییر نمی‌کند. «مدیر بودن» را سرور تعیین می‌کند (CommunityApi.isAdmin).
import 'dart:async';

import 'package:flutter/material.dart';

import '../community/community_api.dart';

class AdminCopyHost extends StatefulWidget {
  final Widget child;
  const AdminCopyHost({super.key, required this.child});

  @override
  State<AdminCopyHost> createState() => _AdminCopyHostState();
}

class _AdminCopyHostState extends State<AdminCopyHost> {
  // با عوض شدنِ وضعیتِ مدیر، صفحه‌های برنامه از نو ساخته نمی‌شوند
  final GlobalKey _appKey = GlobalKey();
  Timer? _timer;
  bool _admin = false;

  @override
  void initState() {
    super.initState();
    _check();
    // ورود/خروج از حساب (پاسخ در CommunityApi کش می‌شود)
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => _check());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _check() async {
    var ok = false;
    try {
      ok = await CommunityApi.isAdmin();
    } catch (_) {}
    if (!mounted || ok == _admin) return;
    setState(() => _admin = ok);
  }

  @override
  Widget build(BuildContext context) {
    final app = KeyedSubtree(key: _appKey, child: widget.child);
    return _admin ? _Selectable(child: app) : app;
  }
}

/// SelectionArea بالاتر از Navigator به یک Overlay برای منوی «کپی» نیاز دارد.
class _Selectable extends StatefulWidget {
  final Widget child;
  const _Selectable({required this.child});

  @override
  State<_Selectable> createState() => _SelectableState();
}

class _SelectableState extends State<_Selectable> {
  late final OverlayEntry _entry =
      OverlayEntry(builder: (_) => SelectionArea(child: widget.child));

  @override
  void didUpdateWidget(_Selectable old) {
    super.didUpdateWidget(old);
    _entry.markNeedsBuild();
  }

  @override
  void dispose() {
    _entry
      ..remove()
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Overlay(initialEntries: [_entry]);
}
