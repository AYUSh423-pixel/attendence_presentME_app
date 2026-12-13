import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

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

class _PosterSlide {
  const _PosterSlide({
    required this.bg,
    required this.title,
    required this.subtitle,
    required this.stickerLabel,
    required this.stickerColor,
    required this.darkInkOnBg,
  });

  final Color bg;
  final String title;
  final String subtitle;
  final String stickerLabel;
  final Color stickerColor;
  final bool darkInkOnBg;
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageCtrl = PageController();
  int _page = 0;
  bool _requestingLocation = false;

  static const Color _ink = Color(0xFF111111);
  static const Color _yellow = Color(0xFFFFDD00);
  static const Color _blue = Color(0xFF1479BE);
  static const Color _green = Color(0xFF12AD65);
  static const Color _coral = Color(0xFFF25F63);
  static const Color _offWhite = Color(0xFFF7F7F4);

  static const List<_PosterSlide> _slides = [
    _PosterSlide(
      bg: _yellow,
      title: 'Meet\nPresentMe',
      subtitle: 'Face scan missed you? Keep your own proof.',
      stickerLabel: 'PERSONAL LOG',
      stickerColor: _offWhite,
      darkInkOnBg: true,
    ),
    _PosterSlide(
      bg: _blue,
      title: 'Auto\ncheck-in',
      subtitle: "When you're in class on campus, PresentMe records it.",
      stickerLabel: 'ON CAMPUS',
      stickerColor: _yellow,
      darkInkOnBg: false,
    ),
    _PosterSlide(
      bg: _coral,
      title: 'Show your\nproof',
      subtitle: 'Time and location records you can show your teacher.',
      stickerLabel: 'TIMESTAMPED',
      stickerColor: _offWhite,
      darkInkOnBg: true,
    ),
    _PosterSlide(
      bg: _green,
      title: 'Stay above\n75%',
      subtitle: 'Know how many classes you can skip or must attend.',
      stickerLabel: 'SKIP MATH',
      stickerColor: _yellow,
      darkInkOnBg: true,
    ),
    _PosterSlide(
      bg: _offWhite,
      title: 'Add your\ntimetable',
      subtitle: 'Pick a photo of your schedule and AI reads your classes.',
      stickerLabel: 'AI SCAN',
      stickerColor: _blue,
      darkInkOnBg: true,
    ),
    _PosterSlide(
      bg: _yellow,
      title: 'Allow\nlocation',
      subtitle:
          'PresentMe checks your campus zone in the background during class.',
      stickerLabel: 'BACKGROUND GPS',
      stickerColor: _green,
      darkInkOnBg: true,
    ),
  ];

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  void _goToPage(int index) {
    final target = index.clamp(0, _slides.length - 1);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _pageCtrl.jumpToPage(target);
    } else {
      _pageCtrl.animateToPage(
        target,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _handleAllowLocation() async {
    if (_requestingLocation) return;
    setState(() => _requestingLocation = true);
    try {
      if (!kIsWeb) {
        final inUse = await Permission.locationWhenInUse.request();
        if (inUse.isGranted) {
          await Permission.locationAlways.request();
        }
      }
    } catch (_) {
      // Proceed cleanly even if permission dialog is unavailable on test/desktop.
    } finally {
      if (mounted) {
        setState(() => _requestingLocation = false);
        widget.onCreateAccount();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_page];
    final isLast = _page == _slides.length - 1;
    final headerInk = slide.darkInkOnBg ? _ink : Colors.white;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(context).textTheme.apply(
              fontFamily: 'InclusiveSans',
            ),
      ),
      child: Scaffold(
        body: AnimatedContainer(
          duration: reduce ? Duration.zero : const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          color: slide.bg,
          child: Stack(
            children: [
              const Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(painter: _PaperGrainPainter()),
                ),
              ),
              SafeArea(
                child: Column(
                  children: [
                    // Top bar: Back + Brand + Skip
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                      child: Row(
                        children: [
                          if (_page > 0)
                            _PosterChipButton(
                              label: 'Back',
                              bg: _offWhite,
                              fg: _ink,
                              onTap: () => _goToPage(_page - 1),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: _ink,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text(
                                'PresentMe',
                                style: TextStyle(
                                  fontFamily: 'InclusiveSans',
                                  color: _yellow,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          const Spacer(),
                          if (!isLast)
                            TextButton(
                              onPressed: () => _goToPage(_slides.length - 1),
                              child: Text(
                                'Skip',
                                style: TextStyle(
                                  fontFamily: 'InclusiveSans',
                                  color: headerInk,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Slides
                    Expanded(
                      child: PageView.builder(
                        controller: _pageCtrl,
                        itemCount: _slides.length,
                        onPageChanged: (i) => setState(() => _page = i),
                        itemBuilder: (context, index) {
                          return _PosterSlideView(
                            index: index,
                            slide: _slides[index],
                            isActive: index == _page,
                            reduceMotion: reduce,
                          );
                        },
                      ),
                    ),

                    // Bottom bar: progress dots + Next OR Allow / Not now
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                      child: isLast
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildDots(),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _PosterActionButton(
                                        label: 'Not now',
                                        bg: _offWhite,
                                        fg: _ink,
                                        onTap: widget.onLogin,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      flex: 2,
                                      child: _PosterActionButton(
                                        label: _requestingLocation
                                            ? 'Checking...'
                                            : 'Allow',
                                        bg: _ink,
                                        fg: _yellow,
                                        onTap: _requestingLocation
                                            ? null
                                            : _handleAllowLocation,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            )
                          : Row(
                              children: [
                                _buildDots(),
                                const Spacer(),
                                _PosterActionButton(
                                  label: 'Next',
                                  bg: _ink,
                                  fg: _offWhite,
                                  onTap: () => _goToPage(_page + 1),
                                ),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDots() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(_slides.length, (i) {
        final active = i == _page;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.only(right: 6),
          width: active ? 24 : 10,
          height: 10,
          decoration: BoxDecoration(
            color: active ? _ink : _offWhite,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: _ink, width: 2),
          ),
        );
      }),
    );
  }
}

class _PosterSlideView extends StatelessWidget {
  const _PosterSlideView({
    required this.index,
    required this.slide,
    required this.isActive,
    required this.reduceMotion,
  });

  final int index;
  final _PosterSlide slide;
  final bool isActive;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final textInk = slide.darkInkOnBg
        ? _OnboardingScreenState._ink
        : Colors.white;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 500;

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _PopInSticker(
                      delayMs: 0,
                      reduceMotion: reduceMotion,
                      child: Transform.rotate(
                        angle: index.isEven ? -0.045 : 0.045,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: slide.stickerColor,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: _OnboardingScreenState._ink,
                              width: 2.2,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: _OnboardingScreenState._ink,
                                offset: Offset(3, 3),
                              ),
                            ],
                          ),
                          child: Text(
                            slide.stickerLabel,
                            style: TextStyle(
                              fontFamily: 'InclusiveSans',
                              color: slide.stickerColor ==
                                      _OnboardingScreenState._blue
                                  ? Colors.white
                                  : _OnboardingScreenState._ink,
                              fontWeight: FontWeight.w700,
                              fontSize: 11.5,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: compact ? 12 : 18),
                    _PopInSticker(
                      delayMs: 70,
                      reduceMotion: reduceMotion,
                      child: Text(
                        slide.title,
                        style: TextStyle(
                          fontFamily: 'InclusiveSans',
                          color: textInk,
                          fontSize: compact ? 34 : 42,
                          fontWeight: FontWeight.w700,
                          height: 1.02,
                          letterSpacing: -0.8,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _PopInSticker(
                      delayMs: 130,
                      reduceMotion: reduceMotion,
                      child: Text(
                        slide.subtitle,
                        style: TextStyle(
                          fontFamily: 'InclusiveSans',
                          color: textInk.withValues(alpha: 0.9),
                          fontSize: compact ? 15.5 : 17.5,
                          fontWeight: FontWeight.w500,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: compact ? 12 : 18),
                _PopInSticker(
                  delayMs: 180,
                  reduceMotion: reduceMotion,
                  child: SizedBox(
                    height: compact ? 190 : 240,
                    width: double.infinity,
                    child: _PosterIllustration(index: index),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PopInSticker extends StatelessWidget {
  const _PopInSticker({
    required this.delayMs,
    required this.reduceMotion,
    required this.child,
  });

  final int delayMs;
  final bool reduceMotion;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (reduceMotion) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 360 + delayMs),
      curve: Curves.easeOutBack,
      builder: (context, v, c) {
        final t = v.clamp(0.0, 1.2);
        return Opacity(
          opacity: v.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: 0.86 + (0.14 * t),
            child: c,
          ),
        );
      },
      child: child,
    );
  }
}

/// Original poster-style vector artwork per slide + mascot whose big eyes look
/// toward the Next / Allow button in the bottom-right corner.
class _PosterIllustration extends StatelessWidget {
  const _PosterIllustration({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Dashed poster frame
        Positioned.fill(
          child: CustomPaint(
            painter: _DashedFramePainter(
              color: index == 1
                  ? Colors.white.withValues(alpha: 0.55)
                  : _OnboardingScreenState._ink.withValues(alpha: 0.45),
            ),
          ),
        ),
        // Slide-specific original sticker shapes
        Center(
          child: switch (index) {
            0 => _buildMascotPoster(),
            1 => _buildCampusZonePoster(),
            2 => _buildProofCardPoster(),
            3 => _buildTarget75Poster(),
            4 => _buildTimetablePhotoPoster(),
            _ => _buildLocationPoster(),
          },
        ),
        // Mascot eyes badge on slides 1..5 peeking toward Next/Allow
        if (index > 0)
          const Positioned(
            right: 10,
            bottom: 10,
            child: _MascotBadge(size: 66),
          ),
      ],
    );
  }

  Widget _buildMascotPoster() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _MascotBadge(size: 126),
        const SizedBox(height: 12),
        Transform.rotate(
          angle: 0.03,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: _OnboardingScreenState._offWhite,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _OnboardingScreenState._ink,
                width: 2.5,
              ),
              boxShadow: const [
                BoxShadow(
                  color: _OnboardingScreenState._ink,
                  offset: Offset(4, 4),
                ),
              ],
            ),
            child: const Text(
              'YOUR EVIDENCE • NOT KU PORTAL',
              style: TextStyle(
                fontFamily: 'InclusiveSans',
                color: _OnboardingScreenState._ink,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCampusZonePoster() {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 150,
          height: 150,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _OnboardingScreenState._offWhite,
            border: Border.all(color: _OnboardingScreenState._ink, width: 3),
            boxShadow: const [
              BoxShadow(
                color: _OnboardingScreenState._ink,
                offset: Offset(5, 5),
              ),
            ],
          ),
          child: const Center(
            child: Icon(
              Icons.location_on_outlined,
              size: 56,
              color: _OnboardingScreenState._blue,
            ),
          ),
        ),
        Positioned(
          top: 12,
          left: 16,
          child: Transform.rotate(
            angle: -0.07,
            child: _SignboardPill(
              text: 'CAMPUS ZONE',
              bg: _OnboardingScreenState._yellow,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProofCardPoster() {
    return Transform.rotate(
      angle: -0.035,
      child: Container(
        width: 220,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _OnboardingScreenState._offWhite,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _OnboardingScreenState._ink, width: 3),
          boxShadow: const [
            BoxShadow(
              color: _OnboardingScreenState._ink,
              offset: Offset(5, 5),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _OnboardingScreenState._green,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: _OnboardingScreenState._ink,
                      width: 2,
                    ),
                  ),
                  child: const Text(
                    'VERIFIED',
                    style: TextStyle(
                      fontFamily: 'InclusiveSans',
                      color: _OnboardingScreenState._ink,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Spacer(),
                const Icon(
                  Icons.verified_user_outlined,
                  color: _OnboardingScreenState._ink,
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              '09:00 – 10:00',
              style: TextStyle(
                fontFamily: 'InclusiveSans',
                color: _OnboardingScreenState._ink,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Text(
              'Block B • SHA-256 Sealed',
              style: TextStyle(
                fontFamily: 'InclusiveSans',
                color: _OnboardingScreenState._ink,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTarget75Poster() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Transform.rotate(
          angle: -0.04,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            decoration: BoxDecoration(
              color: _OnboardingScreenState._yellow,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: _OnboardingScreenState._ink, width: 3),
              boxShadow: const [
                BoxShadow(
                  color: _OnboardingScreenState._ink,
                  offset: Offset(5, 5),
                ),
              ],
            ),
            child: const Text(
              '75% TARGET',
              style: TextStyle(
                fontFamily: 'InclusiveSans',
                color: _OnboardingScreenState._ink,
                fontSize: 26,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Transform.rotate(
              angle: 0.05,
              child: const _SignboardPill(
                text: 'SAFE: SKIP 2',
                bg: _OnboardingScreenState._offWhite,
              ),
            ),
            const SizedBox(width: 10),
            Transform.rotate(
              angle: -0.05,
              child: const _SignboardPill(
                text: 'NEED 3',
                bg: _OnboardingScreenState._coral,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTimetablePhotoPoster() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Transform.rotate(
          angle: -0.05,
          child: Container(
            width: 96,
            height: 112,
            decoration: BoxDecoration(
              color: _OnboardingScreenState._yellow,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _OnboardingScreenState._ink, width: 3),
              boxShadow: const [
                BoxShadow(
                  color: _OnboardingScreenState._ink,
                  offset: Offset(4, 4),
                ),
              ],
            ),
            child: const Center(
              child: Icon(
                Icons.image_outlined,
                size: 40,
                color: _OnboardingScreenState._ink,
              ),
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 10),
          child: Icon(
            Icons.arrow_forward,
            size: 28,
            color: _OnboardingScreenState._ink,
          ),
        ),
        Transform.rotate(
          angle: 0.04,
          child: Container(
            width: 112,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _OnboardingScreenState._green,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _OnboardingScreenState._ink, width: 3),
              boxShadow: const [
                BoxShadow(
                  color: _OnboardingScreenState._ink,
                  offset: Offset(4, 4),
                ),
              ],
            ),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'MON 09:00',
                  style: TextStyle(
                    fontFamily: 'InclusiveSans',
                    color: _OnboardingScreenState._ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Algorithms\nRoom 204',
                  style: TextStyle(
                    fontFamily: 'InclusiveSans',
                    color: _OnboardingScreenState._ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLocationPoster() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 118,
          height: 118,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _OnboardingScreenState._blue,
            border: Border.all(color: _OnboardingScreenState._ink, width: 3),
            boxShadow: const [
              BoxShadow(
                color: _OnboardingScreenState._ink,
                offset: Offset(5, 5),
              ),
            ],
          ),
          child: const Center(
            child: Icon(
              Icons.my_location,
              size: 50,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 12),
        const _SignboardPill(
          text: 'USED ONLY FOR CLASS ZONES',
          bg: _OnboardingScreenState._offWhite,
        ),
      ],
    );
  }
}

class _SignboardPill extends StatelessWidget {
  const _SignboardPill({required this.text, required this.bg});

  final String text;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _OnboardingScreenState._ink, width: 2.2),
        boxShadow: const [
          BoxShadow(color: _OnboardingScreenState._ink, offset: Offset(3, 3)),
        ],
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: 'InclusiveSans',
          color: _OnboardingScreenState._ink,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Original PresentMe badge mascot with big expressive eyes whose pupils look
/// toward the bottom-right Next / Allow button.
class _MascotBadge extends StatelessWidget {
  const _MascotBadge({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _MascotPainter()),
    );
  }
}

class _MascotPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width * 0.44;
    const ink = _OnboardingScreenState._ink;

    // Hard poster shadow
    canvas.drawCircle(
      Offset(cx + 4, cy + 4),
      r,
      Paint()..color = ink,
    );
    // Friendly green face badge
    canvas.drawCircle(
      Offset(cx, cy),
      r,
      Paint()..color = _OnboardingScreenState._green,
    );
    canvas.drawCircle(
      Offset(cx, cy),
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..color = ink,
    );

    // Big eyes looking toward bottom-right (Next / Allow button)
    final eyeY = cy - r * 0.08;
    final eyeR = r * 0.31;
    final leftEye = Offset(cx - r * 0.34, eyeY);
    final rightEye = Offset(cx + r * 0.34, eyeY);

    for (final eyeCenter in [leftEye, rightEye]) {
      canvas.drawCircle(eyeCenter, eyeR, Paint()..color = Colors.white);
      canvas.drawCircle(
        eyeCenter,
        eyeR,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..color = ink,
      );
      // Iris + pupil shifted toward bottom-right (+x, +y)
      final pupilCenter = eyeCenter + Offset(eyeR * 0.28, eyeR * 0.24);
      canvas.drawCircle(
        pupilCenter,
        eyeR * 0.50,
        Paint()..color = _OnboardingScreenState._blue,
      );
      canvas.drawCircle(
        pupilCenter,
        eyeR * 0.28,
        Paint()..color = ink,
      );
      canvas.drawCircle(
        pupilCenter + Offset(-eyeR * 0.12, -eyeR * 0.14),
        eyeR * 0.12,
        Paint()..color = Colors.white,
      );
    }

    // Little happy smile
    final smileRect = Rect.fromCenter(
      center: Offset(cx, cy + r * 0.34),
      width: r * 0.46,
      height: r * 0.28,
    );
    canvas.drawArc(
      smileRect,
      0.15,
      math.pi - 0.3,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..color = ink,
    );
  }

  @override
  bool shouldRepaint(covariant _MascotPainter oldDelegate) => false;
}

class _DashedFramePainter extends CustomPainter {
  const _DashedFramePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(24),
    );
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      var dist = 0.0;
      const dash = 8.0;
      const gap = 6.0;
      while (dist < metric.length) {
        final next = math.min(dist + dash, metric.length);
        canvas.drawPath(metric.extractPath(dist, next), paint);
        dist += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedFramePainter oldDelegate) =>
      oldDelegate.color != color;
}

class _PaperGrainPainter extends CustomPainter {
  const _PaperGrainPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(42);
    final darkGrain = Paint()..color = const Color(0xFF111111).withValues(alpha: 0.04);
    final lightGrain = Paint()..color = Colors.white.withValues(alpha: 0.06);
    for (var i = 0; i < 180; i++) {
      final p = Offset(
        rng.nextDouble() * size.width,
        rng.nextDouble() * size.height,
      );
      canvas.drawCircle(p, 0.9, i.isEven ? darkGrain : lightGrain);
    }
  }

  @override
  bool shouldRepaint(covariant _PaperGrainPainter oldDelegate) => false;
}

class _PosterActionButton extends StatelessWidget {
  const _PosterActionButton({
    required this.label,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  final String label;
  final Color bg;
  final Color fg;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _OnboardingScreenState._ink, width: 2.5),
          boxShadow: const [
            BoxShadow(color: _OnboardingScreenState._ink, offset: Offset(4, 4)),
          ],
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'InclusiveSans',
              color: fg,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _PosterChipButton extends StatelessWidget {
  const _PosterChipButton({
    required this.label,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  final String label;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: _OnboardingScreenState._ink, width: 2.2),
          boxShadow: const [
            BoxShadow(color: _OnboardingScreenState._ink, offset: Offset(2, 2)),
          ],
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'InclusiveSans',
            color: fg,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
