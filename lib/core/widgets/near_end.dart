import 'package:flutter/material.dart';

import '../theme/app_theme_colors.dart';

/// ⚡ انتهای بخشِ ساخته‌شده؛ وقتی نزدیکِ صفحه شد [onNear] بخشِ بعدی را می‌خواهد.
class NearEnd extends StatefulWidget {
  final VoidCallback onNear;
  const NearEnd({super.key, required this.onNear});

  @override
  State<NearEnd> createState() => _NearEndState();
}

class _NearEndState extends State<NearEnd> {
  ScrollPosition? _pos;
  bool _queued = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _pos?.removeListener(_check);
    _pos = Scrollable.maybeOf(context)?.position;
    _pos?.addListener(_check);
    _check();
  }

  @override
  void didUpdateWidget(covariant NearEnd old) {
    super.didUpdateWidget(old);
    _check();
  }

  @override
  void dispose() {
    _pos?.removeListener(_check);
    super.dispose();
  }

  void _check() {
    if (_queued) return;
    _queued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _queued = false;
      if (!mounted || !TickerMode.of(context)) return;
      final box = context.findRenderObject();
      if (box is! RenderBox || !box.attached) return;
      final top = box.localToGlobal(Offset.zero).dy;
      if (top < MediaQuery.of(context).size.height + 500) widget.onNear();
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Icon(Icons.more_horiz,
            size: 20, color: context.appColors.inkSoft),
      );
}
