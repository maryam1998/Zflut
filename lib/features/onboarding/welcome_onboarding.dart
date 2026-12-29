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
    // همه‌ی عددها پیکسلِ عکسِ مرجع (۶۷۲×۱۴۹۲) هستند و کلِ صفحه یک‌جا
    // به اندازه‌ی گوشی مقیاس می‌شود؛ پس نسبت‌ها همیشه مثل مرجع می‌مانند.
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Scaffold(
          backgroundColor: _kBg,
          body: SizedBox.expand(
            child: FittedBox(
              fit: BoxFit.contain,
              child: SizedBox(width: 672, height: 1492, child: _canvas()),
            ),
          ),
        ),
      ),
    );
  }

  Widget _canvas() {
    return Stack(
      children: [
        const Positioned.fill(child: CustomPaint(painter: _HeaderLines())),
        // لوگو خودش نوشته‌ی ALL LING ONE را دارد
        Positioned(
          top: 98,
          left: 0,
          right: 0,
          height: 127,
          child: Image.asset('assets/mascot/all_ling_one_logo.png'),
        ),
        _line(295, 50, 'All-in-One Language Platform', 34.3,
            FontWeight.w400, _kTagline),
        Positioned(
          top: 370,
          left: 0,
          right: 0,
          height: 770,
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
        Positioned(top: 1208, left: 0, right: 0, height: 13, child: _dots()),
        Positioned(
            top: 1250, left: 34, width: 604, height: 80, child: _button()),
        Positioned(
            top: 1348, left: 0, right: 0, height: 46, child: _loginRow()),
      ],
    );
  }

  /// یک خط متن که مرکزش دقیقاً روی [centerY] است.
  Widget _line(double centerY, double height, String text, double size,
      FontWeight weight, Color color) {
    return Positioned(
      top: centerY - height / 2,
      left: 20,
      right: 20,
      height: height,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(text, maxLines: 1, style: _text(size, weight, color)),
        ),
      ),
    );
  }

  // فونتِ عکسِ مرجع Roboto است (نه فونتِ انتخابیِ اپ)
  TextStyle _text(double size, FontWeight weight, Color color) => TextStyle(
        fontFamily: 'Roboto',
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: 0,
        height: 1.2,
      );

  Widget _slide(_Slide s) {
    return Stack(
      children: [
        _line(34, 62, s.title, 42.3, FontWeight.w800, _kGreen),
        _line(90, 36, s.subtitle, 22.6, FontWeight.w400, _kSubtitle),
        Positioned(
          top: 138,
          left: 36,
          width: 600,
          height: 602,
          child: Image.asset(
            s.image,
            fit: BoxFit.fill,
            filterQuality: FilterQuality.medium,
          ),
        ),
      ],
    );
  }

  Widget _dots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < _slides.length; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            margin: const EdgeInsets.symmetric(horizontal: 5.75),
            width: i == _page ? 31 : 13,
            height: 13,
            decoration: BoxDecoration(
              color: i == _page ? _kGold : const Color(0xFFC4AD7C),
              borderRadius: BorderRadius.circular(7),
            ),
          ),
      ],
    );
  }

  Widget _button() {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        gradient: const LinearGradient(
          colors: [Color(0xFFE39A0C), Color(0xFFFFB715)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33B8860B),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: () => _finish(signup: true),
          child: Center(
            child: Text('Get Started',
                style: _text(27, FontWeight.w700, Colors.white)),
          ),
        ),
      ),
    );
  }

  Widget _loginRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('Already have an account? ',
            style: _text(22.5, FontWeight.w400, const Color(0xFF1B1B1B))),
        InkWell(
          onTap: _finish,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Text('Login', style: _text(22.5, FontWeight.w800, _kGreen)),
          ),
        ),
      ],
    );
  }
}

/// خط‌های طلاییِ دو طرفِ لوگو (مختصاتِ عکسِ مرجع).
class _HeaderLines extends CustomPainter {
  const _HeaderLines();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0x99C4A35A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    for (final mirror in [false, true]) {
      canvas.save();
      if (mirror) {
        canvas.translate(size.width, 0);
        canvas.scale(-1, 1);
      }
      canvas.drawPath(
        Path()
          ..moveTo(0, 167.5)
          ..lineTo(124, 167.5)
          ..lineTo(152, 145.5)
          ..lineTo(227, 145.5),
        p,
      );
      canvas.drawLine(const Offset(0, 180), const Offset(158, 180), p);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
