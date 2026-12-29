import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// فلگِ «صفحه‌ی شروع دیده شد» — فقط بارِ اول بعد از نصب.
const String kOnboardingSeenKey = 'onboarding_seen';

/// بعد از «خروج از حساب» دوباره صفحه‌ی شروع (Get Started) نشان داده شود.
Future<void> showWelcomeAfterLogout() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool(kOnboardingSeenKey, false);
}

const Color _kBg = Color(0xFFFFFAE7);
const Color _kGreen = Color(0xFF08321F);
const Color _kGold = Color(0xFFE8A20E);
const Color _kTagline = Color(0xFFA0854A);
const Color _kSubtitle = Color(0xFF4A3818);

class _Slide {
  final String title, subtitle, image;
  const _Slide(this.title, this.subtitle, this.image);
}

const List<_Slide> _slides = [
  _Slide(
    'Learn (A1 - C2)',
    'Smart Leitner Box, AI Stories & Daily Vocabulary',
    'assets/mascot/onboarding_learn.webp',
  ),
  _Slide(
    'AI Avatar Call',
    'Voice & Video Call with Diverse AI Avatars',
    'assets/mascot/onboarding_avatar.webp',
  ),
  _Slide(
    'Multimedia Translator',
    'Translate Video, Voice, Photos & Documents',
    'assets/mascot/onboarding_media.webp',
  ),
];

/// هدر و پایین ثابت‌اند؛ فقط محتوای وسط با PageView عوض می‌شود.
class WelcomeOnboardingPage extends StatefulWidget {
  const WelcomeOnboardingPage({super.key});

  @override
  State<WelcomeOnboardingPage> createState() => _WelcomeOnboardingPageState();
}

class _WelcomeOnboardingPageState extends State<WelcomeOnboardingPage> {
  final _controller = PageController();
  int _page = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startAuto();
  }

  /// اسلایدها خودکار عوض می‌شوند؛ بعد از آخری دوباره اولی.
  void _startAuto() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted || !_controller.hasClients) return;
      _controller.animateToPage(
        (_page + 1) % _slides.length,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish({bool signup = false}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kOnboardingSeenKey, true);
    if (mounted) context.go(signup ? '/login?mode=signup' : '/login');
  }

  @override
  Widget build(BuildContext context) {
    // این صفحه انگلیسی است: چپ‌چین، و مستقل از اندازه‌ی فونتِ اپ تا سرریز نکند.
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Scaffold(
          backgroundColor: _kBg,
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  children: [
                    const SizedBox(height: 16),
                    _header(),
                    Expanded(
                      // تا وقتی کاربر انگشتش روی اسلاید است، خودکار عوض نشود
                      child: Listener(
                        onPointerDown: (_) => _timer?.cancel(),
                        onPointerUp: (_) => _startAuto(),
                        onPointerCancel: (_) => _startAuto(),
                        child: PageView.builder(
                          controller: _controller,
                          itemCount: _slides.length,
                          onPageChanged: (i) => setState(() => _page = i),
                          itemBuilder: (_, i) => _slide(_slides[i]),
                        ),
                      ),
                    ),
                    _footer(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Column(
      children: [
        SizedBox(
          height: 82,
          width: double.infinity,
          child: CustomPaint(
            painter: const _HeaderLines(),
            // لوگو خودش نوشته‌ی ALL LING ONE را دارد
            child: Image.asset('assets/mascot/all_ling_one_logo.png'),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'All-in-One Language Platform',
          style: TextStyle(fontSize: 14, color: _kTagline),
        ),
      ],
    );
  }

  Widget _slide(_Slide s) {
    return Column(
      children: [
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              s.title,
              style: const TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.w800,
                color: _kGreen,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            s.subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: _kSubtitle),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          // موکاپ کوچک و وسط‌چین
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 270, maxHeight: 261),
              child: Image.asset(
                s.image,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _footer() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < _slides.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: i == _page ? 20 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: i == _page ? _kGold : const Color(0xFFC4AD7C),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              gradient: const LinearGradient(
                colors: [Color(0xFFE39A0C), Color(0xFFFFB715)],
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33B8860B),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => _finish(signup: true),
                child: const SizedBox(
                  height: 52,
                  width: double.infinity,
                  child: Center(
                    child: Text(
                      'Get Started',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Already have an account? ',
                style: TextStyle(fontSize: 14, color: Color(0xFF1B1B1B)),
              ),
              InkWell(
                onTap: _finish,
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Login',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: _kGreen,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// خط‌های طلاییِ دو طرفِ لوگو.
class _HeaderLines extends CustomPainter {
  const _HeaderLines();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0x99C4A35A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final w = size.width;
    final y = size.height * 0.55;
    final end = w / 2 - 70;
    for (final mirror in [false, true]) {
      canvas.save();
      if (mirror) {
        canvas.translate(w, 0);
        canvas.scale(-1, 1);
      }
      canvas.drawPath(
        Path()
          ..moveTo(0, y)
          ..lineTo(end * 0.55, y)
          ..lineTo(end * 0.67, y - 14)
          ..lineTo(end, y - 14),
        p,
      );
      canvas.drawPath(
        Path()
          ..moveTo(0, y + 8)
          ..lineTo(end * 0.7, y + 8),
        p,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
