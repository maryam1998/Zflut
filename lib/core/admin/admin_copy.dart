// 👑 کپیِ متن فقط برای مدیر: دکمه‌ی شناور → همه‌ی متن‌های صفحه‌ی فعلی → کپیِ تکی یا یک‌جا.
// برای کاربرِ عادی هیچ چیزی ساخته نمی‌شود. «مدیر بودن» را سرور تعیین می‌کند (CommunityApi.isAdmin).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../community/community_api.dart';

class AdminCopyHost extends StatefulWidget {
  final Widget child;
  const AdminCopyHost({super.key, required this.child});

  @override
  State<AdminCopyHost> createState() => _AdminCopyHostState();
}

class _AdminCopyHostState extends State<AdminCopyHost> {
  final GlobalKey _appKey = GlobalKey();
  Timer? _timer;
  bool _admin = false;
  List<String>? _texts; // null = پنجره بسته است
  String _done = '';
  Offset _pos = const Offset(8, 160);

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
    setState(() {
      _admin = ok;
      if (!ok) _texts = null;
    });
  }

  List<String> _collect() {
    final out = <String>[];
    void add(String? s) {
      // آیکون‌ها هم «متن»اند (ناحیه‌ی خصوصیِ یونیکد)؛ حذف می‌شوند
      final t = String.fromCharCodes((s ?? '').runes.where((r) =>
          !(r >= 0xE000 && r <= 0xF8FF) && r < 0xF0000 && r != 0xFFFC)).trim();
      if (t.isNotEmpty && (out.isEmpty || out.last != t)) out.add(t);
    }

    // فقط بخش‌های قابلِ‌دیدن (تب‌ها و صفحه‌های پنهان رد می‌شوند)
    void visit(RenderObject o) {
      if (o is RenderParagraph) {
        add(o.text.toPlainText(includeSemanticsLabels: false));
      } else if (o is RenderEditable) {
        add(o.obscureText ? '' : o.text?.toPlainText());
      }
      o.visitChildrenForSemantics(visit);
    }

    final root = _appKey.currentContext?.findRenderObject();
    if (root != null) visit(root);
    return out;
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) setState(() => _done = 'کپی شد ✓');
  }

  @override
  Widget build(BuildContext context) {
    final texts = _texts;
    final size = MediaQuery.of(context).size;
    return Stack(
      children: [
        KeyedSubtree(key: _appKey, child: widget.child),
        if (_admin && texts == null)
          Positioned(
            left: _pos.dx,
            top: _pos.dy,
            child: GestureDetector(
              // با کشیدن جابه‌جا می‌شود تا چیزی را نپوشاند
              onPanUpdate: (d) => setState(() {
                final p = _pos + d.delta;
                _pos = Offset(p.dx.clamp(0.0, size.width - 44),
                    p.dy.clamp(30.0, size.height - 80));
              }),
              onTap: () => setState(() {
                _done = '';
                _texts = _collect();
              }),
              child: const Material(
                color: Colors.black54,
                shape: CircleBorder(),
                child: Padding(
                  padding: EdgeInsets.all(10),
                  child: Icon(Icons.copy_rounded, size: 20, color: Colors.white),
                ),
              ),
            ),
          ),
        if (_admin && texts != null)
          Positioned.fill(
            child: Material(
              color: Colors.white,
              child: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Row(
                        children: [
                          FilledButton(
                            onPressed: () => _copy(texts.join('\n')),
                            child: const Text('کپیِ همه'),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _done.isEmpty
                                  ? 'برای کپیِ تکی روی متن بزن'
                                  : _done,
                              style: const TextStyle(
                                  color: Colors.black54, fontSize: 12),
                            ),
                          ),
                          TextButton(
                            onPressed: () => setState(() => _texts = null),
                            child: const Text('بستن'),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        itemCount: texts.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) => InkWell(
                          onTap: () => _copy(texts[i]),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(texts[i],
                                style: const TextStyle(
                                    color: Colors.black87, fontSize: 14)),
                          ),
                        ),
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
