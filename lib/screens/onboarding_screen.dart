import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.onLogin,
    required this.onCreateAccount,
  });

  final VoidCallback onLogin;
  final VoidCallback onCreateAccount;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  final _pageCtrl = PageController();
  late final AnimationController _floatCtrl;
  int _page = 0;

  static const _slides = [
    _SlideData(
      title: 'Auto\nProof',
      prefix: 'Detect campus presence ',
      bold1: 'automatically',
      mid: ' during class slots and save ',
      bold2: 'tamper-evident',
      suffix: ' GPS proof.',
    ),
    _SlideData(
      title: 'Map\nSmart',
      prefix: 'Draw ',
      bold1: 'block zones',
      mid: ' & ',
      bold2: 'canteen exclusions',
      suffix: ' on the map, and scan your timetable with AI.',
    ),
    _SlideData(
      title: 'Stay\nSafe',
      prefix: 'Every proof is sealed in a ',
      bold1: 'SHA-256 hash chain',
      mid: ' — zero portal scraping, ',
      bold2: '100% your own evidence.',
      suffix: '',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    _floatCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFCDEEF6),
              Color(0xFFFBF7EB),
              Color(0xFFF3F6F4),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top 3 segmented progress bars (matching reference)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                    child: Row(
                      children: List.generate(_slides.length, (i) {
                        final active = i == _page;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () => _pageCtrl.animateToPage(
                              i,
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOut,
                            ),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              height: 3.5,
                              margin: EdgeInsets.only(right: i < 2 ? 8 : 0),
                              decoration: BoxDecoration(
                                color: active
                                    ? const Color(0xFF181A1F)
                                    : const Color(0xFF181A1F)
                                        .withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _pageCtrl,
                      itemCount: _slides.length,
                      onPageChanged: (i) => setState(() => _page = i),
                      itemBuilder: (context, index) {
                        final slide = _slides[index];
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 18),
                              Text(
                                slide.title,
                                style: const TextStyle(
                                  fontFamily: 'serif',
                                  fontSize: 44,
                                  height: 1.05,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF181A1F),
                                  letterSpacing: -0.8,
                                ),
                              ),
                              Expanded(
                                child: Center(
                                  child: AnimatedBuilder(
                                    animation: _floatCtrl,
                                    builder: (context, child) {
                                      final dy =
                                          math.sin(_floatCtrl.value * math.pi) *
                                              6;
                                      return Transform.translate(
                                        offset: Offset(0, dy),
                                        child: child,
                                      );
                                    },
                                    child: CustomPaint(
                                      size: const Size(240, 240),
                                      painter: _SketchIllustrationPainter(
                                        index: index,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              RichText(
                                text: TextSpan(
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    height: 1.45,
                                    color: Color(0xFF2D3138),
                                  ),
                                  children: [
                                    TextSpan(text: slide.prefix),
                                    TextSpan(
                                      text: slide.bold1,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    TextSpan(text: slide.mid),
                                    TextSpan(
                                      text: slide.bold2,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    TextSpan(text: slide.suffix),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  // Bottom CTA bar: black pill "Log In" + "Don't have account? Create now"
                  Padding(
                    padding: const EdgeInsets.fromLTRB(28, 8, 28, 24),
                    child: Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 54,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF121316),
                                foregroundColor: Colors.white,
                                shape: const StadiumBorder(),
                              ),
                              onPressed: widget.onLogin,
                              child: const Text(
                                'Log In',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        InkWell(
                          onTap: widget.onCreateAccount,
                          borderRadius: BorderRadius.circular(12),
                          child: const Padding(
                            padding: EdgeInsets.all(6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  "Don't have",
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: Color(0xFF454A54),
                                  ),
                                ),
                                Text.rich(
                                  TextSpan(
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      color: Color(0xFF454A54),
                                    ),
                                    children: [
                                      TextSpan(text: 'account? '),
                                      TextSpan(
                                        text: 'Create\nnow',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF121316),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SlideData {
  const _SlideData({
    required this.title,
    required this.prefix,
    required this.bold1,
    required this.mid,
    required this.bold2,
    required this.suffix,
  });

  final String title;
  final String prefix;
  final String bold1;
  final String mid;
  final String bold2;
  final String suffix;
}

/// Crisp ink-sketch illustrations matching the editorial line-art style.
class _SketchIllustrationPainter extends CustomPainter {
  const _SketchIllustrationPainter({required this.index});

  final int index;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()
      ..color = const Color(0xFF181A1F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = const Color(0xFF181A1F)
      ..style = PaintingStyle.fill;

    final cx = size.width / 2;
    final cy = size.height / 2;

    if (index == 0) {
      // Slide 1: Student/phone with floating timetable, GPS & check cards
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy + 8), width: 78, height: 134),
          const Radius.circular(14),
        ),
        ink,
      );
      canvas.drawCircle(Offset(cx, cy - 10), 18, ink);
      canvas.drawPath(
        Path()
          ..moveTo(cx - 8, cy - 10)
          ..lineTo(cx - 2, cy - 3)
          ..lineTo(cx + 10, cy - 16),
        ink,
      );
      // Floating cards around phone
      canvas.drawRect(Rect.fromLTWH(cx - 96, cy - 58, 42, 32), ink);
      canvas.drawLine(Offset(cx - 88, cy - 46), Offset(cx - 62, cy - 46), ink);
      canvas.drawLine(Offset(cx - 88, cy - 36), Offset(cx - 70, cy - 36), ink);

      canvas.drawRect(Rect.fromLTWH(cx + 54, cy - 66, 44, 34), ink);
      canvas.drawCircle(Offset(cx + 76, cy - 49), 7, ink);

      canvas.drawRect(Rect.fromLTWH(cx + 56, cy + 16, 42, 30), ink);
      canvas.drawLine(Offset(cx + 64, cy + 31), Offset(cx + 90, cy + 31), ink);
    } else if (index == 1) {
      // Slide 2: Big campus radar circle + map pin + exclusion marker
      canvas.drawCircle(Offset(cx + 12, cy), 72, ink);
      canvas.drawCircle(
        Offset(cx + 12, cy),
        44,
        ink..strokeWidth = 1.8,
      );
      ink.strokeWidth = 2.6;
      // Map pin in center
      canvas.drawCircle(Offset(cx + 12, cy - 14), 14, ink);
      canvas.drawCircle(Offset(cx + 12, cy - 14), 5, fill);
      canvas.drawPath(
        Path()
          ..moveTo(cx - 1, cy - 8)
          ..lineTo(cx + 12, cy + 16)
          ..lineTo(cx + 25, cy - 8),
        ink,
      );
      // Small canteen exclusion badge outside
      canvas.drawCircle(Offset(cx - 72, cy + 44), 18, ink);
      canvas.drawLine(Offset(cx - 82, cy + 34), Offset(cx - 62, cy + 54), ink);
      canvas.drawLine(Offset(cx - 62, cy + 34), Offset(cx - 82, cy + 54), ink);
    } else {
      // Slide 3: Shield + SHA-256 hash chain blocks
      final shield = Path()
        ..moveTo(cx, cy - 74)
        ..lineTo(cx + 62, cy - 48)
        ..quadraticBezierTo(cx + 62, cy + 28, cx, cy + 74)
        ..quadraticBezierTo(cx - 62, cy + 28, cx - 62, cy - 48)
        ..close();
      canvas.drawPath(shield, ink);
      // Lock inside shield
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy + 8), width: 42, height: 32),
          const Radius.circular(6),
        ),
        ink,
      );
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx, cy - 10), width: 24, height: 24),
        math.pi,
        math.pi,
        false,
        ink,
      );
      canvas.drawCircle(Offset(cx, cy + 8), 4, fill);
    }
  }

  @override
  bool shouldRepaint(covariant _SketchIllustrationPainter oldDelegate) =>
      oldDelegate.index != index;
}
