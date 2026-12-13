import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

enum LiquidProgressTheme { green, orange, red, blue }

class _LiquidPalette {
  const _LiquidPalette({
    required this.darkStart,
    required this.midColor,
    required this.brightEdge,
    required this.edgeLine,
    required this.glowColor,
  });

  final Color darkStart;
  final Color midColor;
  final Color brightEdge;
  final Color edgeLine;
  final Color glowColor;
}

/// Reusable 60fps liquid-wave progress card.
///
/// Renders a `#222225` rounded card (~4:1 proportion, 25% height corner radius)
/// with a 3-sine-wave vertical edge, bright glowing edge stroke, concentric
/// ripples, optional dashed target marker, and smooth ~1s value transitions.
class LiquidProgressCard extends StatefulWidget {
  const LiquidProgressCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.progress,
    required this.theme,
    this.targetPercent,
    this.action,
    this.phaseSeed = 0.0,
    this.speedMultiplier = 1.0,
    this.height = 88,
  });

  final String title;
  final String subtitle;

  /// Progress in `0..100`.
  final double progress;

  final LiquidProgressTheme theme;
  final double? targetPercent;
  final Widget? action;
  final double phaseSeed;
  final double speedMultiplier;
  final double height;

  @override
  State<LiquidProgressCard> createState() => _LiquidProgressCardState();
}

class _LiquidProgressCardState extends State<LiquidProgressCard>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _waveCtrl;
  late final AnimationController _valueCtrl;
  double _fromProgress = 0;
  double _toProgress = 0;
  bool _appActive = true;

  static const Color _cardBg = Color(0xFF222225);

  static _LiquidPalette _paletteFor(LiquidProgressTheme theme) => switch (theme) {
        LiquidProgressTheme.green => const _LiquidPalette(
            darkStart: Color(0xFF1A1128),
            midColor: Color(0xFF1F4B43),
            brightEdge: Color(0xFF3DFF8F),
            edgeLine: Color(0xFFB6FFD6),
            glowColor: Color(0xFF3DFF8F),
          ),
        LiquidProgressTheme.orange => const _LiquidPalette(
            darkStart: Color(0xFF261018),
            midColor: Color(0xFF8B2823),
            brightEdge: Color(0xFFFF5A36),
            edgeLine: Color(0xFFFFD23F),
            glowColor: Color(0xFFFF8C3A),
          ),
        LiquidProgressTheme.red => const _LiquidPalette(
            darkStart: Color(0xFF250E17),
            midColor: Color(0xFF7D1631),
            brightEdge: Color(0xFFFF2D55),
            edgeLine: Color(0xFFFF9DB2),
            glowColor: Color(0xFFFF2D55),
          ),
        LiquidProgressTheme.blue => const _LiquidPalette(
            darkStart: Color(0xFF0D1727),
            midColor: Color(0xFF0F4C7A),
            brightEdge: Color(0xFF12C8FF),
            edgeLine: Color(0xFFA8EBFF),
            glowColor: Color(0xFF12C8FF),
          ),
      };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _fromProgress = widget.progress.clamp(0.0, 100.0);
    _toProgress = _fromProgress;

    final ms = (12000 / widget.speedMultiplier.clamp(0.5, 2.0)).round();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: ms),
    );
    _valueCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
      value: 1.0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncWaveTicker();
  }

  @override
  void didUpdateWidget(covariant LiquidProgressCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.progress.clamp(0.0, 100.0);
    if ((next - _toProgress).abs() > 0.01) {
      _fromProgress = _currentDisplayedProgress();
      _toProgress = next;
      final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (reduce) {
        _valueCtrl.value = 1.0;
      } else {
        _valueCtrl.forward(from: 0.0);
      }
    }
    _syncWaveTicker();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appActive = state == AppLifecycleState.resumed;
    _syncWaveTicker();
  }

  void _syncWaveTicker() {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final tickerEnabled = TickerMode.valuesOf(context).enabled;
    final shouldRun = _appActive && tickerEnabled && !reduce;

    if (shouldRun) {
      if (!_waveCtrl.isAnimating) {
        _waveCtrl.repeat();
      }
    } else if (_waveCtrl.isAnimating) {
      _waveCtrl.stop();
    }
  }

  double _currentDisplayedProgress() {
    final t = Curves.easeInOutCubic.transform(_valueCtrl.value);
    return lerpDouble(_fromProgress, _toProgress, t) ?? _toProgress;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _waveCtrl.dispose();
    _valueCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteFor(widget.theme);
    final radius = widget.height * 0.25;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return RepaintBoundary(
      child: Container(
        height: widget.height,
        decoration: BoxDecoration(
          color: _cardBg,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.07),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.38),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: _LiquidWavePainter(
                  waveAnim: _waveCtrl,
                  valueAnim: _valueCtrl,
                  fromProgress: () => _fromProgress,
                  toProgress: () => _toProgress,
                  palette: palette,
                  targetPercent: widget.targetPercent,
                  phaseSeed: widget.phaseSeed,
                  reducedMotion: reduce,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.35,
                              shadows: [
                                Shadow(
                                  color: Color(0x88000000),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            widget.subtitle.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFB5B5BE),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.9,
                              shadows: [
                                Shadow(
                                  color: Color(0x88000000),
                                  blurRadius: 5,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.action != null) ...[
                      const SizedBox(width: 8),
                      widget.action!,
                    ],
                    const SizedBox(width: 12),
                    AnimatedBuilder(
                      animation: _valueCtrl,
                      builder: (context, _) {
                        final pct = _currentDisplayedProgress().round();
                        return Text(
                          '$pct%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.6,
                            fontFeatures: [FontFeature.tabularFigures()],
                            shadows: [
                              Shadow(
                                color: Color(0x99000000),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                        );
                      },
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
}

class _LiquidWavePainter extends CustomPainter {
  _LiquidWavePainter({
    required this.waveAnim,
    required this.valueAnim,
    required this.fromProgress,
    required this.toProgress,
    required this.palette,
    required this.targetPercent,
    required this.phaseSeed,
    required this.reducedMotion,
  }) : super(repaint: Listenable.merge([waveAnim, valueAnim]));

  final Animation<double> waveAnim;
  final Animation<double> valueAnim;
  final double Function() fromProgress;
  final double Function() toProgress;
  final _LiquidPalette palette;
  final double? targetPercent;
  final double phaseSeed;
  final bool reducedMotion;

  @override
  void paint(Canvas canvas, Size size) {
    final vt = Curves.easeInOutCubic.transform(valueAnim.value);
    final pct = (lerpDouble(fromProgress(), toProgress(), vt) ?? toProgress())
        .clamp(0.0, 100.0);

    final timeRad = reducedMotion ? 0.4 : waveAnim.value * math.pi * 2.0;
    final sway = reducedMotion
        ? 0.0
        : math.sin(timeRad * 2.0 + phaseSeed) * (size.width * 0.016);
    final baseX = (size.width * (pct / 100.0) + sway).clamp(0.0, size.width);

    if (pct > 0.3) {
      // Depth modulation so bumps smoothly vary from calm to 3-4 sharp ripples
      final depthMod = reducedMotion
          ? 0.75
          : 0.45 + 0.55 * (0.5 + 0.5 * math.sin(timeRad * 3.0 + phaseSeed * 1.7));

      final wavePath = Path()..moveTo(0, 0);
      final edgePath = Path();
      const steps = 36;

      double waveOffsetAt(double ny) {
        final w1 = math.sin(ny * math.pi * 3.2 - timeRad * 5.0 + phaseSeed);
        final w2 = math.sin(ny * math.pi * 5.4 + timeRad * 7.0 + phaseSeed * 2.1);
        final w3 = math.sin(ny * math.pi * 8.1 - timeRad * 11.0 + phaseSeed * 0.7);
        return (w1 * 0.50 + w2 * 0.32 + w3 * 0.18) *
            (size.height * 0.095) *
            depthMod;
      }

      for (var i = 0; i <= steps; i++) {
        final ny = i / steps;
        final y = ny * size.height;
        final x = (baseX + waveOffsetAt(ny)).clamp(0.0, size.width);
        wavePath.lineTo(x, y);
        if (i == 0) {
          edgePath.moveTo(x, y);
        } else {
          edgePath.lineTo(x, y);
        }
      }

      wavePath
        ..lineTo(0, size.height)
        ..close();

      // Main liquid gradient fill: very dark on left, bright & saturated at edge
      final fillRect = Rect.fromLTWH(0, 0, math.max(baseX + 14, 1.0), size.height);
      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          stops: const [0.0, 0.58, 0.88, 1.0],
          colors: [
            palette.darkStart,
            palette.midColor,
            palette.brightEdge.withValues(alpha: 0.92),
            palette.brightEdge,
          ],
        ).createShader(fillRect);

      canvas.save();
      canvas.clipPath(wavePath);
      canvas.drawRect(Offset.zero & size, fillPaint);

      // Faint soft concentric ripples just behind the wave edge
      final rippleCenter = Offset(baseX + 8, size.height * 0.5);
      for (var r = 1; r <= 3; r++) {
        final ripplePhase = reducedMotion ? 0.0 : (waveAnim.value * 4.0 + r * 0.33) % 1.0;
        final radius = 14.0 + r * 15.0 + ripplePhase * 10.0;
        final ripplePaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..color = palette.edgeLine.withValues(
            alpha: (0.14 - r * 0.032).clamp(0.02, 0.16),
          );
        canvas.drawCircle(rippleCenter, radius, ripplePaint);
      }
      canvas.restore();

      // Soft outer glow + crisp bright edge stroke
      final glowPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.5
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7)
        ..color = palette.glowColor.withValues(alpha: 0.58);
      canvas.drawPath(edgePath, glowPaint);

      final linePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..color = palette.edgeLine;
      canvas.drawPath(edgePath, linePaint);
    }

    // Optional dashed target marker (e.g. 75%)
    if (targetPercent != null) {
      final tx = (size.width * (targetPercent!.clamp(0.0, 100.0) / 100.0));
      final dashPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.42)
        ..strokeWidth = 1.4;
      const dashH = 5.0;
      const gapH = 4.0;
      for (var y = 6.0; y < size.height - 6.0; y += dashH + gapH) {
        canvas.drawLine(
          Offset(tx, y),
          Offset(tx, math.min(y + dashH, size.height - 6.0)),
          dashPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LiquidWavePainter oldDelegate) =>
      oldDelegate.palette != palette ||
      oldDelegate.targetPercent != targetPercent ||
      oldDelegate.reducedMotion != reducedMotion;
}

/// Slim continuous blue liquid-wave bar for top-bar Cloud Sync feedback.
class SlimLiquidWaveBar extends StatefulWidget {
  const SlimLiquidWaveBar({super.key, this.height = 5});

  final double height;

  @override
  State<SlimLiquidWaveBar> createState() => _SlimLiquidWaveBarState();
}

class _SlimLiquidWaveBarState extends State<SlimLiquidWaveBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _ctrl.stop();
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: CustomPaint(
          painter: _SlimWavePainter(_ctrl),
        ),
      ),
    );
  }
}

class _SlimWavePainter extends CustomPainter {
  _SlimWavePainter(this.anim) : super(repaint: anim);

  final Animation<double> anim;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF0D1727),
    );
    final t = anim.value;
    final bandW = size.width * 0.42;
    final startX = -bandW + (size.width + bandW * 2) * t;
    final rect = Rect.fromLTWH(startX, 0, bandW, size.height);
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0x0012C8FF),
          Color(0xFF12C8FF),
          Color(0xFFA8EBFF),
          Color(0x0012C8FF),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, paint);
  }

  @override
  bool shouldRepaint(covariant _SlimWavePainter oldDelegate) => false;
}
