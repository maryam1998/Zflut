import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// بعد از بازیابیِ داده‌ی ابری، کل درخت Riverpod از نو ساخته می‌شود تا همه‌ی
/// providerها داده‌ی تازه را از SharedPreferences بخوانند.
class AppRestarter extends StatefulWidget {
  final Widget Function() builder;
  const AppRestarter({super.key, required this.builder});

  static final ValueNotifier<int> _tick = ValueNotifier<int>(0);

  /// اپ را (بدون بستن) دوباره می‌سازد.
  static void restart() => _tick.value++;

  static final ValueNotifier<Future<void> Function()?> _task =
      ValueNotifier<Future<void> Function()?>(null);

  /// اول کلِ درختِ providerها بسته می‌شود (نوشتن‌های آخرشان تمام شود)،
  /// بعد [task] اجرا و اپ از نو ساخته می‌شود.
  static void restartWith(Future<void> Function() task) => _task.value ??= task;

  @override
  State<AppRestarter> createState() => _AppRestarterState();
}

class _AppRestarterState extends State<AppRestarter> {
  bool _paused = false;

  @override
  void initState() {
    super.initState();
    AppRestarter._tick.addListener(_onTick);
    AppRestarter._task.addListener(_onTask);
  }

  @override
  void dispose() {
    AppRestarter._tick.removeListener(_onTick);
    AppRestarter._task.removeListener(_onTask);
    super.dispose();
  }

  void _onTick() {
    if (mounted) setState(() {});
  }

  Future<void> _onTask() async {
    final task = AppRestarter._task.value;
    if (task == null || _paused || !mounted) return;
    setState(() => _paused = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      // ذخیره‌های صف‌شده‌ی providerهای بسته‌شده تمام شوند
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      await task();
    } catch (e) {
      debugPrint('AppRestarter task failed: $e');
    } finally {
      AppRestarter._task.value = null;
      _paused = false;
      AppRestarter._tick.value++;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_paused) {
      return ColoredBox(
        color: const Color(0xFFEFE6C9),
        child: Center(
          child: Image.asset('assets/mascot/all_ling_one_logo.png', width: 220),
        ),
      );
    }
    return KeyedSubtree(
      key: ValueKey<int>(AppRestarter._tick.value),
      child: widget.builder(),
    );
  }
}
